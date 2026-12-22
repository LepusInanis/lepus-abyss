class_name VDLightBudget
extends Node3D
## Scalable light budget (TASK-ART-010, night performance; for future towns, forges, dungeons).
##
## Any number of light sources (windows, embers, forges, lamps, crystals) costs two draw calls:
## every source gets a cheap ground light pool and a camera-facing halo (MultiMesh, additive,
## unshaded; shaders/vd_light_fake.gdshader). Only a small pool of real OmniLight3D nodes is
## kept, moved every `reassign_seconds` to the sources that matter most around `focus` (the
## hero), with a short fade so nothing pops. Real lights never grow with dusk any more and are
## capped in range on mobile.
##
##   var lb := VDLightBudget.new(); add_child(lb)
##   lb.setup(defs, VDQuality.HIGH, func(x, z): return ground_height(x, z))
##   lb.set_look(dusk, abyss)          # required after setup; 0..1 each; cheap, may run every frame
##   lb.focus = hero.global_position   # each frame
##
## defs: [[pos: Vector3, colour: Color, energy, range, night_only: bool, priority: int, (abyss: bool)]]
## (the format VDLocation already collected; priority: lower = more important).

## Real OmniLight3D nodes per preset (LOW, MEDIUM, HIGH, ULTRA). Mobile caps are deliberately
## small: per-pixel point lights are the cost that grows with every lit house on screen.
const MOBILE_OMNI := [0, 1, 2, 3]
const DESKTOP_OMNI := [1, 3, 6, 8]
const RANGE_MAX_MOBILE := 5.5
const POOL_GAIN := 0.11
const HALO_GAIN := 0.32
const FADE_SPEED := 6.0   ## light level per second

## Render layer 2 holds grass, flowers and reeds; on mobile real point lights skip it.
const LAYER_SMALL_PLANTS := 2

## Ready values per kind of source for add_source({"kind": ...}); colours are VDStyle keys or hex.
## flicker: share of the brightness that moves. The strongest one near the hero gets a real light.
const KINDS := {
	&"campfire": {"color": "ffb066", "energy": 1.6, "range": 6.5, "priority": 0, "flicker": 0.18},
	&"forge": {"color": "ff8a3a", "energy": 1.7, "range": 5.5, "priority": 0, "flicker": 0.12},
	&"torch": {"color": "ffa65a", "energy": 1.1, "range": 4.5, "priority": 1, "flicker": 0.16},
	&"brazier": {"color": "ff9a4c", "energy": 1.4, "range": 5.5, "priority": 1, "flicker": 0.14},
	&"lantern": {"color": "ffd08a", "energy": 1.0, "range": 5.0, "priority": 2, "night_only": true},
	&"window": {"color": "ffcb6b", "energy": 0.7, "range": 3.5, "priority": 3, "night_only": true},
	&"crystal": {"color": "c6a6ff", "energy": 0.8, "range": 4.0, "priority": 2},
	&"rune": {"color": "9b6cf0", "energy": 0.6, "range": 3.0, "priority": 3},
	&"magic": {"color": "b79bff", "energy": 1.8, "range": 5.0, "priority": 0},
	&"mushroom": {"color": "7fe0c8", "energy": 0.5, "range": 2.5, "priority": 4},
}

var sources: Array[Dictionary] = []
var focus := Vector3.ZERO
var reassign_seconds := 0.3
var omni_cap := 0
var mobile := false
var halo_gain := HALO_GAIN
var stats := {"sources": 0, "lit": 0, "omni": 0, "omni_on": 0}

var _dirty := false
var _static := true         ## only setup() sources so far
var _capacity := 0
var _t := 0.0
var _omni: Array[OmniLight3D] = []
var _slot: Array[Dictionary] = []   ## per real light: {src, want, level}
var _pools: MultiMeshInstance3D
var _halos: MultiMeshInstance3D
var _timer := 0.0
var _dusk := 0.0
var _abyss := 0.0
var _settled := false

static var _mat_pool: ShaderMaterial
static var _mat_halo: ShaderMaterial


## Real light count for a preset; `override` >= 0 replaces it (diagnostics, safe mode).
static func cap_for(level: int, p_mobile: bool, override := -1) -> int:
	if override >= 0:
		return override
	var caps: Array = MOBILE_OMNI if p_mobile else DESKTOP_OMNI
	return int(caps[clampi(level, 0, 3)])


func setup(defs: Array, level: int, height: Callable, p_mobile := OS.has_feature("mobile"), override := -1) -> void:
	clear()
	mobile = p_mobile
	omni_cap = cap_for(level, mobile, override)
	for d: Array in defs:
		var p: Vector3 = d[0]
		sources.append(_source({"pos": p, "color": d[1], "energy": d[2], "range": d[3], "night_only": d[4],
			"priority": d[5], "abyss": d.size() > 6 and bool(d[6]), "ground": float(height.call(p.x, p.z))}))
	for i in omni_cap:
		var o := OmniLight3D.new()
		o.name = "BudgetLight%d" % i
		o.omni_attenuation = 1.4
		o.shadow_enabled = false
		o.visible = false
		if mobile:
			o.light_cull_mask = 0xFFFFF & ~(1 << (LAYER_SMALL_PLANTS - 1))
		add_child(o)
		_omni.append(o)
		_slot.append({"src": -1, "want": -1, "level": 0.0})
	_build_fakes()
	stats.sources = sources.size()
	stats.omni = omni_cap   # the first set_look() lights the sources and settles the real lights


func _source(d: Dictionary) -> Dictionary:
	var r := float(d.get("range", 4.0))
	return {"id": d.get("id", ""), "pos": d.pos, "color": d.color if d.get("color") is Color else Color.html(String(d.get("color", "ffd08a"))),
		"energy": float(d.get("energy", 1.0)), "range": minf(r, RANGE_MAX_MOBILE) if mobile else r, "night_only": bool(d.get("night_only", false)),
		"priority": int(d.get("priority", 2)), "abyss": bool(d.get("abyss", false)), "ground": float(d.get("ground", (d.pos as Vector3).y - 1.5)),
		"flicker": float(d.get("flicker", 0.0)), "lit": 0.0}


## Registers a light while the game runs (rendering.view of the contracts: id, position, colour,
## range, priority). Same id again: updates it. `kind` fills everything that is not given.
##   lights.add_source({"id": "town.lamp.12", "kind": &"lantern", "pos": p, "ground": floor_y})
func add_source(d: Dictionary) -> void:
	var full: Dictionary = (KINDS.get(StringName(d.get("kind", &"")), {}) as Dictionary).duplicate()
	full.merge(d, true)
	var s := _source(full)
	var i := index_of(String(s.id)) if String(s.id) != "" else -1
	if i >= 0:
		sources[i] = s
	else:
		sources.append(s)
	_dirty = true


func remove_source(id: String) -> void:
	var i := index_of(id)
	if i < 0:
		return
	sources.remove_at(i)
	for sl in _slot:   # the slots hold indices
		for k: String in ["src", "want"]:
			sl[k] = -1 if sl[k] == i else (sl[k] - 1 if sl[k] > i else sl[k])
	_dirty = true


## Moves a carried torch or a spell: cheap, may run every frame.
func move_source(id: String, pos: Vector3, ground := NAN) -> void:
	var i := index_of(id)
	if i < 0:
		return
	var s := sources[i]
	s.ground = ground if not is_nan(ground) else s.ground + pos.y - (s.pos as Vector3).y
	s.pos = pos
	if _pools and i < _pools.multimesh.visible_instance_count:
		_place_fake(i)
	for k in _slot.size():
		if _slot[k].src == i:
			_omni[k].position = pos


func index_of(id: String) -> int:
	for i in sources.size():
		if sources[i].id == id:
			return i
	return -1


## Puts the real lights on their sources at once (no fade): after a build or a teleport.
func settle() -> void:
	_assign()
	for sl in _slot:
		sl.src = sl.want
		sl.level = 1.0 if sl.src >= 0 else 0.0
	_refresh()


func clear() -> void:
	_settled = false
	_dirty = false
	_static = true
	for o in _omni:
		o.free()
	_omni.clear()
	_slot.clear()
	sources.clear()
	for n in [_pools, _halos]:
		if n:
			n.free()
	_pools = null
	_halos = null


## dusk 0 day .. 1 night; abyss 0 B .. 1 C. Night-only sources fade in with dusk, abyss sources with C.
func set_look(dusk: float, abyss: float) -> void:
	_dusk = dusk
	_abyss = abyss
	if _dirty:   # sources were added since: build their buffers first (this calls back here)
		_rebuild()
		return
	var lamp := smoothstep(0.25, 0.8, dusk)
	var lit := 0
	for s in sources:
		var e: float = s.energy
		if s.night_only:
			e *= lamp
		if s.abyss:
			e *= abyss
		s.lit = e
		if e > 0.01:
			lit += 1
	stats.lit = lit
	if _settled:
		_refresh()
	else:
		_settled = true
		settle()


func _process(delta: float) -> void:
	if _dirty:
		_rebuild()
	if _omni.is_empty():
		return
	_t += delta
	for i in _omni.size():   # living fire, only on the few real lights
		var src: int = _slot[i].src
		if src >= 0 and _omni[i].visible and sources[src].flicker > 0.0:
			var ph := _t * 7.0 + src * 2.4
			_omni[i].light_energy = _slot[i].get("energy", 0.0) * (1.0 + float(sources[src].flicker) * (0.6 * sin(ph) + 0.4 * sin(ph * 2.7)))
	_timer -= delta
	if _timer <= 0.0:
		_timer = reassign_seconds
		_assign()
	var moved := false
	for i in _omni.size():
		var sl := _slot[i]
		if sl.want != sl.src:
			sl.level = maxf(0.0, sl.level - delta * FADE_SPEED)
			if sl.level <= 0.0:
				sl.src = sl.want
			moved = true
		elif sl.src >= 0 and sl.level < 1.0:
			sl.level = minf(1.0, sl.level + delta * FADE_SPEED)
			moved = true
	if moved:
		_refresh()


## Picks the real lights: the most visible lit sources near the focus, current ones favoured.
func _assign() -> void:
	var held := {}
	for sl in _slot:
		if sl.src >= 0:
			held[sl.src] = true
	var scored := []
	for i in sources.size():
		var s := sources[i]
		if s.lit <= 0.01:
			continue
		var r: float = s.range
		var d2 := focus.distance_squared_to(s.pos)
		var score: float = s.lit * r * r / (d2 + r * r) / (1.0 + 0.1 * float(s.priority))
		if held.has(i):
			score *= 1.25
		scored.append([score, i])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var want := {}
	for k in mini(_omni.size(), scored.size()):
		want[scored[k][1]] = true
	# keep slots that already show a wanted source, hand the others the rest
	var free_src := want.keys()
	for sl in _slot:
		if sl.src >= 0 and want.has(sl.src):
			sl.want = sl.src
			free_src.erase(sl.src)
		else:
			sl.want = -1
	for sl in _slot:
		if sl.want == -1 and not free_src.is_empty():
			sl.want = free_src.pop_back()


func _refresh() -> void:
	var on := 0
	var real_level := {}
	for i in _omni.size():
		var sl := _slot[i]
		var o := _omni[i]
		if sl.src < 0:
			o.visible = false
			continue
		var s := sources[sl.src]
		var e: float = s.lit * lerpf(0.8, 1.6, _dusk) * sl.level
		o.position = s.pos
		o.light_color = s.color
		o.light_energy = e
		sl.energy = e
		o.omni_range = s.range
		o.visible = e > 0.01
		if o.visible:
			on += 1
			real_level[sl.src] = sl.level
	stats.omni_on = on
	if _pools == null:
		return
	var pm := _pools.multimesh
	var hm := _halos.multimesh
	var halo_day := lerpf(0.3, 1.0, smoothstep(0.1, 0.7, _dusk))
	for i in sources.size():
		var s := sources[i]
		var c: Color = s.color
		# a real light already brightens the ground: its pool steps back
		var pool: float = s.lit * POOL_GAIN * (1.0 - 0.9 * float(real_level.get(i, 0.0)))
		pm.set_instance_color(i, Color(c.r * pool, c.g * pool, c.b * pool, 1.0))
		var h: float = s.lit * halo_gain * halo_day
		hm.set_instance_color(i, Color(c.r * h, c.g * h, c.b * h, 1.0))


func _build_fakes() -> void:
	if sources.is_empty():
		return
	if _mat_pool == null:
		var sh := load("res://modules/visual_direction/shaders/vd_light_fake.gdshader") as Shader
		_mat_pool = ShaderMaterial.new()
		_mat_pool.shader = sh
		_mat_pool.set_shader_parameter(&"softness", 1.6)
		_mat_halo = ShaderMaterial.new()
		_mat_halo.shader = sh
		_mat_halo.set_shader_parameter(&"halo", true)
		_mat_halo.set_shader_parameter(&"softness", 2.6)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2, 2)
	plane.material = _mat_pool
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.material = _mat_halo
	_capacity = nearest_po2(maxi(8, sources.size()))
	_pools = _make_mm("LightPools", plane)
	_halos = _make_mm("LightHalos", quad)
	_fill()


func _place_fake(i: int) -> void:
	var s := sources[i]
	var p: Vector3 = s.pos
	var pr: float = s.range * 0.55
	_pools.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(pr, 1.0, pr)), Vector3(p.x, s.ground + 0.1, p.z)))
	_halos.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.35 + 0.1 * s.range)), p))


func _fill() -> void:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for i in sources.size():
		_place_fake(i)
		var s := sources[i]
		var p: Vector3 = s.pos
		var r: float = s.range + (0.0 if _static else 12.0)   # room for moving lights
		lo = lo.min(Vector3(p.x - r, s.ground - 1.0, p.z - r))
		hi = hi.max(Vector3(p.x + r, p.y + 2.0, p.z + r))
	for m: MultiMeshInstance3D in [_pools, _halos]:
		m.multimesh.visible_instance_count = sources.size()
		m.custom_aabb = AABB(lo, hi - lo) if not sources.is_empty() else AABB()   # halos are moved towards the camera in the shader


## After add / remove: buffers are reused and only grow by doubling.
func _rebuild() -> void:
	_dirty = false
	_static = false
	stats.sources = sources.size()
	if _pools == null or sources.size() > _capacity:
		for n in [_pools, _halos]:
			if n:
				n.free()
		_pools = null
		_halos = null
		_build_fakes()
	else:
		_fill()
	set_look(_dusk, _abyss)
	_timer = 0.0


func _make_mm(n: String, mesh: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = _capacity
	for i in _capacity:
		mm.set_instance_color(i, Color.BLACK)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = n
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func describe() -> Dictionary:
	return stats.duplicate()
