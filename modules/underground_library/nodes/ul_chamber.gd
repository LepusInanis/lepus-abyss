class_name ULChamber
extends RefCounted
## Visual room kit (NOT world generation): a floor patch and a ring of rock walls for one
## underground chamber, shaped for the isometric camera. Walls on the camera side are cut low
## ("cutaway") so the inside stays readable; `openings` leave gaps for passages.
## Codex's world generator decides where chambers go; this only builds how one looks.
##
##   var room := ULChamber.create(&"crystal", Vector2(16, 14), 7, [0.0])  # opening toward +X
##   add_child(room)

## Camera-facing direction for the cutaway (the default iso camera looks from +X+Z).
const CUT_DIR := Vector3(0.707, 0, 0.707)


## Returns a Node3D with "Floor" and "Walls" MeshInstance3Ds (single LOD, no shadows on floor).
## size: inner floor size (x, z). openings: angles in radians (0 = +X, PI/2 = +Z) of gaps.
## opts: wall_height (3.4), cutaway (0.25 = camera-side walls at 25 % height, 1 = no cut),
##       floor_res (cells per metre, 0.6), ceiling (false: no ceiling, the iso camera looks in).
static func create(biome: StringName, size: Vector2, seed_value := 0, openings: Array = [], opts: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "ULChamber_%s" % biome
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "Floor"
	floor_mi.mesh = floor_mesh(biome, size, seed_value, opts)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(floor_mi)
	var walls := MeshInstance3D.new()
	walls.name = "Walls"
	walls.mesh = wall_mesh(biome, size, seed_value, openings, opts)
	root.add_child(walls)
	return root


## Gently uneven floor (max ~0.12 m) with patches of floor_alt; the edge dips under the walls.
static func floor_mesh(biome: StringName, size: Vector2, seed_value := 0, opts: Dictionary = {}) -> ArrayMesh:
	var pal := ULPalette.preset(biome)
	var b := ULMeshBuilder.new(hash([biome, seed_value, "floor"]))
	b.shade = 0.03
	var res_m: float = float(opts.get("floor_res", 0.6))
	var res := Vector2i(maxi(4, int(size.x * res_m)), maxi(4, int(size.y * res_m)))  # ~1.7 m cells
	var full := size + Vector2(2.0, 2.0)
	var h := func(x: float, z: float) -> float: return 0.05 * b.n3(Vector3(x, 0, z), 0.035) + 0.05
	var c := func(x: float, z: float, _y: float) -> Color:
		var t := clampf(b.n3(Vector3(x + 40.0, 0, z), 0.012) * 1.2 + 0.5, 0.0, 1.0)
		var d := clampf(b.n3(Vector3(x, 0, z - 25.0), 0.05) * 0.5 + 0.5, 0.0, 1.0)
		return pal.floor_col.lerp(pal.floor_alt, smoothstep(0.3, 0.8, t)).darkened(0.06 * d)
	b.grid(Vector3.ZERO, full, res, h, c)
	return b.commit()


static func wall_mesh(biome: StringName, size: Vector2, seed_value := 0, openings: Array = [], opts: Dictionary = {}) -> ArrayMesh:
	var pal := ULPalette.preset(biome)
	var b := ULMeshBuilder.new(hash([biome, seed_value, "walls"]))
	var wh: float = float(opts.get("wall_height", 3.4))
	var cut: float = float(opts.get("cutaway", 0.25))
	var hx := size.x * 0.5 + 0.6
	var hz := size.y * 0.5 + 0.6
	var per := 2.0 * (size.x + size.y)
	var n := int(per / 3.2)
	for i in n:
		var t := (float(i) + 0.5) / n * per
		var p: Vector3
		var nrm: Vector3
		if t < size.x:
			p = Vector3(-size.x * 0.5 + t, 0, -hz); nrm = Vector3(0, 0, 1)
		elif t < size.x + size.y:
			p = Vector3(hx, 0, -size.y * 0.5 + t - size.x); nrm = Vector3(-1, 0, 0)
		elif t < 2.0 * size.x + size.y:
			p = Vector3(size.x * 0.5 - (t - size.x - size.y), 0, hz); nrm = Vector3(0, 0, -1)
		else:
			p = Vector3(-hx, 0, size.y * 0.5 - (t - 2.0 * size.x - size.y)); nrm = Vector3(1, 0, 0)
		var ang := atan2(p.z, p.x)
		var blocked := false
		for o in openings:
			if absf(angle_difference(ang, float(o))) < 0.32:
				blocked = true
		if blocked:
			continue
		var facing := -nrm.dot(CUT_DIR)  # > 0: wall between the room and the camera
		var hk := lerpf(1.0, cut, clampf(facing * 1.6, 0.0, 1.0))
		b.xform = Transform3D(Basis.looking_at(-nrm, Vector3.UP), p)
		ULGenRocks.cave_wall(b, pal, 0 if hk > 0.6 else 1, i % 4, {"width": 3.6, "height": wh * hk})
	b.xform = Transform3D.IDENTITY
	return b.commit()
