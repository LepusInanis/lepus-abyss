extends SceneTree
## Bakes every icon of ILIconDB into icons/<category>/<id>.png (128x128, transparent, outlined).
##
##   godot --path <sandbox> --rendering-driver opengl3 --script \
##       res://modules/interface_library/tools/il_icon_bake.gd -- [--only=id,id] [--category=fish] [--out=/abs/dir]
##
## Needs a display (xvfb-run on a server); the sandbox must link visual_library,
## character_library, underground_library, ocean_library, interface_library and (for weapon
## icons) weapon_library. 3D icons are rendered at 256 px with 4x MSAA, scaled to 128 px,
## then get a dark outline and a soft drop shadow so they read on any background.
## Same inputs give the same pixels on the same Godot version and renderer.

const Glyphs := preload("res://modules/interface_library/tools/il_glyphs.gd")
const R := 256
const S := 128
const WL_PATH := "res://modules/weapon_library/core/weapon_library.gd"

var vp: SubViewport
var cam: Camera3D
var out_root := ""
var done := 0
var missing: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			d[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	return d


func _run() -> void:
	var args := _args()
	out_root = args.get("out", ProjectSettings.globalize_path("res://modules/interface_library/icons/"))
	if not out_root.ends_with("/"):
		out_root += "/"
	_setup()
	var ids: Array = []
	var only: PackedStringArray = String(args.get("only", "")).split(",", false)
	var cat := StringName(args.get("category", ""))
	for id: StringName in ILIconDB.all():
		if only.size() > 0 and not only.has(String(id)):
			continue
		if cat != &"" and ILIconDB.all()[id].category != cat:
			continue
		ids.append(id)
	if only.is_empty() and cat == &"" or only.has("unknown"):
		ids.append(&"unknown")
	var t0 := Time.get_ticks_msec()
	for id: StringName in ids:
		await _bake(id)
	print("IL bake: %d icons written, %d missing %s, %.1f s" % [done, missing.size(), missing, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0 if missing.is_empty() else 1)


func _setup() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(R, R)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.70, 0.68, 0.78)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-50, -32, 0)
	key.light_energy = 1.15
	key.light_color = Color(1.0, 0.97, 0.92)
	vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, 140, 0)
	fill.light_energy = 0.35
	fill.light_color = Color(0.80, 0.78, 1.0)
	vp.add_child(fill)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.01
	cam.far = 200.0
	cam.current = true
	vp.add_child(cam)


# --- sources -------------------------------------------------------------------------------

## What to draw for an id: {"node": Node3D, view keys} or {"svg": String}.
## View keys: yaw / roll / tilt (model, degrees), pitch (camera), fill (share of the frame),
## badge (skill disc), crop (keep the top share of the height), pips (tool grade marks).
func source(id: StringName) -> Dictionary:
	var s := String(id)
	if Glyphs.GLYPHS.has(s):
		var col := ILStyle.ACCENT
		if s.begins_with("need_"):
			col = ILStyle.METER[StringName(s.trim_prefix("need_"))]
		return {"svg": Glyphs.svg(s, col)}
	if ILItemModels.has_model(id):
		var v := {"node": ILItemModels.create(id)}
		match id:
			&"wood", &"board":
				v.yaw = 28.0
			&"fiber":
				v.yaw = 10.0
			&"meat":
				v.yaw = -20.0
			&"supper", &"stew", &"bait":
				v.pitch = -38.0
			&"shell":
				v.pitch = -55.0
				v.yaw = 180.0
		return v
	if s == "tool_watering_can":
		return _tool(&"watering", -1)
	if s.begins_with("tool_"):
		var parts := s.split("_")
		return _tool(StringName(parts[1]), int(parts[2]) if parts.size() > 2 else -1)
	if s.begins_with("skill_"):
		var motif := {}
		match s:
			"skill_logging":
				motif = _cl_tool(&"axe", 2)
			"skill_mining":
				motif = _cl_tool(&"pickaxe", 2)
			"skill_building":
				motif = _cl_tool(&"hammer", 2)
			"skill_craft":
				motif = _vl(&"workbench")
			"skill_farm":
				motif = {"node": ILItemModels.create(&"wheat")}
			"skill_fish":
				motif = _fish(&"perch", 0)
			"skill_explore":
				motif = {"node": UndergroundLibrary.create(&"abyss_compass", 0), "pitch": -40.0}
			"skill_combat":
				motif = _weapon(&"sword", &"iron")
				if not motif.is_empty():
					motif.roll = 45.0
		if motif.is_empty():
			return {}
		motif.badge = true
		motif.fill = motif.get("fill", 0.86) * 0.78
		return motif
	if s.begins_with("outfit_"):
		var c := CharacterLibrary.create_character(StringName(s.trim_prefix("outfit_")))
		return {"node": c, "yaw": 28.0, "pitch": -12.0, "crop": 0.5, "fill": 0.98, "pose": true}
	if s.begins_with("weapon_"):
		var rest := s.trim_prefix("weapon_")
		for kind: StringName in ILIconDB.WEAPON_KINDS:
			if rest.begins_with(String(kind) + "_"):
				return _weapon(kind, StringName(rest.trim_prefix(String(kind) + "_")))
		return {}
	match id:
		&"stone":
			return {"node": UndergroundLibrary.create(&"boulder", 1), "pitch": -30.0}
		&"perch":
			return _fish(&"perch", 0)
		&"trout":
			return _fish(&"trout", 0)
		&"carp":
			return _fish(&"carp", 1)
		&"catfish":
			return _fish(&"catfish", 0)
		&"moonfish":
			return _fish(&"lanternfish", 0)
		&"mullet":
			return {"node": OceanLibrary.create(&"tuna", 0), "yaw": 90.0, "roll": 18.0, "pitch": -8.0}
		&"piece_base":
			return _vl(&"floor_stone", 0, {"pitch": -40.0})
		&"piece_wall":
			return _vl(&"wall_wood", 0, {"yaw": 40.0})
		&"piece_wall_stone":
			return _vl(&"wall_stone")
		&"piece_floor":
			return _vl(&"floor_wood", 0, {"pitch": -40.0})
		&"piece_roof":
			return _vl(&"roof_thatch")
		&"piece_door":
			return _vl(&"door_wood", 0, {"yaw": 20.0})
		&"piece_window":
			return _vl(&"window_wood", 0, {"yaw": 20.0})
		&"piece_fence":
			return _vl(&"fence_wood")
		&"piece_chest":
			return _vl(&"chest_wood")
		&"piece_bench":
			return _vl(&"workbench")
		&"piece_fire":
			return _vl(&"campfire", 0, {"pitch": -30.0, "flame": Vector3(0, 0.08, 0)})
		&"piece_lantern":
			return _vl(&"lantern_post")
		&"gear_lantern":
			return _vl(&"lantern_hanging")
		&"gear_backpack":
			return {"node": _backpack(), "yaw": 35.0}
	if s.begins_with("ore_") or s.begins_with("mushroom_"):
		return _vl(id, 0, {"pitch": -30.0})
	return {}


func _vl(asset: StringName, variant := 0, extra := {}) -> Dictionary:
	var d := {"node": VisualLibrary.create(asset, variant)}
	d.merge(extra, true)
	return d


func _fish(species: StringName, variant: int) -> Dictionary:
	var mi := MeshInstance3D.new()
	mi.mesh = CLFish.build(species, variant, 0).commit(CLMaterials.body(), false)
	return {"node": mi, "yaw": 90.0, "roll": 18.0, "pitch": -8.0}


func _cl_tool(tool: StringName, tier: int, wooden := false) -> Dictionary:
	var b := CLTools.build(tool, tier, 0)
	if wooden:
		_to_wood(b)
	_chunky(b, tool)
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit(CLMaterials.body(), false)
	return {"node": mi, "yaw": 90.0, "roll": -42.0, "pitch": -6.0}


## Codex grades: 0 wooden (stone shape, wooden head), 1 stone, 2 reinforced (iron).
func _tool(tool: StringName, grade: int) -> Dictionary:
	var map := {&"axe": &"axe", &"pick": &"pickaxe", &"spade": &"shovel", &"hoe": &"hoe", &"rod": &"fishing_rod", &"hammer": &"hammer", &"watering": &"watering_can"}
	if not map.has(tool):
		return {}
	if grade < 0:
		var d := _cl_tool(map[tool], 1)
		if tool == &"watering":
			d.yaw = 75.0
			d.roll = 0.0
		return d
	var d := _cl_tool(map[tool], 0 if grade < 2 else 2, grade == 0) if tool != &"hoe" else _hoe(grade)
	d.pips = grade
	match tool:
		&"rod":
			d.roll = -45.0
			_add_line(d.node)
		&"spade":
			d.yaw = 12.0
	return d


## The library hoe has a flat blade that is edge-on from most angles; the icon uses a
## broader blade drawn in the picture plane.
func _hoe(grade: int) -> Dictionary:
	var b := CLMeshBuilder.new(null, 11 + grade)
	var wood := CLTools.TIER_HANDLE[1] as Color
	var head: Color = [Color(0.80, 0.62, 0.40), CLTools.TIER_HEAD[0], CLTools.TIER_HEAD[2]][grade]
	b.tube(PackedVector3Array([Vector3(0, -0.25, 0), Vector3(0, 0.15, 0), Vector3(0, 0.56, 0)]), [0.036, 0.034, 0.032], [wood.darkened(0.12), wood, wood.lightened(0.05)], 6, true, true)
	b.tube(PackedVector3Array([Vector3(0, -0.25, 0), Vector3(0, -0.12, 0)]), [0.042, 0.04], [CLTools.GRIP], 6, true, true)
	b.box(Vector3(0.03, 0.55, 0), Vector3(0.1, 0.06, 0.06), head.darkened(0.2))
	b.box(Vector3(0.14, 0.47, 0), Vector3(0.12, 0.2, 0.025), head, Basis(Vector3.BACK, deg_to_rad(-12.0)), head.lightened(0.15))
	b.box(Vector3(0.155, 0.37, 0), Vector3(0.125, 0.018, 0.03), head.lightened(0.35), Basis(Vector3.BACK, deg_to_rad(-12.0)))
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit(CLMaterials.body(), false)
	return {"node": mi, "yaw": 15.0, "roll": -38.0, "pitch": -8.0}


## Fishing line and a red-white float hanging from the rod tip (icon only).
func _add_line(mi: MeshInstance3D) -> void:
	var b := CLMeshBuilder.new(null, 5)
	var tip := Vector3(0, 1.45, 0)
	var f := Vector3(0, 0.55, 0.55)
	b.tube(PackedVector3Array([tip, tip.lerp(f, 0.5) + Vector3(0, -0.05, 0.05), f]), [0.006, 0.006, 0.006], [Color(0.92, 0.92, 0.95)], 3, false, false)
	b.ellipsoid(f + Vector3(0, -0.02, 0), Vector3(0.07, 0.06, 0.07), 8, 4, Color(0.95, 0.95, 0.95), Color(0.95, 0.95, 0.95))
	b.ellipsoid(f + Vector3(0, 0.04, 0), Vector3(0.068, 0.05, 0.068), 8, 4, Color(0.9, 0.18, 0.2), Color(0.95, 0.3, 0.3), Basis.IDENTITY, [], 0.6)
	var line := MeshInstance3D.new()
	line.mesh = b.commit(CLMaterials.body(), false)
	mi.add_child(line)


## Icon exaggeration: shorter, thicker handle so the head reads at 32 px.
func _chunky(b: CLMeshBuilder, tool: StringName) -> void:
	if tool == &"watering_can" or tool == &"seed_pouch":
		return
	var ymax := -INF
	for p in b._pos:
		ymax = maxf(ymax, p.y)
	var head := {&"axe": 0.27, &"pickaxe": 0.16, &"shovel": 0.36, &"hoe": 0.16, &"hammer": 0.1, &"fishing_rod": 2.0}.get(tool, 0.25) as float
	var t := ymax - head
	for i in b._pos.size():
		var p := b._pos[i]
		var thick := 1.6 if tool != &"fishing_rod" else 1.8
		if p.y < t:
			var r := Vector2(p.x, p.z)
			if r.length() < 0.05:
				r *= thick
			p = Vector3(r.x, t - (t - p.y) * (0.62 if tool != &"fishing_rod" else 1.0), r.y)
		elif tool == &"hoe":
			p = Vector3(0, t, 0) + (p - Vector3(0, t, 0)) * 1.7
		b._pos[i] = p


## Grey stone parts of a tier-0 tool become light wood.
func _to_wood(b: CLMeshBuilder) -> void:
	for i in b._col.size():
		var c: Color = b._col[i]
		if c.s < 0.12 and c.v > 0.25 and c.v < 0.92:
			var w := Color(0.80, 0.62, 0.40) * (c.v / 0.58)
			w.a = c.a
			b._col[i] = w


func _weapon(kind: StringName, material: StringName) -> Dictionary:
	if not ResourceLoader.exists(WL_PATH):
		return {}
	var wl: Script = load(WL_PATH)
	var node: Node3D = wl.call(&"icon_node", kind, material)
	if node == null:
		return {}
	var view: Dictionary = wl.call(&"icon_view", kind)
	var d := {"node": node}
	d.merge(view, true)
	return d


func _backpack() -> MeshInstance3D:
	var b := CLMeshBuilder.new(null, 7)
	var cloth := Color(0.45, 0.33, 0.24)
	var flap := Color(0.36, 0.25, 0.17)
	b.box(Vector3(0, 0.17, 0), Vector3(0.26, 0.3, 0.14), cloth, Basis.IDENTITY, cloth.lightened(0.1))
	b.box(Vector3(0, 0.27, 0.035), Vector3(0.27, 0.12, 0.09), flap, Basis(Vector3.RIGHT, 0.12), flap.lightened(0.08))
	b.box(Vector3(0, 0.12, 0.075), Vector3(0.16, 0.12, 0.04), flap, Basis.IDENTITY, flap.lightened(0.1))
	b.box(Vector3(0, 0.21, 0.09), Vector3(0.03, 0.05, 0.012), Color(0.78, 0.66, 0.3))
	b.tube(PackedVector3Array([Vector3(-0.15, 0.36, 0), Vector3(0.15, 0.36, 0)]), [0.045, 0.045], [Color(0.27, 0.46, 0.52)], 8, true, true)
	b.tube(PackedVector3Array([Vector3(-0.06, 0.33, 0.0), Vector3(-0.06, 0.4, 0.0)]), [0.05, 0.05], [Color(0.3, 0.2, 0.14)], 6, false, false)
	b.tube(PackedVector3Array([Vector3(0.06, 0.33, 0.0), Vector3(0.06, 0.4, 0.0)]), [0.05, 0.05], [Color(0.3, 0.2, 0.14)], 6, false, false)
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit(CLMaterials.body(), false)
	return mi


# --- rendering -----------------------------------------------------------------------------

func _bake(id: StringName) -> void:
	var spec := source(id)
	var img: Image
	if spec.has("svg"):
		img = Image.new()
		img.load_svg_from_string(spec.svg, 112.0 / 64.0)
		var canvas := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
		canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((S - img.get_width()) / 2, (S - img.get_height()) / 2))
		img = _finish(canvas)
	elif spec.has("node"):
		img = await _render(spec)
		img = _finish(img)
		if spec.get("badge", false):
			img = _over(_badge(), img)
		if spec.has("pips"):
			_pips(img, int(spec.pips))
	else:
		missing.append(String(id))
		return
	var path := out_root + ("unknown.png" if id == &"unknown" else "%s/%s.png" % [ILIconDB.all()[id].category, id])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)
	done += 1


func _render(spec: Dictionary) -> Image:
	var node: Node3D = spec.node
	var holder := Node3D.new()
	holder.add_child(node)
	vp.add_child(holder)
	node.basis = Basis(Vector3.BACK, deg_to_rad(spec.get("roll", 0.0))) * Basis(Vector3.UP, deg_to_rad(spec.get("yaw", 30.0))) * Basis(Vector3.RIGHT, deg_to_rad(spec.get("tilt", 0.0)))
	await process_frame
	_lod0_only(holder)
	if spec.has("flame"):
		_add_flame(node, spec.flame)
	if spec.get("pose", false) and node is CLActor:
		var a := node as CLActor
		a.set_process(false)
		a.player.play(&"idle")
		a.player.seek(0.6, true)
	_frame(holder, deg_to_rad(spec.get("pitch", -28.0)), spec.get("fill", 0.86), spec.get("crop", 1.0))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	holder.queue_free()
	await process_frame
	img.convert(Image.FORMAT_RGBA8)
	img.resize(S, S, Image.INTERPOLATE_LANCZOS)
	if spec.get("crop", 1.0) < 1.0:
		for y in range(S - 22, S):
			var k := float(S - 1 - y) / 22.0
			for x in S:
				var c := img.get_pixel(x, y)
				c.a *= k
				img.set_pixel(x, y, c)
	return img


## Orthographic camera that fits every mesh of `holder` (optionally only the top `crop` of it).
func _frame(holder: Node3D, pitch: float, fill: float, crop: float) -> void:
	var cb := Basis(Vector3.RIGHT, pitch)
	var inv := cb.inverse()
	var pts: Array[Vector3] = []
	for n in holder.find_children("*", "GeometryInstance3D", true, false):
		if not (n is MeshInstance3D or n is MultiMeshInstance3D) or not (n as Node3D).visible:
			continue
		var gi := n as GeometryInstance3D
		var bb: AABB = gi.get_aabb()
		if bb.size.length() < 0.0001:
			continue
		for i in 8:
			pts.append(gi.global_transform * bb.get_endpoint(i))
	if pts.is_empty():
		return
	var ymin := INF
	var ymax := -INF
	for p in pts:
		ymin = minf(ymin, p.y)
		ymax = maxf(ymax, p.y)
	var cut := ymax - (ymax - ymin) * crop
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for p in pts:
		var q := inv * Vector3(p.x, maxf(p.y, cut), p.z)
		lo = lo.min(q)
		hi = hi.max(q)
	var size := hi - lo
	cam.size = maxf(size.x, size.y) / fill
	var centre := cb * ((lo + hi) * 0.5)
	cam.global_transform = Transform3D(cb, centre + cb.z * (size.z * 0.5 + 2.0))


## Icons show the most detailed LOD: drop the others, lift distance culling, remove effects
## that need a background to blend with (particles, billboard fire).
func _lod0_only(holder: Node3D) -> void:
	for n in holder.find_children("*", "", true, false):
		if n is GPUParticles3D or n is CPUParticles3D or (n.name == &"Fire" and not n is MeshInstance3D):
			(n as Node3D).visible = false
		elif n is GeometryInstance3D:
			var gi := n as GeometryInstance3D
			if gi.visibility_range_begin > 0.0:
				gi.visible = false
			gi.visibility_range_begin = 0.0
			gi.visibility_range_end = 0.0


## Opaque low-poly flame (the in-game fire is a blended effect that needs a background).
func _add_flame(node: Node3D, at: Vector3) -> void:
	var b := CLMeshBuilder.new(null, 3)
	b.glow = 0.85
	var tongues := [[Vector3(0, 0, 0), 0.75, 0.24, Color(0.95, 0.35, 0.1)], [Vector3(0.14, 0, 0.06), 0.5, 0.16, Color(1.0, 0.55, 0.15)],
		[Vector3(-0.14, 0, -0.05), 0.55, 0.16, Color(1.0, 0.5, 0.12)], [Vector3(0.0, 0.02, 0.06), 0.45, 0.13, Color(1.0, 0.85, 0.35)]]
	for t in tongues:
		var base: Vector3 = at + t[0]
		b.cone(base, base + Vector3(0.02, t[1], 0.0), t[2], 6, t[3], (t[3] as Color).lightened(0.35), true)
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit(CLMaterials.body(), false)
	node.add_child(mi)


# --- 2D post-processing --------------------------------------------------------------------

const OUTLINE_R := 2.3

## Dark outline + soft shadow under a straight-alpha RGBA image of size S.
func _finish(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var src := img.get_data()
	var a := PackedFloat32Array()
	a.resize(w * h)
	for i in w * h:
		a[i] = src[i * 4 + 3] / 255.0
	var offs: Array = []
	var ri := int(ceil(OUTLINE_R))
	for oy in range(-ri, ri + 1):
		for ox in range(-ri, ri + 1):
			var wgt := clampf(OUTLINE_R + 0.5 - sqrt(ox * ox + oy * oy), 0.0, 1.0)
			if wgt > 0.0:
				offs.append([ox, oy, wgt])
	var o := PackedFloat32Array()
	o.resize(w * h)
	for y in h:
		for x in w:
			var m := 0.0
			for e in offs:
				var xx: int = x + e[0]
				var yy: int = y + e[1]
				if xx < 0 or yy < 0 or xx >= w or yy >= h:
					continue
				var v: float = a[yy * w + xx] * e[2]
				if v > m:
					m = v
					if m >= 1.0:
						break
			o[y * w + x] = m
	var out := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var ink := ILStyle.INK
	for y in h:
		for x in w:
			# shadow: outline alpha shifted down 2 px, 3x3 box blur
			var sh := 0.0
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var xx: int = x + dx
					var yy: int = y - 2 + dy
					if xx >= 0 and yy >= 0 and xx < w and yy < h:
						sh += o[yy * w + xx]
			sh = sh / 9.0 * 0.38
			var c := Color(0, 0, 0, sh)
			c = _blend(c, Color(ink, o[y * w + x]))
			var i := (y * w + x) * 4
			c = _blend(c, Color(src[i] / 255.0, src[i + 1] / 255.0, src[i + 2] / 255.0, a[y * w + x]))
			out.set_pixel(x, y, c)
	return out


static func _blend(dst: Color, src: Color) -> Color:
	var oa := src.a + dst.a * (1.0 - src.a)
	if oa <= 0.0001:
		return Color(0, 0, 0, 0)
	var rgb := (Color(src.r, src.g, src.b) * src.a + Color(dst.r, dst.g, dst.b) * dst.a * (1.0 - src.a)) / oa
	return Color(rgb.r, rgb.g, rgb.b, oa)


func _over(bottom: Image, top: Image) -> Image:
	var out := bottom.duplicate() as Image
	for y in S:
		for x in S:
			out.set_pixel(x, y, _blend(bottom.get_pixel(x, y), top.get_pixel(x, y)))
	return out


## Skill disc: dark violet body, violet ring, ink rim.
func _badge() -> Image:
	var img := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	var c := Vector2(S - 1, S - 1) * 0.5
	for y in S:
		for x in S:
			var d := Vector2(x, y).distance_to(c)
			var t := float(y) / S
			var body := ILStyle.PANEL_HI.lerp(ILStyle.BG_DEEP, t)
			var col := Color(0, 0, 0, 0)
			col = _blend(col, Color(ILStyle.INK, clampf(61.5 - d, 0.0, 1.0)))
			col = _blend(col, Color(ILStyle.ACCENT.lerp(ILStyle.ACCENT_HI, 1.0 - t), clampf(59.0 - d, 0.0, 1.0)))
			col = _blend(col, Color(body, clampf(55.5 - d, 0.0, 1.0)))
			img.set_pixel(x, y, col)
	return img


## Grade marks of tools: 1..3 small diamonds in the quality colours, bottom-left.
func _pips(img: Image, grade: int) -> void:
	for i in grade + 1:
		var c := Vector2(13.0 + i * 13.0, 113.0)
		var col := ILStyle.quality_color(grade)
		for y in range(int(c.y) - 9, int(c.y) + 10):
			for x in range(int(c.x) - 9, int(c.x) + 10):
				var d := absf(x - c.x) + absf(y - c.y)
				var px := img.get_pixel(x, y)
				px = _blend(px, Color(ILStyle.INK, clampf(8.6 - d, 0.0, 1.0)))
				px = _blend(px, Color(col, clampf(6.0 - d, 0.0, 1.0)))
				img.set_pixel(x, y, px)
