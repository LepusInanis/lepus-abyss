class_name VLGenRocks
extends RefCounted
## Rocks, ore deposits and crystals. Rocks use the "plane cut" technique: a jittered
## icosphere is clipped by random planes, which gives large clean facets that read well
## from an isometric camera. Upward faces receive moss / snow / sand from the prop shader.

const T := preload("res://modules/visual_library/generators/vl_gen_trees.gd")


static func _li(lod: int, values: Array) -> int:
	return int(values[mini(lod, values.size() - 1)])


## Adds a faceted rock. Returns its approximate top height.
static func faceted_rock(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, center: Vector3, size: Vector3, subdiv: int, cuts: int, c_dark: Color, c_light: Color, sink := 0.25) -> float:
	var ico := VLIcosphere.get_sphere(subdiv)
	var unit: PackedVector3Array = ico[0]
	var ids: PackedInt32Array = ico[1]
	var planes: Array[Plane] = []
	for i in cuts:
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 1.0), rng.randf_range(-1, 1)).normalized()
		planes.append(Plane(n, rng.randf_range(0.55, 0.82)))
	# flat top facet now and then
	if rng.randf() < 0.5:
		planes.append(Plane(Vector3(rng.randf_range(-0.2, 0.2), 1, rng.randf_range(-0.2, 0.2)).normalized(), rng.randf_range(0.55, 0.8)))
	var pos := PackedVector3Array()
	pos.resize(unit.size())
	var top := -INF
	for i in unit.size():
		var p := unit[i] * rng.randf_range(0.94, 1.06)
		for pl in planes:
			var d := pl.distance_to(p)
			if d > 0.0:
				p -= pl.normal * d
		p.y = maxf(p.y, -sink)
		var wp := center + Vector3(p.x * size.x, p.y * size.y, p.z * size.z)
		pos[i] = wp
		top = maxf(top, wp.y)
	for t in range(0, ids.size(), 3):
		var a := pos[ids[t]]
		var bb := pos[ids[t + 1]]
		var c := pos[ids[t + 2]]
		var avg_y := (unit[ids[t]].y + unit[ids[t + 1]].y + unit[ids[t + 2]].y) / 3.0
		var col := c_dark.lerp(c_light, clampf(avg_y * 0.5 + 0.5, 0.0, 1.0))
		col = col.lightened(rng.randf_range(-0.03, 0.05))
		b.tri(a, bb, c, col)
	return top


static func rock_boulder(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.6, 1.6, T._size(rng, opts))
	b.surface(&"prop")
	var size := Vector3(rng.randf_range(0.9, 1.2), rng.randf_range(0.75, 1.0), rng.randf_range(0.8, 1.1)) * s
	# flat underside (sink 0.25) ends 0.08 * size.y below ground: the rock sits embedded, never floats
	faceted_rock(b, rng, pal, Vector3(0, size.y * 0.17, 0), size, _li(lod, [2, 1]), _li(lod, [7, 5]), pal.cj(&"rock_dark", rng, 0.01, 0.03, 0.04), pal.cj(&"rock_light", rng, 0.01, 0.03, 0.04))
	if lod == 0 and rng.randf() < 0.5:
		var a := rng.randf() * TAU
		var sz := size * rng.randf_range(0.3, 0.45)
		faceted_rock(b, rng, pal, Vector3(cos(a) * size.x * 0.95, sz.y * 0.4, sin(a) * size.z * 0.95) + Vector3(0, sz.y * -0.23, 0), sz, 1, 4, pal.c(&"rock_dark"), pal.c(&"rock"))


static func rock_small(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	var n := _li(lod, [5, 3])
	for i in n:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.2, 0.42) if i > 0 else 0.0
		var f := 1.0 if i == 0 else rng.randf_range(0.4, 0.75)
		var sz := Vector3(rng.randf_range(0.36, 0.46), rng.randf_range(0.22, 0.3), rng.randf_range(0.32, 0.42)) * f
		# only the biggest pebble gets the finer sphere
		faceted_rock(b, rng, pal, Vector3(cos(a) * r, sz.y * 0.18, sin(a) * r), sz, 1 if (i == 0 and lod == 0) else 0, 3, pal.cj(&"rock_dark", rng), pal.cj(&"rock_light", rng))


static func rock_slab(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.4, T._size(rng, opts))
	b.surface(&"prop")
	var layers := _li(lod, [3, 2])
	var y := 0.0
	for i in layers:
		var f := 1.0 - i * 0.22
		var size := Vector3(rng.randf_range(1.0, 1.3) * f, rng.randf_range(0.18, 0.28), rng.randf_range(0.7, 0.95) * f) * s
		var off := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15)) * s
		faceted_rock(b, rng, pal, off + Vector3(0, y + size.y * 0.5, 0), size, 1, 6, pal.cj(&"rock_dark", rng), pal.cj(&"rock_light", rng), 0.9)
		y += size.y * 0.9


static func rock_spire(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.4, T._size(rng, opts))
	b.surface(&"prop")
	var parts := _li(lod, [4, 3, 2])
	var y := 0.0
	var off := Vector3.ZERO
	for i in parts:
		var f := 1.0 - float(i) / parts * 0.6
		var size := Vector3(0.8 * f, rng.randf_range(0.8, 1.1), 0.75 * f) * s
		faceted_rock(b, rng, pal, off + Vector3(0, y + size.y * 0.5, 0), size, _li(lod, [1, 1, 0]), 5, pal.cj(&"rock_dark", rng), pal.cj(&"rock_light", rng), 0.95)
		y += size.y * 0.85
		off += Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * s


# --------------------------------------------------------------------------- crystals & ores

## Hexagonal-ish prism with a pointed tip (flat shaded).
static func crystal(b: VLMeshBuilder, base: Vector3, dir: Vector3, length: float, radius: float, sides: int, c0: Color, c1: Color) -> void:
	var p := PackedVector3Array([base - dir * radius, base + dir * length * 0.72, base + dir * length])
	b.tube(p, PackedFloat32Array([radius * 0.85, radius, 0.0]), PackedColorArray([c0, c1, c1.lightened(0.25)]), sides, false, false, null, 0.0, true)


static func crystal_cluster(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.6, 1.3, T._size(rng, opts))
	b.surface(&"prop")
	faceted_rock(b, rng, pal, Vector3(0, 0.08, 0), Vector3(0.45, 0.25, 0.4) * s, 1, 4, pal.c(&"rock_dark"), pal.c(&"rock"))
	b.surface(&"glow")
	b.cover = 0.0
	var col := pal.cj(&"crystal", rng, 0.03, 0.05, 0.05)
	var n := _li(lod, [7, 4])
	for i in n:
		var a := rng.randf() * TAU
		var tilt := 0.0 if i == 0 else rng.randf_range(0.25, 0.7)
		var dir := Vector3(cos(a) * tilt, 1, sin(a) * tilt).normalized()
		var length := (1.0 if i == 0 else rng.randf_range(0.4, 0.75)) * 1.1 * s
		var base := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else rng.randf_range(0.08, 0.25)) * s + Vector3(0, 0.1, 0)
		crystal(b, base, dir, length, length * 0.16, _li(lod, [6, 4]), col.darkened(0.35), col)
	b.cover = 1.0


## Ore deposit: a dark boulder with embedded nuggets / crystals. kind:
## copper, iron, gold, silver, coal, crystal, abyssite.
static func ore(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary, kind: String) -> void:
	var s := lerpf(0.75, 1.25, T._size(rng, opts))
	b.surface(&"prop")
	var dark := pal.c(&"rock_dark")
	var light := pal.c(&"rock")
	if kind == "abyssite":
		dark = VLPalette.LEPUS_INK
		light = VLPalette.LEPUS_INK.lerp(VLPalette.LEPUS_VIOLET, 0.25)
	elif kind == "coal":
		dark = dark.darkened(0.3)
	var size := Vector3(0.95, 0.75, 0.85) * s
	var center := Vector3(0, size.y * 0.2, 0)
	faceted_rock(b, rng, pal, center, size, _li(lod, [2, 1]), 6, dark, light)
	var count := _li(lod, [8, 5])
	b.cover = 0.0
	for i in count:
		# points spread over the upper half, pushed out so they read from far away
		var a := TAU * float(i) / count + rng.randf_range(-0.35, 0.35)
		var up := rng.randf_range(0.05, 0.85)
		var dir := Vector3(cos(a) * (1.0 - up * 0.6), up, sin(a) * (1.0 - up * 0.6)).normalized()
		var pos := center + Vector3(dir.x * size.x, dir.y * size.y, dir.z * size.z) * 0.68
		match kind:
			"crystal", "abyssite":
				b.surface(&"glow")
				var col := pal.c(&"crystal") if kind == "crystal" else VLPalette.LEPUS_BONE.lerp(VLPalette.LEPUS_VIOLET_GLOW, rng.randf_range(0.2, 0.6))
				var l := rng.randf_range(0.35, 0.7) * s
				crystal(b, pos - dir * 0.08, (dir + Vector3(0, 0.7, 0)).normalized(), l, l * 0.22, _li(lod, [6, 4]), col.darkened(0.4), col)
			"coal":
				b.surface(&"prop")
				var r := rng.randf_range(0.16, 0.26) * s
				nodule(b, rng, pos, dir, r, pal.c(&"ore_coal"), pal.c(&"ore_coal").lightened(0.2))
			"iron":
				var rust := i % 2 == 0
				b.surface(&"prop" if rust else &"metal")
				var r := rng.randf_range(0.14, 0.22) * s
				var col := pal.c(&"ore_iron") if rust else pal.c(&"iron").lightened(0.25)
				nodule(b, rng, pos, dir, r, col.darkened(0.25), col.lightened(0.1))
			"copper":
				var patina := i % 3 == 0
				b.surface(&"prop" if patina else &"metal")
				var r := rng.randf_range(0.13, 0.2) * s
				var col := pal.c(&"ore_copper_patina") if patina else pal.c(&"ore_copper")
				nodule(b, rng, pos, dir, r, col.darkened(0.2), col.lightened(0.1))
			"gold", "silver":
				b.surface(&"metal")
				var r := rng.randf_range(0.12, 0.19) * s
				var col := pal.c(&"ore_gold") if kind == "gold" else pal.c(&"ore_silver")
				nodule(b, rng, pos, dir, r, col.darkened(0.15), col.lightened(0.15))
	# vein stripes on coal / iron for readability from distance
	if lod == 0 and (kind == "coal" or kind == "iron"):
		b.surface(&"prop")
		var vc := pal.c(&"ore_coal") if kind == "coal" else pal.c(&"ore_iron").darkened(0.2)
		for i in 2:
			var a := rng.randf() * TAU
			var p0 := center + Vector3(cos(a) * size.x * 0.75, size.y * 0.1, sin(a) * size.z * 0.75)
			var p1 := center + Vector3(cos(a + 0.9) * size.x * 0.7, size.y * 0.42, sin(a + 0.9) * size.z * 0.7)
			b.tube(PackedVector3Array([p0, p0.lerp(p1, 0.5) + Vector3(0, 0.05, 0), p1]), PackedFloat32Array([0.05, 0.06, 0.04]) , PackedColorArray([vc, vc, vc]), 4, true, true, null, 0.0, true)
	b.cover = 1.0


## Faceted ore nodule sitting on the rock surface (flat shaded, slightly elongated along `dir`).
static func nodule(b: VLMeshBuilder, rng: RandomNumberGenerator, pos: Vector3, dir: Vector3, r: float, c0: Color, c1: Color) -> void:
	var radii := Vector3(r, r * 0.8, r) * Vector3(rng.randf_range(0.8, 1.2), rng.randf_range(0.8, 1.2), rng.randf_range(0.8, 1.2))
	b.blob(pos + dir * r * 0.3, radii, 0, c0, c1, rng, 0.25, true)
