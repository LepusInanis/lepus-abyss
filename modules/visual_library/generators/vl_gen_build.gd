class_name VLGenBuild
extends RefCounted
## Modular building pieces on a 2 m grid.
##
## Conventions (see README "Building grid"):
##   GRID = 2.0 m cell, WALL_H = 2.5 m, walls span x in [-1, 1], centred on z = 0,
##   y in [0, WALL_H]; their "outside" faces +Z. Floors occupy y in [0, FLOOR_T] over
##   x,z in [-1, 1]. Roof slopes rise from the eave (z = +1, y = 0) to the ridge
##   (z = -1, y = ROOF_RISE). Doors / gates are hinged at their local origin.

const GRID := 2.0
const WALL_H := 2.5
const WALL_T_WOOD := 0.18
const WALL_T_STONE := 0.3
const FLOOR_T := 0.2
const ROOF_RISE := 1.15
const ROOF_OVERHANG := 0.25
const DOOR_W := 1.0
const DOOR_H := 2.0
const WINDOW_W := 0.9
const WINDOW_H := 0.85
const WINDOW_SILL := 0.95

# Wall height of the piece being generated (opts.height, default WALL_H). Every public generator
# that depends on it sets it from its own opts first, so results stay deterministic.
static var _wh := WALL_H
static var _dh := DOOR_H


static func _apply_height(opts: Dictionary) -> void:
	_wh = clampf(float(opts.get("height", WALL_H)), 1.9, 4.0)
	_dh = minf(DOOR_H, _wh - 0.2)



static func _li(lod: int, values: Array) -> int:
	return int(values[mini(lod, values.size() - 1)])


## Opening rectangle (x0, y0, x1, y1) in wall space for a wall kind.
static func opening_rect(kind: String) -> Rect2:
	match kind:
		"door":
			return Rect2(-DOOR_W * 0.5, 0.0, DOOR_W, _dh)
		"window":
			return Rect2(-WINDOW_W * 0.5, WINDOW_SILL, WINDOW_W, WINDOW_H)
	return Rect2()


## Splits the horizontal span [x0, x1] at row height [y0, y1] around an opening.
static func _spans(x0: float, x1: float, y0: float, y1: float, hole: Rect2) -> Array:
	if hole.size == Vector2.ZERO or y1 <= hole.position.y or y0 >= hole.end.y:
		return [Vector2(x0, x1)]
	var out := []
	if hole.position.x > x0:
		out.append(Vector2(x0, hole.position.x))
	if hole.end.x < x1:
		out.append(Vector2(hole.end.x, x1))
	return out


# --------------------------------------------------------------------------- walls

static func wall(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary, material: String, kind: String) -> void:
	_apply_height(opts)
	b.surface(&"prop")
	var hole := opening_rect(kind)
	if material == "stone":
		_stone_wall(b, rng, pal, lod, hole)
	else:
		_wood_wall(b, rng, pal, lod, hole)
	if kind == "window":
		_window_frame(b, rng, pal, lod, Vector3(0, WINDOW_SILL, 0), WALL_T_STONE if material == "stone" else WALL_T_WOOD, true)
	elif kind == "door":
		_door_frame(b, pal, lod, WALL_T_STONE if material == "stone" else WALL_T_WOOD)
		if bool(opts.get("with_door", true)):
			var hinge := Transform3D(Basis.IDENTITY, Vector3(-DOOR_W * 0.5 + 0.02, 0.0, 0.0))
			var leaf := b.part(&"door", hinge)
			door(leaf, rng, pal, lod, {"height": _wh})


static func _wood_wall(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, hole: Rect2) -> void:
	var t := WALL_T_WOOD
	var half := GRID * 0.5
	var post_r := 0.11
	var c_post := pal.c(&"wood_dark")
	if lod >= 1:
		for sp in _spans(-half, half, 0.0, _wh, hole):
			b.box(Vector3((sp.x + sp.y) * 0.5, _wh * 0.5, 0), Vector3(sp.y - sp.x, _wh, t), pal.c(&"wood"))
		if hole.size != Vector2.ZERO:
			if hole.position.y > 0.0:
				b.box(Vector3(hole.get_center().x, hole.position.y * 0.5, 0), Vector3(hole.size.x, hole.position.y, t), pal.c(&"wood"))
			b.box(Vector3(hole.get_center().x, (hole.end.y + _wh) * 0.5, 0), Vector3(hole.size.x, _wh - hole.end.y, t), pal.c(&"wood"))
		b.box(Vector3(-half, _wh * 0.5, 0), Vector3(post_r * 2, _wh, post_r * 2), c_post)
		return
	# dark backing panel fills the gaps between planks
	var back := pal.c(&"wood_dark").darkened(0.35)
	for sp in _spans(-half, half, 0.0, _wh, hole):
		b.box(Vector3((sp.x + sp.y) * 0.5, _wh * 0.5, 0), Vector3(sp.y - sp.x, _wh, t * 0.55), back)
	if hole.size != Vector2.ZERO:
		if hole.position.y > 0.0:
			b.box(Vector3(0, hole.position.y * 0.5, 0), Vector3(hole.size.x, hole.position.y, t * 0.55), back)
		b.box(Vector3(0, (hole.end.y + _wh) * 0.5, 0), Vector3(hole.size.x, _wh - hole.end.y, t * 0.55), back)
	# horizontal planks
	var plank_h := 0.25
	var rows := int(round(_wh / plank_h))
	for r in rows:
		var y0 := r * plank_h
		var y1 := y0 + plank_h
		for sp in _spans(-half + 0.06, half - 0.06, y0 + 0.01, y1 - 0.01, hole):
			var w: float = sp.y - sp.x
			if w < 0.05:
				continue
			# split long rows into two planks with a seam at a random spot
			var cuts := [sp.x, sp.y]
			if w > 1.2 and rng.randf() < 0.55:
				cuts = [sp.x, lerpf(sp.x, sp.y, rng.randf_range(0.35, 0.65)), sp.y]
			for k in cuts.size() - 1:
				var a: float = cuts[k]
				var bb: float = cuts[k + 1]
				var col := pal.cj(&"wood", rng, 0.015, 0.05, 0.07)
				b.rough_box(Vector3((a + bb) * 0.5, (y0 + y1) * 0.5, 0), Vector3(bb - a - 0.015, plank_h - 0.025, t), col, rng, 0.04)
	# corner post (the neighbouring piece supplies the other one)
	b.tube(PackedVector3Array([Vector3(-half, 0, 0), Vector3(-half, _wh, 0)]), PackedFloat32Array([post_r, post_r * 0.95]), PackedColorArray([c_post.darkened(0.1), c_post]), 6, false, true)
	# top and bottom beams
	b.rough_box(Vector3(0, _wh - 0.06, 0), Vector3(GRID, 0.14, t + 0.06), pal.c(&"wood_dark"), rng, 0.02)
	b.rough_box(Vector3(0, 0.06, 0), Vector3(GRID, 0.12, t + 0.08), pal.c(&"wood_dark"), rng, 0.02)


static func _stone_wall(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, hole: Rect2) -> void:
	var t := WALL_T_STONE
	var half := GRID * 0.5
	var mortar := pal.c(&"mortar")
	if lod >= 1:
		for sp in _spans(-half, half, 0.0, _wh, hole):
			b.box(Vector3((sp.x + sp.y) * 0.5, _wh * 0.5, 0), Vector3(sp.y - sp.x, _wh, t), pal.c(&"stone_block"))
		if hole.size != Vector2.ZERO:
			if hole.position.y > 0.0:
				b.box(Vector3(0, hole.position.y * 0.5, 0), Vector3(hole.size.x, hole.position.y, t), pal.c(&"stone_block"))
			b.box(Vector3(0, (hole.end.y + _wh) * 0.5, 0), Vector3(hole.size.x, _wh - hole.end.y, t), pal.c(&"stone_block"))
		return
	for sp in _spans(-half, half, 0.0, _wh, hole):
		b.box(Vector3((sp.x + sp.y) * 0.5, _wh * 0.5, 0), Vector3(sp.y - sp.x, _wh, t * 0.8), mortar)
	if hole.size != Vector2.ZERO:
		if hole.position.y > 0.0:
			b.box(Vector3(0, hole.position.y * 0.5, 0), Vector3(hole.size.x, hole.position.y, t * 0.8), mortar)
		b.box(Vector3(0, (hole.end.y + _wh) * 0.5, 0), Vector3(hole.size.x, _wh - hole.end.y, t * 0.8), mortar)
	var y := 0.0
	var row := 0
	while y < _wh - 0.01:
		var rh := minf(rng.randf_range(0.26, 0.34) * (1.25 if row == 0 else 1.0), _wh - y)
		var x := -half + (0.0 if row % 2 == 0 else -rng.randf_range(0.15, 0.25))
		while x < half - 0.01:
			var bw := rng.randf_range(0.38, 0.62)
			var x0 := maxf(x, -half)
			var x1 := minf(x + bw, half)
			for sp in _spans(x0, x1, y + 0.02, y + rh - 0.02, hole):
				var w: float = sp.y - sp.x
				if w > 0.06:
					var col := pal.cj(&"stone_block", rng, 0.01, 0.03, 0.08)
					b.rough_box(Vector3((sp.x + sp.y) * 0.5, y + rh * 0.5, 0), Vector3(w - 0.035, rh - 0.035, t + rng.randf_range(0.0, 0.04)), col, rng, 0.09)
			x += bw
		y += rh
		row += 1
	if hole.size != Vector2.ZERO:
		# lintel stone above the opening
		b.rough_box(Vector3(0, hole.end.y + 0.09, 0), Vector3(hole.size.x + 0.4, 0.2, t + 0.05), pal.c(&"stone_block").darkened(0.08), rng, 0.03)


static func _window_frame(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, origin: Vector3, depth: float, sill: bool) -> void:
	var w := WINDOW_W
	var h := WINDOW_H
	var fw := 0.07
	var c := pal.c(&"wood_dark")
	var d := depth + 0.04
	b.surface(&"prop")
	b.box(origin + Vector3(0, fw * 0.5, 0), Vector3(w, fw, d), c)
	b.box(origin + Vector3(0, h - fw * 0.5, 0), Vector3(w, fw, d), c)
	b.box(origin + Vector3(-w * 0.5 + fw * 0.5, h * 0.5, 0), Vector3(fw, h, d), c)
	b.box(origin + Vector3(w * 0.5 - fw * 0.5, h * 0.5, 0), Vector3(fw, h, d), c)
	if lod == 0:
		b.box(origin + Vector3(0, h * 0.5, 0), Vector3(0.04, h - fw * 2, 0.05), c)
		b.box(origin + Vector3(0, h * 0.5, 0), Vector3(w - fw * 2, 0.04, 0.05), c)
		if sill:
			b.rough_box(origin + Vector3(0, -0.03, depth * 0.5 + 0.04), Vector3(w + 0.16, 0.06, 0.16), pal.c(&"wood"), rng, 0.02)
	b.surface(&"glass")
	b.cover = 0.0
	b.box(origin + Vector3(0, h * 0.5, 0), Vector3(w - fw * 2, h - fw * 2, 0.02), Color(0.32, 0.42, 0.52), Basis.IDENTITY, 0.0)
	b.cover = 1.0
	b.surface(&"prop")


static func _door_frame(b: VLMeshBuilder, pal: VLPalette, lod: int, depth: float) -> void:
	var c := pal.c(&"wood_dark")
	var fw := 0.1
	var d := depth + 0.06
	b.box(Vector3(-DOOR_W * 0.5 - fw * 0.5, _dh * 0.5, 0), Vector3(fw, _dh, d), c)
	b.box(Vector3(DOOR_W * 0.5 + fw * 0.5, _dh * 0.5, 0), Vector3(fw, _dh, d), c)
	b.box(Vector3(0, _dh + fw * 0.5, 0), Vector3(DOOR_W + fw * 2.2, fw, d), c)
	b.box(Vector3(0, 0.015, 0), Vector3(DOOR_W, 0.03, d), c.darkened(0.15))


# --------------------------------------------------------------------------- door / window assets

## Door leaf, hinge at the origin, leaf extends towards +X. Closed = lies in the wall plane.
static func door(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	_apply_height(opts)
	b.surface(&"prop")
	var w := DOOR_W - 0.04
	var h := _dh - 0.04
	var t := 0.07
	var y0 := 0.02
	var planks := _li(lod, [5, 1])
	if planks == 1:
		b.box(Vector3(w * 0.5, y0 + h * 0.5, 0), Vector3(w, h, t), pal.c(&"wood"))
	else:
		var pw := w / planks
		for i in planks:
			b.rough_box(Vector3(pw * (i + 0.5), y0 + h * 0.5, 0), Vector3(pw - 0.012, h, t), pal.cj(&"wood", rng, 0.01, 0.04, 0.06), rng, 0.015)
		# cross braces on both sides
		for side in [-1.0, 1.0]:
			for yy in [0.35, h - 0.35]:
				b.rough_box(Vector3(w * 0.5, yy, side * t * 0.75), Vector3(w - 0.08, 0.12, 0.035), pal.c(&"wood_dark"), rng, 0.01)
	# iron straps + ring handle (Lepus ink black)
	b.surface(&"metal")
	b.cover = 0.0
	for yy in [0.35, h - 0.35]:
		b.box(Vector3(w * 0.32, yy, t * 0.5 + 0.03), Vector3(w * 0.6, 0.05, 0.012), pal.c(&"ink"))
	if lod == 0:
		b.tube(PackedVector3Array([Vector3(w - 0.12, 1.05, t * 0.5 + 0.03), Vector3(w - 0.12, 0.98, t * 0.5 + 0.06), Vector3(w - 0.12, 0.91, t * 0.5 + 0.03)]), PackedFloat32Array([0.012, 0.012, 0.012]), PackedColorArray([pal.c(&"iron"), pal.c(&"iron"), pal.c(&"iron")]), 4, true, true)
		b.surface(&"glow")
		b.blob(Vector3(w - 0.12, 1.08, t * 0.5 + 0.025), Vector3(0.03, 0.03, 0.012), 0, pal.c(&"accent"), pal.c(&"accent_glow"), null, 0.0, true)
	b.cover = 1.0


static func window(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	_window_frame(b, rng, pal, lod, Vector3.ZERO, WALL_T_WOOD, true)
	if bool(opts.get("shutters", true)) and lod == 0:
		b.surface(&"prop")
		var shutter := pal.c(&"accent").darkened(0.3) if rng.randf() < 0.35 else pal.c(&"wood")
		for side in [-1.0, 1.0]:
			var x: float = side * (WINDOW_W * 0.5 + WINDOW_W * 0.25 + 0.03)
			for i in 3:
				var px := x + (i - 1) * WINDOW_W * 0.155
				b.rough_box(Vector3(px, WINDOW_H * 0.5, WALL_T_WOOD * 0.5 + 0.04), Vector3(WINDOW_W * 0.15, WINDOW_H, 0.035), VLPalette.jitter(shutter, rng, 0.01, 0.04, 0.06), rng, 0.02)


# --------------------------------------------------------------------------- floors

static func floor_tile(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary, material: String) -> void:
	b.surface(&"prop")
	var half := GRID * 0.5
	var t := FLOOR_T
	if lod >= 1:
		b.box(Vector3(0, t * 0.5, 0), Vector3(GRID, t, GRID), pal.c(&"wood") if material == "wood" else pal.c(&"stone_block"))
		return
	if material == "wood":
		b.box(Vector3(0, t * 0.35, 0), Vector3(GRID - 0.02, t * 0.7, GRID - 0.02), pal.c(&"wood_dark").darkened(0.3))
		var n := 8
		var pw := GRID / n
		for i in n:
			var z := -half + pw * (i + 0.5)
			var cuts := [-half, half]
			if rng.randf() < 0.5:
				cuts = [-half, rng.randf_range(-0.4, 0.4), half]
			for k in cuts.size() - 1:
				var a: float = cuts[k]
				var bb: float = cuts[k + 1]
				b.rough_box(Vector3((a + bb) * 0.5, t - 0.04, z), Vector3(bb - a - 0.012, 0.08, pw - 0.014), pal.cj(&"wood", rng, 0.015, 0.05, 0.07).lightened(0.05), rng, 0.02)
	else:
		b.box(Vector3(0, t * 0.4, 0), Vector3(GRID, t * 0.8, GRID), pal.c(&"mortar"))
		# irregular flagstones on a jittered 4x4 grid
		var cells := 4
		var cs := GRID / cells
		for j in cells:
			for i in cells:
				var cx := -half + cs * (i + 0.5) + rng.randf_range(-0.03, 0.03)
				var cz := -half + cs * (j + 0.5) + rng.randf_range(-0.03, 0.03)
				b.rough_box(Vector3(cx, t - 0.04, cz), Vector3(cs - 0.05, 0.09, cs - 0.05), pal.cj(&"stone_block", rng, 0.01, 0.03, 0.08), rng, 0.1)


# --------------------------------------------------------------------------- roofs

## kind "slope": one 2x2 m cell rising from z=+1 (eave) to z=-1 (ridge).
## kind "ridge": a 2x2 m cell with both slopes meeting over z = 0 (1-cell-wide houses).
static func roof(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary, material: String, kind: String) -> void:
	b.surface(&"prop")
	if kind == "slope":
		_roof_plane(b, rng, pal, lod, material, Vector3(0, 0, 1.0 + ROOF_OVERHANG), Vector3(0, ROOF_RISE, -1.0), GRID, true)
	else:
		var rise := ROOF_RISE * 0.5
		_roof_plane(b, rng, pal, lod, material, Vector3(0, 0, 1.0 + ROOF_OVERHANG), Vector3(0, rise, 0.0), GRID, true)
		_roof_plane(b, rng, pal, lod, material, Vector3(0, 0, -1.0 - ROOF_OVERHANG), Vector3(0, rise, 0.0), GRID, true)
		# ridge cap
		var cap := pal.c(&"thatch").darkened(0.2) if material == "thatch" else pal.c(&"wood_dark")
		b.tube(PackedVector3Array([Vector3(-GRID * 0.5 - 0.02, rise + 0.06, 0), Vector3(GRID * 0.5 + 0.02, rise + 0.06, 0)]), PackedFloat32Array([0.11, 0.11]), PackedColorArray([cap, cap]), _li(lod, [6, 4]), true, true)


## Roof plane between an eave line (y=eave.y at z=eave.z) and a ridge line, width along X.
static func _roof_plane(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, material: String, eave: Vector3, ridge: Vector3, width: float, overhang_sides: bool) -> void:
	var half := width * 0.5 + (0.04 if overhang_sides else 0.0)
	var dir := (ridge - eave)
	var length := dir.length()
	dir = dir.normalized()
	var normal := Vector3(1, 0, 0).cross(dir).normalized()
	if normal.y < 0.0:
		normal = -normal
	var basis := Basis(Vector3.RIGHT, normal, -dir)
	if basis.determinant() < 0.0:
		basis = Basis(Vector3.RIGHT, normal, dir)
	var thick := 0.22 if material == "thatch" else 0.08
	if lod >= 1:
		var c := pal.c(&"thatch") if material == "thatch" else pal.c(&"shingle")
		b.box(eave.lerp(ridge, 0.5) + normal * thick * 0.5, Vector3(half * 2.0, thick, length), c, basis)
		return
	if material == "thatch":
		var rows := 4
		for r in rows:
			var t0 := float(r) / rows
			var t1 := float(r + 1) / rows + 0.08
			var center := eave + (ridge - eave) * ((t0 + minf(t1, 1.0)) * 0.5)
			var len_r := length * (minf(t1, 1.0) - t0)
			var col := pal.cj(&"thatch", rng, 0.01, 0.04, 0.05).darkened(0.08 * (rows - r - 1) * 0.5)
			b.rough_box(center + normal * (thick * 0.5 + r * 0.01), Vector3(half * 2.0, thick, len_r), col, rng, 0.05, basis, 0.2)
			# straw tufts along the lower edge of each band
			var edge := eave + (ridge - eave) * t0 + normal * (thick + r * 0.01)
			var tufts := 9
			for k in tufts:
				var x := -half + (k + 0.5) * (half * 2.0 / tufts) + rng.randf_range(-0.05, 0.05)
				var p := edge + Vector3(x, 0, 0)
				var ta := p + Vector3(-0.1, 0, 0) - normal * 0.02
				var tb := p + Vector3(0.1, 0, 0) - normal * 0.02
				var tc := p - dir * rng.randf_range(0.08, 0.16) - normal * 0.08
				if (tb - ta).cross(tc - ta).dot(normal) < 0.0:
					var tmp := tb
					tb = tc
					tc = tmp
				b.tri(ta, tb, tc, col.darkened(0.1), col.darkened(0.25), col.darkened(0.1))
	else:
		# shingles: overlapping rows, staggered
		var rows := 6
		var row_len := length / rows * 1.35
		for r in rows:
			var t := (float(r) + 0.5) / rows
			var row_center := eave + (ridge - eave) * t
			var count := 6
			var sw := half * 2.0 / count
			var stagger := 0.5 if r % 2 == 1 else 0.0
			for k in count + (1 if stagger > 0.0 else 0):
				var x := -half + (k + 0.5 - stagger) * sw
				var x0 := maxf(x - sw * 0.5, -half)
				var x1 := minf(x + sw * 0.5, half)
				if x1 - x0 < 0.05:
					continue
				var col := pal.cj(&"shingle", rng, 0.02, 0.05, 0.08)
				var tilt := Basis(Vector3.RIGHT, -0.06)
				b.rough_box(row_center + normal * (0.05 + r * 0.004) + Vector3((x0 + x1) * 0.5, 0, 0), Vector3(x1 - x0 - 0.02, 0.05, row_len), col, rng, 0.06, basis * tilt, 0.18)
		# under-board
		b.box(eave.lerp(ridge, 0.5) + normal * 0.01, Vector3(half * 2.0, 0.03, length), pal.c(&"wood_dark"), basis)


## Pyramid (hip) roof covering one 2 x 2 m tile; eaves at y = 0 (place it on top of the walls),
## apex at y = opts.rise (default 1.0). Overhang ROOF_OVERHANG on all sides.
static func roof_hip(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary, material: String) -> void:
	b.surface(&"prop")
	var e := GRID * 0.5 + ROOF_OVERHANG
	var rise := float(opts.get("rise", 1.0))
	var apex := Vector3(0, rise, 0)
	var base_col := pal.c(&"thatch") if material == "thatch" else pal.c(&"shingle")
	for side in 4:
		b.xform = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		var eave := Vector3(0, 0, e)
		var dir := (apex - eave).normalized()
		var normal := Vector3(1, 0, 0).cross(dir).normalized()
		if normal.y < 0.0:
			normal = -normal
		var basis := Basis(Vector3.RIGHT, normal, -dir)
		if basis.determinant() < 0.0:
			basis = Basis(Vector3.RIGHT, normal, dir)
		var length := (apex - eave).length()
		var thick := 0.2 if material == "thatch" else 0.07
		# solid triangular slab (top + fascia), always present: it closes the gaps between rows
		var lift := normal * thick
		var c0 := base_col.darkened(0.12)
		b.tri(Vector3(-e, 0, e) + lift, Vector3(e, 0, e) + lift, apex + lift, c0, c0, base_col)
		b.quad(Vector3(-e, 0, e), Vector3(e, 0, e), Vector3(e, 0, e) + lift, Vector3(-e, 0, e) + lift, c0.darkened(0.2))
		if lod >= 1:
			continue
		var rows := 4 if material == "thatch" else 6
		for r in rows:
			var t0 := float(r) / rows
			var t1 := float(r + 1) / rows
			var tm := (t0 + t1) * 0.5
			var hw := e * (1.0 - tm) - 0.06
			if hw < 0.08:
				continue
			var center := eave.lerp(apex, tm) + Vector3(0, 0, 0)
			var row_len := length * (t1 - t0) * 1.3
			if material == "thatch":
				var col := pal.cj(&"thatch", rng, 0.01, 0.04, 0.05).darkened(0.05 * (rows - r - 1))
				b.rough_box(center + normal * (thick + 0.03 + r * 0.01), Vector3(hw * 2.0, 0.08, row_len), col, rng, 0.04, basis, 0.2)
			else:
				var count := maxi(1, int(ceil(hw * 2.0 / 0.5)))
				var sw := hw * 2.0 / count
				var stagger := 0.5 if r % 2 == 1 else 0.0
				for k in count:
					var x := -hw + (k + 0.5) * sw + (stagger - 0.25) * sw * 0.3
					var col := pal.cj(&"shingle", rng, 0.02, 0.05, 0.08)
					var tilt := Basis(Vector3.RIGHT, -0.06)
					b.rough_box(center + normal * (thick + 0.02 + r * 0.004) + Vector3(x, 0, 0), Vector3(sw - 0.03, 0.045, row_len), col, rng, 0.05, basis * tilt, 0.18)
	b.xform = Transform3D.IDENTITY
	# hip caps and finial
	var cap := pal.c(&"thatch").darkened(0.25) if material == "thatch" else pal.c(&"wood_dark")
	var cap_r := 0.09 if material == "thatch" else 0.06
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var corner := Vector3(sx * e, 0.12, sz * e)
			b.tube(PackedVector3Array([corner, apex + Vector3(0, 0.12, 0)]), PackedFloat32Array([cap_r, cap_r * 0.9]), PackedColorArray([cap, cap]), _li(lod, [5, 3]), false, false)
	var top := apex + Vector3(0, 0.1, 0)
	b.cylinder(top, top + Vector3(0, 0.22, 0), 0.07, 0.04, _li(lod, [6, 4]), cap, cap.lightened(0.1))
	if lod == 0 and rng.randf() < 0.4:
		b.blob(top + Vector3(0, 0.27, 0), Vector3.ONE * 0.07, 1, VLPalette.LEPUS_VIOLET.darkened(0.2), VLPalette.LEPUS_VIOLET)


## Triangular gable wall closing a roof end. opts.span: 1 (ridge piece) or 2 (two slopes).
static func gable(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	var span := int(opts.get("span", 1))
	var half := GRID * span * 0.5
	var rise := ROOF_RISE * 0.5 * span
	var t := WALL_T_WOOD
	if lod >= 1:
		var c := pal.c(&"wood")
		for side in [-1.0, 1.0]:
			var z: float = side * t * 0.5
			var a := Vector3(-half, 0, z)
			var bb := Vector3(half, 0, z)
			var top := Vector3(0, rise, z)
			if side > 0:
				b.tri(a, bb, top, c)
			else:
				b.tri(bb, a, top, c)
		return
	var plank_h := 0.25
	var y := 0.0
	while y < rise - 0.02:
		var y1 := minf(y + plank_h, rise)
		var w0 := half * (1.0 - y / rise)
		var w1 := half * (1.0 - y1 / rise)
		var w := (w0 + w1)
		if w > 0.1:
			b.rough_box(Vector3(0, (y + y1) * 0.5, 0), Vector3(w, y1 - y - 0.02, t), pal.cj(&"wood", rng, 0.015, 0.05, 0.07), rng, 0.04)
		y = y1
	b.rough_box(Vector3(0, 0.05, 0), Vector3(half * 2.0, 0.1, t + 0.04), pal.c(&"wood_dark"), rng, 0.02)
	# small round vent with a Lepus violet accent
	if lod == 0 and rise > 0.6:
		b.disc(Vector3(0, rise * 0.45, t * 0.5 + 0.01), Vector3.BACK, 0.12, 8, pal.c(&"ink"), pal.c(&"wood_dark"))


# --------------------------------------------------------------------------- fences, stairs, pillars

static func _post(b: VLMeshBuilder, pal: VLPalette, rng: RandomNumberGenerator, pos: Vector3, h: float, r: float, sides: int) -> void:
	var c := pal.cj(&"wood_dark", rng, 0.01, 0.04, 0.06)
	b.tube(PackedVector3Array([pos, pos + Vector3(0, h, 0), pos + Vector3(0, h + r * 1.6, 0)]), PackedFloat32Array([r, r * 0.95, 0.0]), PackedColorArray([c.darkened(0.15), c, c.lightened(0.1)]), sides, false, false)


## Fence segment: post at x = -1, rails to x = +1 (the next segment / fence_post closes it).
static func fence(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	_post(b, pal, rng, Vector3(-GRID * 0.5, 0, 0), 0.95, 0.07, _li(lod, [6, 4]))
	for yy in [0.35, 0.75]:
		var sag := rng.randf_range(-0.03, 0.03)
		var p0 := Vector3(-GRID * 0.5, yy + sag, 0.06)
		var p1 := Vector3(GRID * 0.5, yy - sag, 0.06)
		var c := pal.cj(&"wood", rng, 0.015, 0.05, 0.07)
		var center := (p0 + p1) * 0.5
		var basis := Basis(Vector3.BACK, (p1 - p0).angle_to(Vector3.RIGHT) * signf(p1.y - p0.y))
		b.rough_box(center, Vector3(GRID + 0.08, 0.1, 0.05), c, rng, 0.03, basis)
	if lod == 0:
		# middle picket for a cosier, less industrial look
		_post(b, pal, rng, Vector3(0, 0, 0), 0.8, 0.045, 4)


static func fence_post(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	_post(b, pal, rng, Vector3.ZERO, 0.95, 0.07, _li(lod, [6, 4]))


## Gate: posts at both ends, swinging part "gate" hinged at x = -0.9.
static func fence_gate(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	_post(b, pal, rng, Vector3(-GRID * 0.5, 0, 0), 1.05, 0.08, _li(lod, [6, 4]))
	_post(b, pal, rng, Vector3(GRID * 0.5, 0, 0), 1.05, 0.08, _li(lod, [6, 4]))
	var g := b.part(&"gate", Transform3D(Basis.IDENTITY, Vector3(-GRID * 0.5 + 0.1, 0, 0)))
	g.surface(&"prop")
	var w := GRID - 0.22
	for yy in [0.25, 0.8]:
		g.rough_box(Vector3(w * 0.5, yy, 0), Vector3(w, 0.1, 0.05), pal.cj(&"wood", rng), rng, 0.02)
	var n := 5
	for i in n:
		var x := w * (i + 0.5) / n
		g.rough_box(Vector3(x, 0.55, 0.04), Vector3(0.08, 0.85, 0.035), pal.cj(&"wood", rng), rng, 0.03)
	var diag := Vector3(w, 0.55, 0)
	g.rough_box(Vector3(w * 0.5, 0.525, -0.035), Vector3(diag.length(), 0.08, 0.03), pal.c(&"wood_dark"), rng, 0.01, Basis(Vector3.BACK, atan2(0.55, w)))


static func stairs(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	_apply_height(opts)
	b.surface(&"prop")
	var steps := 5
	var rise := _wh * 0.5
	var sh := rise / steps
	var run := GRID / steps
	for i in steps:
		var z := GRID * 0.5 - run * (i + 0.5)
		var top := sh * (i + 1)
		if lod == 0:
			b.rough_box(Vector3(0, top - 0.04, z), Vector3(GRID * 0.8, 0.08, run + 0.04), pal.cj(&"wood", rng, 0.015, 0.05, 0.07), rng, 0.03)
		else:
			b.box(Vector3(0, top * 0.5, z), Vector3(GRID * 0.8, top, run), pal.c(&"wood"))
	if lod == 0:
		for side in [-1.0, 1.0]:
			var a := Vector3(side * GRID * 0.42, 0.0, GRID * 0.5)
			var bb := Vector3(side * GRID * 0.42, rise, -GRID * 0.5)
			var center := (a + bb) * 0.5
			var ang := atan2(rise, GRID)
			b.rough_box(center + Vector3(0, -0.05, 0), Vector3(0.08, 0.24, sqrt(rise * rise + GRID * GRID)), pal.c(&"wood_dark"), rng, 0.01, Basis(Vector3.RIGHT, ang))


static func pillar(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary, material: String) -> void:
	_apply_height(opts)
	b.surface(&"prop")
	if material == "wood":
		var c := pal.c(&"wood_dark")
		b.box(Vector3(0, _wh * 0.5, 0), Vector3(0.22, _wh, 0.22), c)
		if lod == 0:
			b.rough_box(Vector3(0, 0.08, 0), Vector3(0.32, 0.16, 0.32), c.darkened(0.1), rng, 0.04)
			b.rough_box(Vector3(0, _wh - 0.08, 0), Vector3(0.32, 0.16, 0.32), c.darkened(0.1), rng, 0.04)
	else:
		var y := 0.0
		var i := 0
		while y < _wh - 0.01:
			var h := minf(rng.randf_range(0.3, 0.45), _wh - y)
			var w := 0.42 if i % 2 == 0 else 0.38
			if lod == 0:
				b.rough_box(Vector3(0, y + h * 0.5, 0), Vector3(w, h - 0.02, w), pal.cj(&"stone_block", rng, 0.01, 0.03, 0.08), rng, 0.08)
			y += h
			i += 1
		if lod >= 1:
			b.box(Vector3(0, _wh * 0.5, 0), Vector3(0.4, _wh, 0.4), pal.c(&"stone_block"))
