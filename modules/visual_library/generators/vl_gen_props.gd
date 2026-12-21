class_name VLGenProps
extends RefCounted
## Camp / settlement props. Assets with fire or light add attachments that
## VisualLibrary.create() turns into VLFireFX / VLFlickerLight nodes, so the same mesh can
## still be MultiMesh-instanced without FX when needed.

const T := preload("res://modules/visual_library/generators/vl_gen_trees.gd")
const R := preload("res://modules/visual_library/generators/vl_gen_rocks.gd")


static func _li(lod: int, values: Array) -> int:
	return int(values[mini(lod, values.size() - 1)])


static func _ring(b: VLMeshBuilder, center: Vector3, radius: float, tube_r: float, sides: int, segs: int, col: Color) -> void:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in segs + 1:
		var a := TAU * float(i) / segs
		path.append(center + Vector3(cos(a) * radius, 0, sin(a) * radius))
		radii.append(tube_r)
		cols.append(col)
	b.tube(path, radii, cols, sides, false, false)


# --------------------------------------------------------------------------- fire

static func campfire(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	# stone ring
	var stones := _li(lod, [9, 7])
	for i in stones:
		var a := TAU * float(i) / stones + rng.randf_range(-0.1, 0.1)
		var p := Vector3(cos(a), 0, sin(a)) * 0.55
		R.faceted_rock(b, rng, pal, p + Vector3(0, 0.07, 0), Vector3(0.16, 0.12, 0.13) * rng.randf_range(0.85, 1.2), _li(lod, [1, 0]), 3, pal.c(&"rock_dark"), pal.c(&"rock_light"), 0.5)
	# ash bed + glowing embers
	b.cover = 0.0
	b.disc(Vector3(0, 0.02, 0), Vector3.UP, 0.45, 10, pal.c(&"ink").lightened(0.15), pal.c(&"rock_dark").darkened(0.3))
	# crossed logs
	var logs := _li(lod, [4, 3])
	for i in logs:
		var a := TAU * float(i) / logs + rng.randf_range(-0.15, 0.15)
		var d := Vector3(cos(a), 0, sin(a))
		var p0 := d * 0.42 + Vector3(0, 0.06, 0)
		var p1 := -d * 0.05 + Vector3(0, 0.3, 0)
		b.tube(PackedVector3Array([p0, p1]), PackedFloat32Array([0.06, 0.05]), PackedColorArray([pal.c(&"bark"), pal.c(&"ink").lerp(pal.c(&"bark_dark"), 0.3)]), _li(lod, [6, 4]), true, true)
	b.surface(&"glow")
	for i in _li(lod, [6, 3]):
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.05, 0.3)
		b.blob(Vector3(cos(a) * r, 0.04, sin(a) * r), Vector3(0.06, 0.03, 0.05), 0, Color(0.9, 0.25, 0.05), Color(1.0, 0.62, 0.2), rng, 0.2, true)
	b.cover = 1.0
	b.attach(&"Fire", &"fire", Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)), {"size": 1.0, "light": 1.4})


static func torch(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	var h := 1.45
	b.cylinder(Vector3(0, -0.15, 0), Vector3(0, h, 0), 0.035, 0.045, _li(lod, [6, 4]), pal.c(&"wood_dark"), pal.c(&"wood"), false)
	b.cover = 0.0
	b.cylinder(Vector3(0, h - 0.05, 0), Vector3(0, h + 0.12, 0), 0.06, 0.07, _li(lod, [6, 4]), pal.c(&"cloth").darkened(0.5), pal.c(&"ink"), true)
	b.surface(&"metal")
	b.cylinder(Vector3(0, h - 0.12, 0), Vector3(0, h - 0.04, 0), 0.055, 0.055, 6, pal.c(&"iron"), pal.c(&"iron"), true, true)
	b.cover = 1.0
	b.attach(&"Fire", &"fire", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.4), Vector3(0, h + 0.1, 0)), {"size": 0.4, "light": 0.8})


# --------------------------------------------------------------------------- lanterns

static func _lantern_body(b: VLMeshBuilder, pal: VLPalette, lod: int, base: Vector3, scale: float, glow_col: Color) -> void:
	var w := 0.18 * scale
	var h := 0.3 * scale
	var ink := pal.c(&"ink")
	b.surface(&"metal")
	b.cover = 0.0
	b.box(base + Vector3(0, 0.02 * scale, 0), Vector3(w * 1.3, 0.04 * scale, w * 1.3), ink)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			b.box(base + Vector3(cx * w * 0.5, h * 0.5, cz * w * 0.5), Vector3(0.022, h, 0.022) * scale, ink)
	# roof
	var top := base + Vector3(0, h, 0)
	b.cylinder(top, top + Vector3(0, 0.12 * scale, 0), w * 0.95, 0.02 * scale, 4, ink, ink.lightened(0.1), false, true)
	if lod == 0:
		_ring(b, top + Vector3(0, 0.15 * scale, 0), 0.035 * scale, 0.008 * scale, 4, 8, ink)
	# glowing core
	b.surface(&"glow")
	b.box(base + Vector3(0, h * 0.5, 0), Vector3(w * 0.82, h * 0.85, w * 0.82), glow_col, Basis.IDENTITY, 0.0)
	b.cover = 1.0


## Standing lamp post with a lantern; violet "Lepus" flame variant via opts.violet = true.
static func lantern_post(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	var h := 1.9
	var violet: bool = bool(opts.get("violet", pal.biome_id == &"abyss"))
	b.box(Vector3(0, h * 0.5, 0), Vector3(0.1, h, 0.1), pal.c(&"wood_dark"))
	b.rough_box(Vector3(0, 0.08, 0), Vector3(0.24, 0.16, 0.24), pal.c(&"stone_block"), rng, 0.08)
	# arm
	b.box(Vector3(0.18, h - 0.06, 0), Vector3(0.42, 0.06, 0.06), pal.c(&"wood_dark"))
	var col := pal.c(&"accent_glow") if violet else pal.c(&"glow_warm")
	_lantern_body(b, pal, lod, Vector3(0.34, h - 0.45, 0), 1.0, col)
	b.surface(&"metal")
	b.cylinder(Vector3(0.34, h - 0.1, 0), Vector3(0.34, h - 0.03, 0), 0.006, 0.006, 3, pal.c(&"ink"), pal.c(&"ink"), false)
	b.attach(&"Light", &"light", Transform3D(Basis.IDENTITY, Vector3(0.34, h - 0.3, 0)), {"color": col, "energy": 0.9, "range": 6.0, "flicker": 0.06})


static func lantern_hanging(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var violet: bool = bool(opts.get("violet", pal.biome_id == &"abyss"))
	var col := pal.c(&"accent_glow") if violet else pal.c(&"glow_warm")
	# origin = hook point; the lantern hangs below it
	_lantern_body(b, pal, lod, Vector3(0, -0.5, 0), 1.0, col)
	b.surface(&"metal")
	b.cylinder(Vector3(0, -0.2, 0), Vector3(0, 0.0, 0), 0.006, 0.006, 3, pal.c(&"ink"), pal.c(&"ink"), false)
	b.attach(&"Light", &"light", Transform3D(Basis.IDENTITY, Vector3(0, -0.35, 0)), {"color": col, "energy": 0.8, "range": 5.0, "flicker": 0.06})


# --------------------------------------------------------------------------- storage & crafting

## Wooden chest with iron bands. Part "lid" is hinged on its back edge (rotate around +X to open,
## negative angles open it upwards).
static func chest(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var w := 0.9
	var d := 0.56
	var h := 0.42
	b.surface(&"prop")
	if lod == 0:
		var planks := 3
		for i in planks:
			var y := h * (i + 0.5) / planks
			b.rough_box(Vector3(0, y, 0), Vector3(w, h / planks - 0.012, d), pal.cj(&"wood", rng, 0.01, 0.04, 0.06), rng, 0.015)
	else:
		b.box(Vector3(0, h * 0.5, 0), Vector3(w, h, d), pal.c(&"wood"))
	b.surface(&"metal")
	b.cover = 0.0
	var ink := pal.c(&"ink")
	for x in [-w * 0.32, w * 0.32]:
		b.box(Vector3(x, h * 0.5, 0), Vector3(0.06, h + 0.01, d + 0.02), ink)
	b.box(Vector3(0, 0.02, 0), Vector3(w + 0.02, 0.04, d + 0.02), ink)
	# lid part
	var lid := b.part(&"lid", Transform3D(Basis.IDENTITY, Vector3(0, h, -d * 0.5)))
	lid.surface(&"prop")
	var lid_h := 0.2
	# rounded lid made of a half tube along X
	var sides := _li(lod, [8, 5])
	var path := PackedVector3Array([Vector3(-w * 0.5, 0, d * 0.5), Vector3(w * 0.5, 0, d * 0.5)])
	for i in sides:
		var a0 := PI * float(i) / sides
		var a1 := PI * float(i + 1) / sides
		var p0 := Vector3(0, sin(a0) * lid_h, d * 0.5 + cos(a0) * d * 0.5)
		var p1 := Vector3(0, sin(a1) * lid_h, d * 0.5 + cos(a1) * d * 0.5)
		var col := pal.cj(&"wood", rng, 0.01, 0.03, 0.05)
		lid.quad(p0 + Vector3(-w * 0.5, 0, 0), p0 + Vector3(w * 0.5, 0, 0), p1 + Vector3(w * 0.5, 0, 0), p1 + Vector3(-w * 0.5, 0, 0), col)
		# end caps
		lid.tri(Vector3(-w * 0.5, 0, d * 0.5), p0 + Vector3(-w * 0.5, 0, 0), p1 + Vector3(-w * 0.5, 0, 0), pal.c(&"wood_dark"))
		lid.tri(Vector3(w * 0.5, 0, d * 0.5), p1 + Vector3(w * 0.5, 0, 0), p0 + Vector3(w * 0.5, 0, 0), pal.c(&"wood_dark"))
	lid.surface(&"metal")
	lid.cover = 0.0
	for x in [-w * 0.32, w * 0.32]:
		for i in sides:
			var a0 := PI * float(i) / sides
			var a1 := PI * float(i + 1) / sides
			var p0 := Vector3(x, sin(a0) * (lid_h + 0.012), d * 0.5 + cos(a0) * (d * 0.5 + 0.012))
			var p1 := Vector3(x, sin(a1) * (lid_h + 0.012), d * 0.5 + cos(a1) * (d * 0.5 + 0.012))
			lid.quad(p0 + Vector3(-0.03, 0, 0), p0 + Vector3(0.03, 0, 0), p1 + Vector3(0.03, 0, 0), p1 + Vector3(-0.03, 0, 0), ink)
	# lock plate with a Lepus violet gem
	lid.box(Vector3(0, -0.04, d + 0.012), Vector3(0.12, 0.14, 0.02), ink)
	lid.surface(&"glow")
	lid.blob(Vector3(0, -0.04, d + 0.03), Vector3(0.03, 0.035, 0.015), 0, pal.c(&"accent"), pal.c(&"accent_glow"), null, 0.0, true)
	b.cover = 1.0


static func crate(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	var s := 0.7
	b.box(Vector3(0, s * 0.5, 0), Vector3(s, s, s) * 0.96, pal.cj(&"wood", rng, 0.01, 0.04, 0.06))
	if lod == 0:
		var c := pal.c(&"wood_dark")
		# frame edges on the four vertical edges and the top / bottom rims
		for cx in [-1.0, 1.0]:
			for cz in [-1.0, 1.0]:
				b.box(Vector3(cx * s * 0.47, s * 0.5, cz * s * 0.47), Vector3(0.08, s, 0.08), c)
		for y in [0.04, s - 0.04]:
			for cz in [-1.0, 1.0]:
				b.box(Vector3(0, y, cz * s * 0.47), Vector3(s, 0.08, 0.08), c)
			for cx in [-1.0, 1.0]:
				b.box(Vector3(cx * s * 0.47, y, 0), Vector3(0.08, 0.08, s), c)
		# diagonal braces on two faces
		var ang := atan2(s, s)
		b.box(Vector3(0, s * 0.5, s * 0.49), Vector3(s * 1.3, 0.07, 0.02), c, Basis(Vector3.BACK, ang))
		b.box(Vector3(s * 0.49, s * 0.5, 0), Vector3(0.02, 0.07, s * 1.3), c, Basis(Vector3.RIGHT, ang))


static func barrel(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	var h := 0.9
	var sides := _li(lod, [12, 8])
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var cols := PackedColorArray()
	var segs := _li(lod, [4, 2])
	for i in segs + 1:
		var t := float(i) / segs
		path.append(Vector3(0, t * h, 0))
		radii.append(0.3 + sin(t * PI) * 0.06)
		cols.append(pal.cj(&"wood", rng, 0.01, 0.03, 0.05))
	b.tube(path, radii, cols, sides, false, true)
	b.cover = 0.0
	b.disc(Vector3(0, h + 0.002, 0), Vector3.UP, 0.27, sides, pal.c(&"wood_light"), pal.c(&"wood"))
	b.surface(&"metal")
	for t in [0.12, 0.88]:
		var r := 0.3 + sin(t * PI) * 0.06 + 0.008
		b.cylinder(Vector3(0, t * h - 0.03, 0), Vector3(0, t * h + 0.03, 0), r, r, sides, pal.c(&"ink"), pal.c(&"ink"), false)
	b.cover = 1.0


static func workbench(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	var w := 1.7
	var d := 0.72
	var h := 0.92
	# top planks
	var planks := _li(lod, [4, 1])
	for i in planks:
		var z := -d * 0.5 + d * (i + 0.5) / planks
		b.rough_box(Vector3(0, h - 0.045, z), Vector3(w, 0.09, d / planks - 0.01), pal.cj(&"wood", rng, 0.01, 0.04, 0.07).lightened(0.05), rng, 0.02)
	# legs + stretchers
	var leg := pal.c(&"wood_dark")
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			b.rough_box(Vector3(cx * (w * 0.5 - 0.1), (h - 0.09) * 0.5, cz * (d * 0.5 - 0.08)), Vector3(0.11, h - 0.09, 0.11), leg, rng, 0.03)
		b.box(Vector3(cx * (w * 0.5 - 0.1), 0.2, 0), Vector3(0.07, 0.07, d - 0.16), leg)
	b.box(Vector3(0, 0.2, 0), Vector3(w - 0.2, 0.07, 0.07), leg)
	if lod > 0:
		return
	# lower shelf with a plank and logs
	b.rough_box(Vector3(0, 0.26, 0), Vector3(w - 0.3, 0.04, d - 0.2), pal.c(&"wood"), rng, 0.02)
	b.cylinder(Vector3(-0.3, 0.33, -0.1), Vector3(0.25, 0.33, -0.12), 0.06, 0.06, 6, pal.c(&"bark"), pal.c(&"bark"), true, true)
	# vise block
	b.rough_box(Vector3(w * 0.5 - 0.14, h + 0.06, d * 0.3), Vector3(0.2, 0.12, 0.16), pal.c(&"wood_dark"), rng, 0.03)
	# tools: hammer, saw, chisel, a violet crystal being worked on
	b.surface(&"prop")
	b.cylinder(Vector3(-0.5, h + 0.02, 0.15), Vector3(-0.2, h + 0.02, 0.05), 0.018, 0.018, 4, pal.c(&"wood"), pal.c(&"wood"), true, true)
	b.surface(&"metal")
	b.cover = 0.0
	b.box(Vector3(-0.2, h + 0.03, 0.05), Vector3(0.06, 0.05, 0.14), pal.c(&"iron"), Basis(Vector3.UP, 0.32))
	# saw
	b.box(Vector3(0.25, h + 0.005, -0.12), Vector3(0.5, 0.008, 0.11), pal.c(&"ore_silver").darkened(0.2))
	b.surface(&"prop")
	b.box(Vector3(-0.02, h + 0.02, -0.12), Vector3(0.1, 0.035, 0.08), pal.c(&"wood_dark"))
	b.surface(&"glow")
	R.crystal(b, Vector3(0.55, h, 0.18), Vector3(0.3, 1, 0.1).normalized(), 0.18, 0.035, 5, pal.c(&"accent").darkened(0.3), pal.c(&"accent_glow"))
	b.cover = 1.0


# --------------------------------------------------------------------------- shelter & camp

## Simple lean-to: a pole frame with a slanted cloth / leaf roof, a bedroll and a stake line.
## Footprint ~ 3 x 2.4 m, open side faces +Z.
static func shelter(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	var w := 2.8
	var depth := 2.2
	var front_h := 1.9
	var back_h := 0.35
	var pole := pal.c(&"wood")
	var sides := _li(lod, [6, 4])
	for x in [-w * 0.5, w * 0.5]:
		b.cylinder(Vector3(x, 0, depth * 0.5 - 0.1), Vector3(x + rng.randf_range(-0.03, 0.03), front_h + 0.1, depth * 0.5 - 0.1), 0.06, 0.05, sides, pole.darkened(0.15), pole, true)
		b.cylinder(Vector3(x, 0, -depth * 0.5), Vector3(x, back_h + 0.15, -depth * 0.5), 0.05, 0.045, sides, pole.darkened(0.15), pole, true)
	# ridge pole
	b.cylinder(Vector3(-w * 0.5 - 0.15, front_h, depth * 0.5 - 0.1), Vector3(w * 0.5 + 0.15, front_h, depth * 0.5 - 0.1), 0.06, 0.06, sides, pole, pole, true, true)
	# slanted roof: cloth with Lepus stripes (white / black / violet), double-sided with wind
	b.surface(&"leaf")
	b.sway = 0.0
	b.flutter = 0.25
	b.cover = 0.6
	var stripes := [pal.c(&"cloth"), pal.c(&"cloth"), pal.c(&"accent").lightened(0.1), pal.c(&"cloth"), pal.c(&"ink").lightened(0.15)]
	var n := 10
	for i in n:
		var x0 := -w * 0.5 - 0.1 + (w + 0.2) * float(i) / n
		var x1 := -w * 0.5 - 0.1 + (w + 0.2) * float(i + 1) / n
		var col: Color = stripes[(i if i < 5 else n - 1 - i) % stripes.size()]
		var sag := 0.08
		var f0 := Vector3(x0, front_h + 0.06, depth * 0.5 - 0.1)
		var f1 := Vector3(x1, front_h + 0.06, depth * 0.5 - 0.1)
		var m0 := Vector3(x0, (front_h + back_h) * 0.5 - sag, -0.1)
		var m1 := Vector3(x1, (front_h + back_h) * 0.5 - sag, -0.1)
		var b0 := Vector3(x0, back_h, -depth * 0.5 - 0.25)
		var b1 := Vector3(x1, back_h, -depth * 0.5 - 0.25)
		b.quad(f0, f1, m1, m0, col, col.darkened(0.05))
		b.quad(m0, m1, b1, b0, col.darkened(0.05), col.darkened(0.12))
	b.cover = 1.0
	if lod > 0:
		return
	b.surface(&"prop")
	# guy ropes + stakes
	for x in [-w * 0.5, w * 0.5]:
		var top := Vector3(x, front_h + 0.05, depth * 0.5 - 0.1)
		var stake := Vector3(x * 1.25, 0.02, depth * 0.5 + 0.7)
		b.cylinder(stake, top, 0.008, 0.008, 3, pal.c(&"cloth").darkened(0.3), pal.c(&"cloth").darkened(0.3), false)
		b.cylinder(stake - Vector3(0, 0.05, 0), stake + Vector3(0, 0.12, 0), 0.025, 0.015, 4, pal.c(&"wood_dark"), pal.c(&"wood"), true)
	# bedroll inside
	var roll := VLMeshBuilder.new()
	bedroll(roll, rng, pal, lod, {})
	b.merge(roll, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.2, 0, -0.2)))
	# small supply sack
	b.blob(Vector3(-0.9, 0.22, -0.4), Vector3(0.22, 0.24, 0.2), 1, pal.c(&"cloth").darkened(0.4), pal.c(&"cloth").darkened(0.2), rng, 0.08, false)


static func bedroll(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	b.cover = 0.0
	var l := 1.8
	var w := 0.7
	var violet := pal.c(&"accent").lerp(pal.c(&"cloth"), 0.25)
	b.rough_box(Vector3(0, 0.04, 0), Vector3(w, 0.08, l), violet, rng, 0.03)
	b.rough_box(Vector3(0, 0.1, 0.2), Vector3(w * 0.96, 0.05, l * 0.7), pal.c(&"cloth"), rng, 0.04)
	# pillow roll
	b.cylinder(Vector3(-w * 0.45, 0.12, -l * 0.42), Vector3(w * 0.45, 0.12, -l * 0.42), 0.1, 0.1, _li(lod, [8, 5]), pal.c(&"cloth").darkened(0.1), pal.c(&"cloth"), true, true)
	b.cover = 1.0


## Lepus Inanis banner: black pole, white cloth with violet hare-ear sigil. Origin = pole base.
static func banner(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"metal")
	var h := 2.6
	var ink := pal.c(&"ink")
	b.cylinder(Vector3.ZERO, Vector3(0, h, 0), 0.04, 0.035, _li(lod, [6, 4]), ink, ink.lightened(0.1), true)
	b.cylinder(Vector3(-0.02, h - 0.12, 0), Vector3(0.72, h - 0.12, 0), 0.02, 0.02, 4, ink, ink, true, true)
	b.surface(&"glow")
	b.blob(Vector3(0, h + 0.04, 0), Vector3.ONE * 0.06, 0, pal.c(&"accent"), pal.c(&"accent_glow"), null, 0.0, true)
	b.surface(&"leaf")
	b.cover = 0.0
	b.wind_height = 0.0
	b.sway = 0.0
	b.flutter = 0.0
	var cloth := pal.c(&"bone")
	var top := h - 0.14
	var bottom := top - 1.3
	var x0 := 0.05
	var x1 := 0.7
	var segs := _li(lod, [5, 2])
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		b.flutter = t1
		var y0 := lerpf(top, bottom, t0)
		var y1 := lerpf(top, bottom, t1)
		b.quad(Vector3(x0, y1, 0), Vector3(x1, y1, 0), Vector3(x1, y0, 0), Vector3(x0, y0, 0), cloth.darkened(0.05 * t1), cloth)
	# swallow-tail bottom
	b.tri(Vector3(x0, bottom, 0), Vector3(x0, bottom - 0.25, 0), Vector3((x0 + x1) * 0.5, bottom + 0.18, 0), cloth.darkened(0.05))
	b.tri(Vector3((x0 + x1) * 0.5, bottom + 0.18, 0), Vector3(x1, bottom - 0.25, 0), Vector3(x1, bottom, 0), cloth.darkened(0.05))
	# violet sigil: two tall "ears" and a moon disc, slightly in front of the cloth
	if lod == 0:
		var cx := (x0 + x1) * 0.5
		var v := pal.c(&"accent")
		b.flutter = 0.4
		for side in [-1.0, 1.0]:
			var base := Vector3(cx + side * 0.07, top - 0.75, 0.012)
			b.blade(base, Vector3(side * 0.12, 1, 0).normalized(), Vector3.RIGHT, 0.09, 0.42, Vector3.ZERO, 2, v, v.lightened(0.15), true)
		b.disc(Vector3(cx, top - 0.85, 0.012), Vector3.BACK, 0.13, 10, ink, ink.lightened(0.1))
		b.flutter = 0.0
	b.cover = 1.0
