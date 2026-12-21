extends SceneTree
## Bakes the item icons that TASK-ART-010 adds (bags, armour, carried weapons, butchering
## materials) into ui/icons/<id with "." -> "_">.png, 128 px, transparent, dark outline and soft
## shadow — the same look as the interface library's icons (its baker's method, own copy so the
## interface library stays untouched). Rendered from the real models (VDGear, weapon library).
##
##   xvfb-run godot --path <sandbox> --rendering-driver opengl3 \
##     --script res://modules/visual_direction/tools/vd_icon_bake.gd -- [--only=id,id] [--out=/abs/dir]

const R := 256
const S := 128
const OUTLINE_R := 2.3
const INK := Color(0.07, 0.06, 0.09)

## Butchering / search materials without an icon in the interface library.
const MATERIALS := {
	&"hide_deer": "Оленья шкура", &"antler": "Рог оленя", &"bone": "Кость", &"sinew": "Сухожилие",
	&"pelt_fox": "Лисья шкурка", &"feather": "Перо",
}

var vp: SubViewport
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


static func ids() -> Array:
	var out := []
	for id in VDGear.ITEMS:
		out.append(String(id))
	for id in VDGear.WEAPONS:
		out.append(String(id))
	for id in MATERIALS:
		out.append(String(id))
	return out


static func file_of(id: String) -> String:
	return id.replace(".", "_") + ".png"


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://modules/visual_direction/ui/icons/")
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",", false)
	if not out_dir.ends_with("/"):
		out_dir += "/"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_setup()
	var n := 0
	for id in ids():
		if not only.is_empty() and not only.has(id):
			continue
		var spec := _source(id)
		var img := await _render(spec)
		_finish(img).save_png(out_dir + file_of(id))
		n += 1
	print("VD bake: %d icons" % n)
	quit(0)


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
	env.ambient_light_energy = 0.6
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
	fill.light_energy = 0.4
	fill.light_color = Color(0.80, 0.78, 1.0)
	vp.add_child(fill)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.01
	cam.far = 200.0
	cam.current = true
	vp.add_child(cam)


## {node, yaw, pitch, roll, fill}
func _source(id: String) -> Dictionary:
	if VDGear.ITEMS.has(id):
		var mi := MeshInstance3D.new()
		mi.mesh = VDGear.icon_mesh(id)
		var back := id.begins_with("bag.field") or id.begins_with("bag.frame") or id == "armor.cloak"
		var yaw := 200.0 if back else 25.0
		if id in ["bag.creel", "bag.satchel", "bag.belt_satchel"]:
			yaw = -70.0
		elif id in ["armor.pauldrons_leather", "armor.pauldrons_iron", "armor.bracers"]:
			yaw = 60.0
		elif id in ["bag.herbalist", "bag.pouch", "bag.quiver", "bag.tool_roll"]:
			yaw = 70.0 if id != "bag.tool_roll" else 180.0
		return {"node": mi, "yaw": yaw, "pitch": -18.0, "fill": 0.86}
	if VDGear.WEAPONS.has(StringName(id)):
		var wd: Array = VDGear.WEAPONS[StringName(id)]
		var w := WeaponLibrary.create(wd[0], wd[1], wd[2])
		var shield: bool = wd[0] == &"shield"
		return {"node": w, "yaw": -70.0 if shield else 90.0, "roll": 0.0 if shield else -45.0, "pitch": -10.0, "fill": 0.9}
	return {"node": _material(StringName(id)), "yaw": 20.0, "pitch": -40.0, "fill": 0.84}


func _material(id: StringName) -> MeshInstance3D:
	var b := CLMeshBuilder.new(null, 11)
	b.shade = 0.07
	match id:
		&"hide_deer", &"pelt_fox":
			var col := Color("9a6a42") if id == &"hide_deer" else Color("c9733a")
			var pts := PackedVector3Array()
			var n := 14
			for i in n:
				var a := TAU * float(i) / n
				var r := 0.32 + 0.07 * sin(a * 3.0) + (0.1 if i % 7 == 0 else 0.0)
				pts.append(Vector3(cos(a) * r * 1.2, 0.02 * sin(a * 5.0), sin(a) * r))
			var c := Vector3.ZERO
			for i in n:
				b.tri(c, pts[i], pts[(i + 1) % n], col.lightened(0.06))
				b.tri(c, pts[(i + 1) % n], pts[i], col.darkened(0.3))
			# legs of the hide
			for i in 4:
				var a := TAU * (float(i) + 0.5) / 4.0
				var base := Vector3(cos(a) * 0.3, 0.01, sin(a) * 0.24)
				var tip := Vector3(cos(a) * 0.52, 0.0, sin(a) * 0.38)
				b.flat(PackedVector3Array([base + Vector3(0, 0, 0.06), tip, base - Vector3(0, 0, 0.06)]), col.darkened(0.08))
			if id == &"pelt_fox":
				b.tube(PackedVector3Array([Vector3(-0.38, 0.02, 0), Vector3(-0.6, 0.03, 0.06), Vector3(-0.74, 0.03, 0.1)]), [0.07, 0.08, 0.05], [col, col, Color("f2ece2")], 6)
		&"antler":
			var col := Color("d9c7a2")
			var main := PackedVector3Array([Vector3(0, 0, 0), Vector3(0.05, 0.25, 0), Vector3(0.0, 0.5, 0), Vector3(0.08, 0.72, 0)])
			b.tube(main, [0.045, 0.038, 0.03, 0.018], [col.darkened(0.25), col, col, col.lightened(0.1)], 7)
			for t in [[0.2, 0.22], [0.42, -0.2], [0.6, 0.18]]:
				var base: Vector3 = main[1].lerp(main[2], t[0]) if t[0] < 0.5 else main[2].lerp(main[3], t[0] - 0.4)
				b.tube(PackedVector3Array([base, base + Vector3(float(t[1]), 0.16, 0.02)]), [0.026, 0.012], [col, col.lightened(0.1)], 6)
		&"bone":
			var col := Color("e6dcc4")
			b.tube(PackedVector3Array([Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0)]), [0.045, 0.045], [col, col], 8, false, false)
			for x in [-0.3, 0.3]:
				for z in [-0.045, 0.045]:
					b.ellipsoid(Vector3(x, 0, z), Vector3(0.07, 0.06, 0.06), 8, 5, col.darkened(0.1), col.lightened(0.05))
		&"sinew":
			var col := Color("c9a478")
			for k in 3:
				var pts := PackedVector3Array()
				for i in 9:
					var t := float(i) / 8.0
					pts.append(Vector3(lerpf(-0.35, 0.35, t), 0.03 * k, sin(t * 6.0 + k) * 0.06 + (k - 1) * 0.05))
				var radii := []
				var cols := []
				for i in 9:
					radii.append(0.014)
					cols.append(col.lightened(0.05 * k))
				b.tube(pts, radii, cols, 5)
		&"feather":
			var col := Color("8a7a66")
			b.tube(PackedVector3Array([Vector3(0, 0, -0.4), Vector3(0, 0.02, 0.4)]), [0.008, 0.004], [Color("e8e0cf"), Color("e8e0cf")], 4)
			var left := PackedVector3Array([Vector3(0, 0.01, -0.3), Vector3(-0.1, 0.01, -0.1), Vector3(-0.09, 0.015, 0.2), Vector3(0, 0.02, 0.38)])
			var right := PackedVector3Array([Vector3(0, 0.01, -0.3), Vector3(0, 0.02, 0.38), Vector3(0.09, 0.015, 0.2), Vector3(0.1, 0.01, -0.1)])
			b.flat(left, col)
			b.flat(right, col.lightened(0.12))
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit(CLMaterials.body(), false)
	return mi


func _render(spec: Dictionary) -> Image:
	var node: Node3D = spec.node
	var holder := Node3D.new()
	holder.add_child(node)
	vp.add_child(holder)
	node.basis = Basis(Vector3.BACK, deg_to_rad(spec.get("roll", 0.0))) * Basis(Vector3.UP, deg_to_rad(spec.get("yaw", 30.0)))
	await process_frame
	for n in holder.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi.visibility_range_begin > 0.0:
			gi.visible = false
		gi.visibility_range_begin = 0.0
		gi.visibility_range_end = 0.0
	_frame(holder, deg_to_rad(spec.get("pitch", -28.0)), spec.get("fill", 0.86))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	holder.queue_free()
	await process_frame
	img.convert(Image.FORMAT_RGBA8)
	img.resize(S, S, Image.INTERPOLATE_LANCZOS)
	return img


func _frame(holder: Node3D, pitch: float, fill: float) -> void:
	var cb := Basis(Vector3.RIGHT, pitch)
	var inv := cb.inverse()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for n in holder.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.visible:
			continue
		var bb: AABB = gi.get_aabb()
		for i in 8:
			var q := inv * (gi.global_transform * bb.get_endpoint(i))
			lo = lo.min(q)
			hi = hi.max(q)
	var size := hi - lo
	cam.size = maxf(size.x, size.y) / fill
	var centre := cb * ((lo + hi) * 0.5)
	cam.global_transform = Transform3D(cb, centre + cb.z * (size.z * 0.5 + 2.0))


## Dark outline + soft drop shadow under a straight-alpha RGBA image.
func _finish(img: Image) -> Image:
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
				m = maxf(m, a[yy * w + xx] * e[2])
			o[y * w + x] = m
	var out := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var sh := 0.0
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var xx: int = x + dx
					var yy: int = y - 2 + dy
					if xx >= 0 and yy >= 0 and xx < w and yy < h:
						sh += o[yy * w + xx]
			var c := Color(0, 0, 0, sh / 9.0 * 0.38)
			c = _blend(c, Color(INK, o[y * w + x]))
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
