class_name VDLocation
extends Node3D
## The prototype location: one composition in the approved look B (Detailed Fantasy), the look C
## (Abyss Fantasy) or the archived style A; day, evening or night; four quality presets. The look
## is independent of the preset. Everything is procedural and deterministic.
##
##   var loc := VDLocation.new()
##   add_child(loc)
##   loc.configure(&"B", false, VDQuality.HIGH)     # look, night, preset (rebuilds what changed)
##   loc.smooth = true                              # ease later look / time changes (1.6 s)
##   loc.set_look(&"auto", &"evening")              # B / C / auto (C in the evening and at night)
##   loc.hero                                      # CLCharacter (character library)
##
## B and C share one geometry (geo = B); C is light, fog, grading, water and fire colours and an
## abyss layer (crystals, runes on the standing stone, violet light, motes) that dissolves in with
## `abyss` (0..1). Changing B <-> C or the time of day never rebuilds anything.
##
## Layout (metres, +X east, +Z south towards the default camera): clearing with the hero and a
## burning campfire at the centre, house (west), garden, small forge (north), lake with a fishing
## dock and a rowing boat (east), an extinguished campfire on the shore, a standing stone, forest
## around. One ordinary animal (deer) and one fantasy creature (dew slime).

signal rebuilt

const WATER_Y := -0.32
const HALF := 36.0
const LAKE_C := Vector2(13.0, -2.5)
const LAKE_R := Vector2(8.2, 6.6)
const HERO_POS := Vector3(0.9, 0.0, 2.3)
## Buildings: kind -> [position xz, yaw degrees, pad radius]
const PLACES := {
	&"house": [Vector2(-8.6, -4.4), 0.0, 4.6],
	&"garden": [Vector2(-8.4, 3.9), 0.0, 3.4],
	&"forge": [Vector2(0.6, -8.6), 0.0, 3.2],
	&"campfire": [Vector2(3.0, 0.4), 0.0, 1.9],
	&"campfire_out": [Vector2(7.4, 6.4), 25.0, 1.6],
	&"dock": [Vector2(4.4, -3.4), 0.0, 0.0],
	&"boat": [Vector2(9.4, -1.6), 18.0, 0.0],
}
const PATHS := [
	[Vector2(-7.0, -1.6), Vector2(-4.5, 0.2), Vector2(-1.0, 1.0), Vector2(1.6, 1.0)],
	[Vector2(-1.2, 0.8), Vector2(-0.2, -3.0), Vector2(0.6, -6.6)],
	[Vector2(3.8, 0.6), Vector2(4.6, -1.6), Vector2(5.0, -3.4)],
	[Vector2(-5.2, -0.1), Vector2(-7.6, 1.6), Vector2(-8.0, 2.0)],
]

## Look: &"B", &"C", &"auto" (B by day, C in the evening and at night) or the archived &"A".
@export var style: StringName = &"A"
@export var night := false            ## true while time_of_day is night (0.4.2 API)
@export var time_of_day: StringName = &"day"   ## day, evening, night
@export var quality := VDQuality.HIGH
## Ease look and time changes over LOOK_SECONDS (the app); false applies them at once (tests).
var smooth := false
const LOOK_SECONDS := 1.6
const DUSK := {&"day": 0.0, &"evening": 0.5, &"night": 1.0}
var geo: StringName = &"B"      ## geometry style: A (archive) or B (B and C)
var abyss := 0.0                ## current B -> C blend (0..1, eased in _apply_look)
var dusk := 0.0                 ## current day 0 -> evening 0.5 -> night 1
var _abyss_goal := 0.0
var _dusk_goal := 0.0
var _abyss_layer := []          ## [{node, mats, on_c}] dissolved by abyss (vd_full)
var _motes: CPUParticles3D
var _motes_mat: StandardMaterial3D

var preset: Dictionary
var sun: DirectionalLight3D
var env: Environment
var world_env: WorldEnvironment
var hero: CLCharacter
## Appearance of the hero (VDRaces appearance draft). Empty: the default Lepus. Set before
## configure() or change it live with set_hero_look().
var hero_look: Dictionary = {}
var deer: CLAnimal
var slime: VDCreature
var content: Node3D
var stats := {}

var _trees := []        ## [{id (VDOcclusion object), center}]
var _fadeables := []    ## [{kind, id (VDOcclusion object)}]
var occlusion: VDOcclusion
var lights: VDLightBudget   ## real point lights + fake pools / halos (core/vd_light_budget.gd)
var _light_defs := []   ## [[pos, colour, energy, range, night_only, priority]]
var _fires: Array[Node3D] = []
var _ao := PackedFloat32Array()
var _built_key := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if content == null:
		configure(style, night, quality)


## Applies a look / time / preset. Geometry is rebuilt only when the geometry style (A or B) or
## the preset changes; B <-> C and the time of day only update light, materials and the abyss layer
## (eased when `smooth`). p_time overrides p_night (&"day", &"evening", &"night").
func configure(p_style: StringName, p_night: bool, p_quality: int, p_time: StringName = &"") -> void:
	style = p_style
	time_of_day = p_time if DUSK.has(p_time) else (&"night" if p_night else &"day")
	night = time_of_day == &"night"
	quality = p_quality
	preset = VDQuality.get_preset(quality)
	_ensure_env()
	geo = VDStyle.geo(style)
	var key := "%s|%d" % [geo, quality]
	var fresh := key != _built_key
	if fresh:
		_build()
		_built_key = key
	if fresh or lights == null or lights.omni_cap != int(preset.omni):
		_make_lights()
	VDQuality.apply(get_viewport(), sun, quality)
	_abyss_goal = abyss_goal(style, time_of_day)
	_dusk_goal = DUSK[time_of_day]
	if not smooth or fresh:
		abyss = _abyss_goal
		dusk = _dusk_goal
	_apply_look()
	rebuilt.emit()


## Look and time only (keeps the preset).
func set_look(p_style: StringName, p_time: StringName) -> void:
	configure(p_style, p_time == &"night", quality, p_time)


## Finishes a running look transition at once.
func snap_look() -> void:
	abyss = _abyss_goal
	dusk = _dusk_goal
	_apply_look()


func is_transitioning() -> bool:
	return abyss != _abyss_goal or dusk != _dusk_goal


## Abyss amount a look aims at: C 1, auto 1 in the evening and at night, else 0.
static func abyss_goal(p_style: StringName, p_time: StringName) -> float:
	match p_style:
		&"C":
			return 1.0
		&"auto":
			return 0.0 if p_time == &"day" else 1.0
	return 0.0


# ------------------------------------------------------------------ terrain function

static func _n(x: float, z: float, f: float) -> float:
	return (sin(x * f + 1.3) * cos(z * f * 0.87 - 0.4) + 0.5 * sin((x + z) * f * 1.9 + 2.1) + 0.25 * cos((x - z) * f * 3.7)) / 1.75


static func lake_u(x: float, z: float) -> float:
	var d := Vector2((x - LAKE_C.x) / LAKE_R.x, (z - LAKE_C.y) / LAKE_R.y)
	var a := atan2(d.y, d.x)
	return d.length() * (1.0 + 0.08 * sin(a * 3.0 + 0.5) + 0.05 * sin(a * 5.0 - 1.0))


static func path_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 99.0
	for line in PATHS:
		for i in (line as Array).size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a + (b - a) * t))
	return best


## Ground height at (x, z) in metres.
static func height(x: float, z: float) -> float:
	var land := 0.22 * _n(x, z, 0.16) + 0.1 * _n(x + 7.0, z - 3.0, 0.41)
	land += 2.8 * smoothstep(11.0, 33.0, -z + 0.2 * x)
	land += 1.4 * smoothstep(15.0, 34.0, -x)
	land += 0.8 * smoothstep(14.0, 32.0, z)
	# flat pads under buildings
	var flat := 0.0
	for k in PLACES:
		var pl: Array = PLACES[k]
		var r := float(pl[2])
		if r <= 0.0:
			continue
		var d := Vector2(x, z).distance_to(pl[0])
		flat = maxf(flat, 1.0 - smoothstep(r, r + 2.5, d))
	var clear := 1.0 - smoothstep(9.0, 16.0, Vector2(x + 1.0, (z - 0.5) * 1.3).length())
	land = lerpf(land, land * 0.35, clear)
	land = lerpf(land, 0.05, flat)
	land -= 0.05 * (1.0 - smoothstep(0.4, 0.95, path_dist(x, z)))
	var u := lake_u(x, z)
	if u < 1.45:
		var bed := lerpf(-2.1, 0.02, smoothstep(0.0, 1.0, u * u))
		land = lerpf(bed, land, smoothstep(0.95, 1.45, u))
	return land


func _splat(x: float, z: float, h: float, slope: float) -> Color:
	var sh := VDStyle.shape(geo)
	var tn: float = sh.terrain_noise
	var n1 := _n(x * 0.7, z * 0.7, 0.21) * 0.5 + 0.5
	var n2 := _n(x * 2.3 + 11.0, z * 2.1, 0.45) * 0.5 + 0.5
	var c := VDStyle.c(geo, "grass").lerp(VDStyle.c(geo, "grass2"), smoothstep(0.3, 0.8, n1))
	c = c.lerp(VDStyle.c(geo, "grass_dark"), smoothstep(0.55, 0.95, 1.0 - n1) * 0.55 * tn)
	c = c.lerp(VDStyle.c(geo, "grass_dry"), smoothstep(0.72, 0.95, n2) * 0.45 * tn)
	# forest floor: darker grass with leaf litter
	var forest := smoothstep(11.0, 17.0, Vector2(x + 1.0, (z - 0.5) * 1.3).length())
	c = c.lerp(VDStyle.c(geo, "grass_dark").lerp(VDStyle.c(geo, "dirt"), 0.25 * tn), forest * 0.55)
	# pads: packed earth around the forge and fires, trampled grass at the house and garden
	for k in PLACES:
		var pl: Array = PLACES[k]
		var r := float(pl[2])
		if r <= 0.0:
			continue
		var d := Vector2(x, z).distance_to(pl[0])
		var amount := 0.85 if k in [&"forge", &"campfire", &"campfire_out"] else 0.35
		var rr := r * (0.75 if k in [&"forge", &"campfire", &"campfire_out"] else 0.95)
		c = c.lerp(VDStyle.c(geo, "dirt"), (1.0 - smoothstep(rr * 0.6, rr + 0.4 * n2, d)) * amount)
	var pd := path_dist(x, z)
	var w := 0.62 + 0.22 * n2
	c = c.lerp(VDStyle.c(geo, "dirt"), 1.0 - smoothstep(w, w + 0.35, pd))
	c = c.lerp(VDStyle.c(geo, "path"), (1.0 - smoothstep(w * 0.45, w * 0.9, pd)) * 0.85)
	var u := lake_u(x, z)
	var sand := 1.0 - smoothstep(1.0, 1.2 + 0.08 * n2, u)
	c = c.lerp(VDStyle.c(geo, "sand"), sand)
	if h < WATER_Y + 0.12:
		c = VDStyle.c(geo, "sand_wet").lerp(VDStyle.c(geo, "lakebed"), smoothstep(WATER_Y, WATER_Y - 1.2, h))
	c = c.lerp(VDStyle.c(geo, "rock"), smoothstep(0.35, 0.6, slope) * 0.7)
	return c


# ------------------------------------------------------------------ build

func _clear() -> void:
	if content:
		remove_child(content)
		content.queue_free()
	content = Node3D.new()
	content.name = "Content"
	add_child(content)
	_trees.clear()
	_fadeables.clear()
	if occlusion == null:
		occlusion = VDOcclusion.new()
		occlusion.name = "Occlusion"
		add_child(occlusion)
	occlusion.clear()
	var ms := VDMaterials.get_set(geo)
	occlusion.add_materials([ms.lit, ms.foliage, ms.trees, ms.trunks, ms.glow, ms.window, ms.ember])
	VDMaterials.drop_copies()
	if lights:
		lights.clear()
	_light_defs.clear()
	_fires.clear()
	_abyss_layer.clear()
	_motes = null


func _build() -> void:
	var t0 := Time.get_ticks_msec()
	_clear()
	_rng.seed = 20260421
	var tree_list := _place_trees()
	_stamp_ao(tree_list)
	_build_terrain()
	_build_water()
	_build_trees(tree_list)
	_build_scatter()
	_build_buildings()
	_build_actors()
	_build_effects()
	stats.build_ms = Time.get_ticks_msec() - t0
	stats.trees = tree_list.size()


func _build_terrain() -> void:
	var step: float = preset.terrain_step
	var n := int(HALF * 2.0 / step)
	var b := VDMesh.new(1)
	var hs := PackedFloat32Array()
	hs.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			hs[j * (n + 1) + i] = height(-HALF + i * step, -HALF + j * step)
	for j in n + 1:
		for i in n + 1:
			var x := -HALF + i * step
			var z := -HALF + j * step
			var h := hs[j * (n + 1) + i]
			var hx := hs[j * (n + 1) + mini(i + 1, n)] - hs[j * (n + 1) + maxi(i - 1, 0)]
			var hz := hs[mini(j + 1, n) * (n + 1) + i] - hs[maxi(j - 1, 0) * (n + 1) + i]
			var nrm := Vector3(-hx, 2.0 * step, -hz).normalized()
			var c := _splat(x, z, h, 1.0 - nrm.y + absf(hx + hz) * 0.0)
			c.a = _ao_at(x, z)
			b.pos.append(Vector3(x, h, z))
			b.nrm.append(nrm)
			b.col.append(c)
			b.uv.append(Vector2.ZERO)
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			b.tri(a, a + 1, a + n + 1)
			b.tri(a + 1, a + n + 2, a + n + 1)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = b.commit(null, VDMaterials.get_set(geo).terrain)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	content.add_child(mi)
	stats.terrain_tris = b.tri_count()


func _build_water() -> void:
	var step := 0.6 if preset.water > 0.0 else 1.2
	var x0 := LAKE_C.x - LAKE_R.x * 1.35
	var z0 := LAKE_C.y - LAKE_R.y * 1.35
	var nx := int(LAKE_R.x * 2.7 / step)
	var nz := int(LAKE_R.y * 2.7 / step)
	var b := VDMesh.new(2)
	var ids := {}
	for j in nz + 1:
		for i in nx + 1:
			var x := x0 + i * step
			var z := z0 + j * step
			var h := height(x, z)
			var d := WATER_Y - h
			if d < -0.35:
				continue
			ids[Vector2i(i, j)] = b.vcount()
			b.pos.append(Vector3(x, WATER_Y, z))
			b.nrm.append(Vector3.UP)
			b.col.append(Color.WHITE)
			b.uv.append(Vector2(clampf(d / 1.6, 0.0, 1.0), maxf(d, 0.0) * 2.2))
	for j in nz:
		for i in nx:
			var k := [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]
			if ids.has(k[0]) and ids.has(k[1]) and ids.has(k[2]) and ids.has(k[3]):
				b.tri(ids[k[0]], ids[k[1]], ids[k[2]])
				b.tri(ids[k[1]], ids[k[3]], ids[k[2]])
	var mi := MeshInstance3D.new()
	mi.name = "Lake"
	mi.mesh = b.commit(null, VDMaterials.get_set(geo).water)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	content.add_child(mi)


# ------------------------------------------------------------------ trees

func _tree_ok(p: Vector2) -> bool:
	if Vector2(p.x + 1.0, (p.y - 0.5) * 1.3).length() < 12.0 + 2.0 * _n(p.x, p.y, 0.3):
		return false
	if lake_u(p.x, p.y) < 1.3:
		return false
	for k in PLACES:
		var pl: Array = PLACES[k]
		if p.distance_to(pl[0]) < float(pl[2]) + (2.2 if k != &"dock" else 4.0):
			return false
	if p.y > 5.0 and p.y < 16.0 and absf(p.x - 1.0) < 9.0:
		return false
	return absf(p.x) < HALF - 1.0 and absf(p.y) < HALF - 1.0


func _place_trees() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 777
	var pts: Array[Vector2] = []
	var cell := 3.6
	var grid := {}
	var tries := 2400
	for i in tries:
		var p := Vector2(r.randf_range(-HALF + 1.0, HALF - 1.0), r.randf_range(-HALF + 1.0, HALF - 1.0))
		if not _tree_ok(p):
			continue
		var gk := Vector2i(floori(p.x / cell), floori(p.y / cell))
		var ok := true
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for q: Vector2 in grid.get(gk + Vector2i(dx, dz), []):
					if q.distance_to(p) < cell * (0.85 + 0.25 * (_n(p.x, p.y, 0.5) * 0.5 + 0.5)):
						ok = false
		if not ok:
			continue
		pts.append(p)
		if not grid.has(gk):
			grid[gk] = []
		grid[gk].append(p)
	# hand-placed trees that frame the clearing (one in the foreground for the see-through fade)
	pts.append(Vector2(-1.5, 17.5))
	var out := []
	for p in pts:
		var u := lake_u(p.x, p.y)
		var roll := r.randf()
		var kind := &"oak"
		if p.y < -13.0 or p.x < -22.0:
			kind = &"pine" if roll < 0.62 else (&"oak" if roll < 0.88 else &"birch")
		elif u < 1.9:
			kind = &"birch" if roll < 0.55 else &"oak"
		else:
			kind = &"oak" if roll < 0.62 else (&"birch" if roll < 0.82 else &"pine")
		var vroll := r.randi()
		out.append({"kind": kind, "variant": vroll % 4 if geo == &"A" else VDTrees.pick_variant(vroll >> 4), "pos": Vector3(p.x, height(p.x, p.y) - 0.05, p.y),
			"yaw": r.randf() * TAU, "scale": r.randf_range(0.85, 1.15), "tint": r.randf_range(-1.0, 1.0)})
	return out


func _stamp_ao(trees: Array) -> void:
	var n := int(HALF * 2.0)
	_ao.resize((n + 1) * (n + 1))
	_ao.fill(1.0)
	for t in trees:
		var p: Vector3 = t.pos
		var rad := 2.6 * float(t.scale)
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var i := int(p.x + HALF) + dx
				var j := int(p.z + HALF) + dz
				if i < 0 or j < 0 or i > n or j > n:
					continue
				var d := Vector2(i - HALF - p.x, j - HALF - p.z).length()
				var k := j * (n + 1) + i
				_ao[k] = minf(_ao[k], lerpf(0.62, 1.0, smoothstep(0.4, rad, d)))
	for k in PLACES:
		var pl: Array = PLACES[k]
		if k in [&"house", &"forge"]:
			var c: Vector2 = pl[0]
			for dz in range(-5, 6):
				for dx in range(-5, 6):
					var i := int(c.x + HALF) + dx
					var j := int(c.y + HALF) + dz
					var d := Vector2(dx, dz).length()
					var idx := j * (n + 1) + i
					if idx >= 0 and idx < _ao.size():
						_ao[idx] = minf(_ao[idx], lerpf(0.75, 1.0, smoothstep(2.5, 4.5, d)))


func _ao_at(x: float, z: float) -> float:
	var n := int(HALF * 2.0)
	var fx := clampf(x + HALF, 0.0, n - 0.001)
	var fz := clampf(z + HALF, 0.0, n - 0.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := lerpf(_ao[j * (n + 1) + i], _ao[j * (n + 1) + i + 1], tx)
	var b := lerpf(_ao[(j + 1) * (n + 1) + i], _ao[(j + 1) * (n + 1) + i + 1], tx)
	return lerpf(a, b, tz)


## Trees are grouped by kind / variant and by 12 m chunks (frustum culling per chunk); each chunk
## has a fine and a coarse MultiMesh switched by visibility range (distance to the camera).
const TREE_CHUNK := 16.0      ## HIGH / ULTRA; LOW / MEDIUM use 12 m (measured: larger chunks draw more)
const TREE_LOD_SWITCH := 38.0


func _build_trees(trees: Array) -> void:
	var groups := {}
	var chunk := TREE_CHUNK if int(preset.lod) == 0 else 12.0
	for t in trees:
		var p: Vector3 = t.pos
		var ck := Vector2i(floori(p.x / chunk), floori(p.z / chunk))
		# LOW / MEDIUM: the three adult shapes share one mesh (4 meshes per kind, as in 0.4.2)
		var v: int = t.variant if geo == &"A" or int(preset.lod) == 0 else VDTrees.lod_variant(t.variant)
		var key := "%s|%d|%d|%d" % [t.kind, v, ck.x, ck.y]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
	var lod0: int = preset.lod
	var lod1: int = mini(lod0 + 1, 2)
	for key: String in groups:
		var list: Array = groups[key]
		var kind := StringName(key.get_slice("|", 0))
		var variant := int(key.get_slice("|", 1))
		var center := Vector3((int(key.get_slice("|", 2)) + 0.5) * chunk, 0.0, (int(key.get_slice("|", 3)) + 0.5) * chunk)
		var cano: Array = VDNature.canopy(kind, variant, geo)
		var mms := []
		for li in (2 if lod1 != lod0 else 1):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = VDNature.get_mesh(kind, geo, variant, lod0 if li == 0 else lod1)
			mm.instance_count = list.size()
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Trees_%s_L%d" % [key.replace("|", "_"), li]
			mmi.multimesh = mm
			mmi.position = center
			if lod1 != lod0:
				mmi.visibility_range_begin = 0.0 if li == 0 else TREE_LOD_SWITCH
				mmi.visibility_range_end = TREE_LOD_SWITCH if li == 0 else 0.0
			content.add_child(mmi)
			mms.append(mm)
		for i in list.size():
			var t: Dictionary = list[i]
			var s: float = t.scale
			var xf := Transform3D(Basis(Vector3.UP, t.yaw).scaled(Vector3.ONE * s), t.pos)
			var tint: float = t.tint
			var col := Color(1.0 + 0.05 * tint, 1.0 + 0.03 * tint, 1.0 - 0.04 * tint)
			for mm: MultiMesh in mms:
				mm.set_instance_transform(i, Transform3D(xf.basis, xf.origin - center))
				mm.set_instance_color(i, col)
				mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
			var crown: Vector3 = xf * (cano[0] as Vector3)
			var id := occlusion.add_tree(mms, i, crown, float(cano[1]) * s, xf.origin, 0.22 * s)
			_trees.append({"id": id, "center": crown})


# ------------------------------------------------------------------ scatter

func _mm(kind: StringName, variant: int, xfs: Array, mat_custom := false, shadow := true) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = mat_custom
	mm.mesh = VDNature.get_mesh(kind, geo, variant, mini(preset.lod, 1))
	mm.instance_count = xfs.size()
	for i in xfs.size():
		var e: Array = xfs[i]
		mm.set_instance_transform(i, e[0])
		if mat_custom:
			mm.set_instance_color(i, e[1])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "MM_%s_%d" % [kind, variant]
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in [&"grass", &"flowers", &"reeds"]:
		mmi.layers = 1 << (VDLightBudget.LAYER_SMALL_PLANTS - 1)   # mobile point lights skip it
	content.add_child(mmi)


func _ground_xf(x: float, z: float, yaw: float, s: float, sink := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(x, height(x, z) - sink, z))


func _grass_ok(x: float, z: float) -> float:
	if lake_u(x, z) < 1.12:
		return 0.0
	var pd := path_dist(x, z)
	if pd < 0.75:
		return 0.0
	for k in PLACES:
		var pl: Array = PLACES[k]
		var d := Vector2(x, z).distance_to(pl[0])
		var r := float(pl[2])
		if k == &"dock" and absf(z + 3.4) < 1.2 and x > 4.0 and x < 10.5:
			return 0.0
		if r > 0.0 and d < r * (1.05 if k != &"garden" else 1.25):
			return 0.0
	return 1.0 - 0.6 * smoothstep(13.0, 20.0, Vector2(x + 1.0, (z - 0.5) * 1.3).length())


func _build_scatter() -> void:
	var sh := VDStyle.shape(geo)
	var r := RandomNumberGenerator.new()
	r.seed = 4321
	# grass: jittered grid in chunks of 12 m around the clearing
	var density: float = float(sh.grass) * float(preset.grass) * 2.2
	var grass_count := 0
	if density > 0.01:
		var spacing := 1.0 / sqrt(density)
		var chunk := 12.0
		var chunks := {}
		var x := -26.0
		while x < 26.0:
			var z := -24.0
			while z < 24.0:
				var px := x + r.randf_range(0.0, spacing)
				var pz := z + r.randf_range(0.0, spacing)
				var ok := _grass_ok(px, pz)
				if ok > 0.0 and r.randf() < ok and Vector2(px, pz).length() < 27.0:
					var ck := Vector2i(floori(px / chunk), floori(pz / chunk))
					if not chunks.has(ck):
						chunks[ck] = [[], [], []]
					var v := r.randi() % 3
					var dry := smoothstep(0.7, 0.95, _n(px * 2.3 + 11.0, pz * 2.1, 0.45) * 0.5 + 0.5)
					var tint := Color(1.0 + r.randf_range(-0.08, 0.08) + dry * 0.1, 1.0 + r.randf_range(-0.08, 0.08), 1.0 - dry * 0.1)
					chunks[ck][v].append([_ground_xf(px, pz, r.randf() * TAU, r.randf_range(0.8, 1.3) * (1.25 if VDStyle.shape(geo).grass > 1.2 else 1.0), 0.02), tint])
					grass_count += 1
				z += spacing
			x += spacing
		for ck in chunks:
			for v in 3:
				_mm(&"grass", v, chunks[ck][v], true, false)
	stats.grass = grass_count
	# flowers in patches
	var flowers := [[], [], []]
	var patches := int(14 * float(sh.flowers) * float(preset.flowers))
	for i in patches:
		var c := Vector2(r.randf_range(-16, 16), r.randf_range(-11, 14))
		if _grass_ok(c.x, c.y) <= 0.0:
			continue
		var v := r.randi() % 3
		for k in 6:
			var p := c + Vector2(r.randf_range(-1.2, 1.2), r.randf_range(-1.2, 1.2))
			if _grass_ok(p.x, p.y) > 0.0:
				flowers[v].append([_ground_xf(p.x, p.y, r.randf() * TAU, r.randf_range(0.9, 1.3)), Color.WHITE])
	for v in 3:
		_mm(&"flowers", v, flowers[v], true, false)
	# rocks, bushes, mushrooms, reeds
	var rocks := [[], [], []]
	var spots := [Vector2(-4.5, -2.2), Vector2(-3.8, -2.9), Vector2(6.0, 3.6), Vector2(-12.5, 0.5), Vector2(3.2, -11.5),
		Vector2(-10.6, 7.6), Vector2(15.0, 6.4), Vector2(4.5, 8.6), Vector2(-6.0, 10.5), Vector2(10.2, -9.8),
		Vector2(-2.0, -10.6), Vector2(18.0, -8.0), Vector2(7.0, -6.0), Vector2(-16.0, -6.5)]
	for i in spots.size():
		var p: Vector2 = spots[i]
		rocks[i % 3].append([_ground_xf(p.x, p.y, r.randf() * TAU, r.randf_range(0.7, 1.4), 0.05)])
	for v in 3:
		_mm(&"rock", v, rocks[v])
	var bushes := [[], [], []]
	var bspots := [Vector2(-12.8, -1.5), Vector2(-13.5, 2.3), Vector2(-5.2, -8.0), Vector2(6.4, -9.5), Vector2(-11.2, 9.0),
		Vector2(1.5, 10.3), Vector2(9.0, 9.5), Vector2(-4.5, 11.0), Vector2(4.2, -12.6), Vector2(-14.0, -8.0),
		Vector2(17.5, 4.0), Vector2(20.0, -6.0), Vector2(-1.5, -13.0), Vector2(11.5, 11.0)]
	for i in bspots.size():
		var p: Vector2 = bspots[i]
		bushes[i % 3].append([_ground_xf(p.x, p.y, r.randf() * TAU, r.randf_range(0.9, 1.4), 0.1)])
	for v in 3:
		_mm(&"bush", v, bushes[v])
	var shrooms := []
	for p in [Vector2(-13.6, -2.4), Vector2(-5.6, 8.6), Vector2(5.4, -10.4), Vector2(14.8, 7.4), Vector2(-3.6, -11.6)]:
		shrooms.append([_ground_xf(p.x, p.y, r.randf() * TAU, r.randf_range(1.0, 1.4))])
	_mm(&"mushrooms", 0, shrooms)
	var reeds := []
	for i in 16:
		var a := r.randf_range(-2.4, 2.6)
		var u := r.randf_range(0.97, 1.08)
		var p := LAKE_C + Vector2(cos(a) * LAKE_R.x, sin(a) * LAKE_R.y) * u
		if absf(p.y + 3.4) < 1.6 and p.x < 10.0:
			continue
		reeds.append([_ground_xf(p.x, p.y, r.randf() * TAU, r.randf_range(0.8, 1.2), 0.05)])
	_mm(&"reeds", 0, reeds, false, false)
	# single large pieces
	for e in [[&"boulder", 0, Vector2(-13.4, 6.6), 20.0], [&"boulder", 1, Vector2(11.6, 9.4), 80.0], [&"boulder", 2, Vector2(-3.4, -13.0), 140.0],
			[&"boulder", 0, Vector2(16.4, -10.5), 200.0], [&"stump", 0, Vector2(-4.6, -8.2), 0.0], [&"stump", 1, Vector2(5.6, -9.2), 60.0],
			[&"log", 0, Vector2(-14.2, -2.0), 70.0], [&"menhir", 0, Vector2(-4.6, 8.6), 15.0]]:
		var p: Vector2 = e[2]
		var mi := MeshInstance3D.new()
		mi.mesh = VDNature.get_mesh(e[0], geo, e[1], mini(preset.lod, 1))
		mi.transform = _ground_xf(p.x, p.y, deg_to_rad(e[3]), 1.0, 0.08)
		mi.name = String(e[0])
		content.add_child(mi)
		if e[0] == &"menhir" and geo != &"A":
			# the C look turns the mossy stone into obsidian with violet runes (dissolve)
			_abyss_layer.append({"node": mi, "mats": _private_materials(mi), "on_c": false})
			var mc := MeshInstance3D.new()
			mc.mesh = VDNature.get_mesh(&"menhir", &"C", 0, mini(preset.lod, 1))
			mc.transform = mi.transform
			mc.name = "menhir_abyss"
			content.add_child(mc)
			_abyss_layer.append({"node": mc, "mats": _own_glow(mc), "on_c": true})
	if geo != &"A":
		# abyss layer of the C look (B geometry): crystals and the stone's violet light
		for e in [[Vector2(-3.4, 9.6), 0], [Vector2(-5.8, 7.9), 1], [Vector2(17.6, -4.6), 2], [Vector2(12.2, 8.6), 0]]:
			var p: Vector2 = e[0]
			var mi := MeshInstance3D.new()
			mi.mesh = VDNature.get_mesh(&"crystals", &"C", e[1], 0)
			mi.transform = _ground_xf(p.x, p.y, float(e[1]), 1.0, 0.05)
			mi.name = "crystals"
			content.add_child(mi)
			_abyss_layer.append({"node": mi, "mats": _own_glow(mi), "on_c": true})
		_light_defs.append([Vector3(-4.6, height(-4.6, 8.6) + 1.6, 9.4), VDStyle.c(&"C", "abyss_glow"), 1.2, 5.0, false, 2, true])


# ------------------------------------------------------------------ buildings, actors, effects

func _build_buildings() -> void:
	for kind: StringName in PLACES:
		var pl: Array = PLACES[kind]
		var p: Vector2 = pl[0]
		var y := height(p.x, p.y)
		if kind == &"dock":
			y = WATER_Y + 0.12
		elif kind == &"boat":
			y = WATER_Y - 0.28
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(pl[1])), Vector3(p.x, y, p.y))
		var parts := VDBuildings.get_parts(kind, geo, preset.lod)
		var ms := VDBuildings.meshes(parts, geo)
		var nodes := []
		var body := MeshInstance3D.new()
		body.name = String(kind)
		body.mesh = ms.mesh
		body.transform = xf
		content.add_child(body)
		nodes.append(body)
		if ms.roof:
			var roof := MeshInstance3D.new()
			roof.name = String(kind) + "_roof"
			roof.mesh = ms.roof
			roof.transform = xf
			content.add_child(roof)
			nodes.append(roof)
		if parts.has("shape"):
			var body_mats := _private_materials(body)
			var roof_mats := _private_materials(nodes[1]) if nodes.size() > 1 else []
			var sh: Array = parts.shape
			var fp: Array = parts.get("footprint", [Vector3.ZERO, Vector3.ZERO])
			var id := occlusion.add_building(body_mats, roof_mats, xf * Transform3D(Basis.IDENTITY, sh[0]), sh[1],
				xf * Transform3D(Basis.IDENTITY, fp[0]), fp[1])
			_fadeables.append({"kind": kind, "id": id})
		for l in parts.lights:
			var prio := 0 if l[1] == "ember" else (1 if not l[4] else 3)
			_light_defs.append([xf * (l[0] as Vector3), VDStyle.c(geo, l[1]), l[2], l[3], l[4], prio])
		for f in parts.fires:
			_add_fire(xf * (f[0] as Vector3), float(f[1]))
		if float(preset.motes) >= 1.0:
			for s in parts.smoke:
				_add_smoke(xf * (s as Vector3), kind == &"campfire_out")


func _add_fire(at: Vector3, s: float) -> void:
	var root := Node3D.new()
	root.name = "Fire"
	root.position = at
	content.add_child(root)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.62, 0.95)
	qm.center_offset = Vector3(0, 0.47, 0)
	qm.material = VDMaterials.get_set(geo).fire
	var n: int = preset.fire_cards
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / n
		var k := 1.0 if i == 0 else 0.62
		mi.position = Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 0.14 * s)
		mi.scale = Vector3.ONE * s * k
		if i > 0:
			mi.material_override = VDMaterials.get_set(geo).fire_small
		root.add_child(mi)
	_fires.append(root)


func _add_smoke(at: Vector3, thin: bool) -> void:
	var p := CPUParticles3D.new()
	p.name = "Smoke"
	p.position = at
	p.amount = 6 if thin else 10
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.direction = Vector3(0.2, 1, 0)
	p.spread = 12.0
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.55
	p.gravity = Vector3(0.12, 0.05, 0.0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 0.8
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.85, 0.85, 0.88, 0.0))
	grad.set_color(1, Color(0.85, 0.85, 0.88, 0.0))
	grad.add_point(0.2, Color(0.82, 0.82, 0.85, 0.28 if not thin else 0.16))
	p.color_ramp = grad
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.8)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var img := Image.create(32, 32, false, Image.FORMAT_LA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.6))
	mat.albedo_texture = ImageTexture.create_from_image(img)
	qm.material = mat
	p.mesh = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	content.add_child(p)
	_motes = p
	_motes_mat = mat


## Changes the hero's race / appearance in place (no location rebuild); keeps tool and pose.
func set_hero_look(look: Dictionary) -> void:
	hero_look = look.duplicate()
	if hero is VDHero:
		(hero as VDHero).look = hero_look


func _build_actors() -> void:
	var vh := VDHero.new()
	vh.look = hero_look if not hero_look.is_empty() else VDRaces.default_appearance(&"lepus")
	hero = vh
	hero.name = "Hero"
	content.add_child(hero)
	hero.position = Vector3(HERO_POS.x, height(HERO_POS.x, HERO_POS.z), HERO_POS.z)
	hero.rotation.y = deg_to_rad(-20.0)
	hero.equip(&"axe", 2)
	deer = CharacterLibrary.create_animal(&"deer", 1)
	content.add_child(deer)
	deer.position = Vector3(9.8, height(9.8, 6.6), 6.6)
	deer.rotation.y = deg_to_rad(-120.0)
	deer.play_state(&"eat")
	slime = VDCreatures.create(&"slime", geo) as VDCreature
	content.add_child(slime)
	slime.position = Vector3(-3.6, height(-3.6, 5.6), 5.6)
	slime.rotation.y = deg_to_rad(30.0)


func _build_effects() -> void:
	var count := int(float(VDStyle.shape(&"C").motes) * float(preset.motes)) if geo != &"A" else 0
	if count <= 0:
		return
	var p := CPUParticles3D.new()
	p.name = "AbyssMotes"
	p.position = Vector3(-4.6, height(-4.6, 8.6) + 1.2, 8.6)
	p.amount = count
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 5.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.2
	p.gravity = Vector3(0, 0.03, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.07
	sm.radial_segments = 4
	sm.rings = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # alpha follows the C look
	mat.albedo_color = VDStyle.c(&"C", "abyss_glow")
	mat.emission_enabled = true
	mat.emission = VDStyle.c(&"C", "abyss_glow")
	mat.emission_energy_multiplier = 2.0
	sm.material = mat
	p.mesh = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	content.add_child(p)
	_motes = p
	_motes_mat = mat


# ------------------------------------------------------------------ light and environment

func _ensure_env() -> void:
	if sun == null:
		sun = DirectionalLight3D.new()
		sun.name = "Sun"
		add_child(sun)
	if world_env == null:
		env = Environment.new()
		world_env = WorldEnvironment.new()
		world_env.environment = env
		add_child(world_env)


func _apply_look() -> void:
	var a := smoothstep(0.0, 1.0, abyss)
	var l := VDStyle.look_light(geo, a, dusk)
	sun.light_color = VDStyle.lc(l.sun)
	sun.light_energy = l.sun_energy
	var ang: Vector2 = l.sun_angle
	sun.rotation_degrees = Vector3(ang.x, ang.y, 0)
	sun.shadow_opacity = l.shadow_opacity
	env.background_mode = Environment.BG_COLOR
	env.background_color = VDStyle.lc(l.bg)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = VDStyle.lc(l.ambient)
	env.ambient_light_energy = l.ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# without the glow post effect (mobile policy) its soft-light lift is replaced by exposure
	var glow_lift: float = l.glow if not preset.glow else 0.0
	env.tonemap_exposure = l.exposure * (1.0 + 0.28 * glow_lift)
	env.tonemap_white = 6.0
	var fog_d: float = l.fog_density
	# always on from MEDIUM up (density 0 by day): switching fog at dusk would make every material
	# need another shader variant in that frame (TASK-ART-011)
	env.fog_enabled = quality >= VDQuality.MEDIUM
	env.fog_light_color = VDStyle.lc(l.fog)
	env.fog_density = fog_d
	env.fog_sky_affect = 0.0
	var glow: float = l.glow
	env.glow_enabled = preset.glow and glow > 0.01
	env.glow_intensity = glow
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	_update_lights(a)
	_update_abyss_layer(a)
	VDMaterials.configure_look(geo, l, a, dusk, preset)


## Light sources go to VDLightBudget (TASK-ART-010): a few real point lights near the hero, a
## cheap ground pool and halo for every source. Rebuilt with the scene or when the cap changes.
func _make_lights() -> void:
	if lights == null:
		lights = VDLightBudget.new()
		lights.name = "LightBudget"
		add_child(lights)
	lights.setup(_light_defs, quality, func(x: float, z: float) -> float: return height(x, z), VDQuality.is_mobile(), int(preset.omni))


func _update_lights(a: float) -> void:
	lights.halo_gain = VDLightBudget.HALO_GAIN * (0.6 if env.glow_enabled else 1.0)
	lights.set_look(dusk, a)
	stats.lights = lights.stats.omni_on
	stats.light_sources = lights.stats.lit


## Dissolves the abyss layer in (C) and its B counterparts out (dither via vd_full, no scaling).
func _update_abyss_layer(a: float) -> void:
	for e: Dictionary in _abyss_layer:
		var hide := 1.0 - a if e.on_c else a
		for m: ShaderMaterial in e.mats:
			m.set_shader_parameter(&"vd_full", hide)
		(e.node as Node3D).visible = hide < 0.999
	if _motes:
		_motes.visible = a > 0.01
		_motes_mat.albedo_color.a = a
		_motes_mat.emission_energy_multiplier = 2.0 * a


## Abyss-layer meshes built with the C palette get private copies of this geometry's glow
## material (one material set for B and C; the copy keeps its own vd_full for the dissolve).
func _own_glow(n: MeshInstance3D) -> Array:
	var mats := []
	var base: ShaderMaterial = VDMaterials.get_set(geo).glow
	for i in n.mesh.get_surface_count():
		var cp := VDMaterials.copy_of(base, [&"vd_fade", &"vd_full", &"vd_hole"])
		n.set_surface_override_material(i, cp)
		mats.append(cp)
	return mats


## Gives a mesh instance private copies of its occlusion-aware materials (vd_lit / vd_foliage).
func _private_materials(n: MeshInstance3D) -> Array:
	var mats := []
	for i in n.mesh.get_surface_count():
		var sm := n.mesh.surface_get_material(i) as ShaderMaterial
		if sm and sm.shader.resource_path.get_file() in ["vd_lit.gdshader", "vd_foliage.gdshader"]:
			var cp := VDMaterials.copy_of(sm, [&"vd_fade", &"vd_full", &"vd_hole"])
			n.set_surface_override_material(i, cp)
			mats.append(cp)
	return mats


# ------------------------------------------------------------------ see-through (VDOcclusion)

func _process(delta: float) -> void:
	if is_transitioning() and env != null:
		var st := delta / LOOK_SECONDS
		abyss = move_toward(abyss, _abyss_goal, st)
		dusk = move_toward(dusk, _dusk_goal, st)
		_apply_look()
	if hero == null or not is_inside_tree():
		return
	VDMaterials.set_push(geo, hero.global_position)
	if lights:
		lights.focus = hero.global_position
		stats.lights = lights.stats.omni_on
	occlusion.camera = get_viewport().get_camera_3d()
	occlusion.target = hero


## Occlusion of the first building (the house), for tests: {occluding, fade, roof}.
func occlusion_state(kind: StringName = &"house") -> Dictionary:
	for f in _fadeables:
		if f.kind == kind:
			var o: Dictionary = occlusion.objects[f.id]
			return {"occluding": o.on, "fade": o.amount, "roof": o.roof}
	return {"occluding": false, "fade": 0.0, "roof": 0.0}


## Counts for the diagnostics overlay.
func describe() -> Dictionary:
	var d := stats.duplicate()
	d.style = style
	d.geo = geo
	d.night = night
	d.time = time_of_day
	d.abyss = snappedf(abyss, 0.01)
	d.dusk = snappedf(dusk, 0.01)
	d.preset = VDQuality.NAMES[quality]
	d.lights = stats.get("lights", 0)
	if occlusion:
		d.occluding = occlusion.stats.occluding
	return d
