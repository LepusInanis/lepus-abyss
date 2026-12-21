class_name OLGenHarbor
extends RefCounted
## Harbour and coast structures: piers on piles, lighthouses (with a separate rotating beam),
## a cargo crane, a boathouse, a warehouse, a stilt fishing hut, buoys, bollards, crates,
## barrels, a net drying rack, a breakwater and lamp posts.
## Over-water pieces use anchor "waterline" (origin on the water surface, piles go down to -6 m);
## land pieces use "ground". Pier modules are PIER_LEN long along Z and snap end to end.

const PIER_LEN := 4.0
const PIER_W := 2.6
const DECK_Y := 1.3   ## pier deck height above the water level


static func register(r: Callable) -> void:
	r.call(&"pier", "harbor", OLGenHarbor.pier, 3, [40.0, 90.0], &"waterline", &"temperate", DECK_Y)
	r.call(&"lighthouse", "harbor", OLGenHarbor.lighthouse, 3, [90.0, 200.0], &"ground", &"temperate", 16.0)
	r.call(&"lighthouse_beam", "fx", OLGenHarbor.lighthouse_beam, 1, [], &"ground", &"temperate", 0.0)
	r.call(&"harbor_crane", "harbor", OLGenHarbor.harbor_crane, 2, [50.0, 110.0], &"ground", &"temperate", 7.0)
	r.call(&"boathouse", "harbor", OLGenHarbor.boathouse, 2, [55.0, 120.0], &"waterline", &"temperate", 5.0)
	r.call(&"warehouse", "harbor", OLGenHarbor.warehouse, 2, [60.0, 130.0], &"ground", &"temperate", 5.5)
	r.call(&"stilt_hut", "harbor", OLGenHarbor.stilt_hut, 2, [50.0, 110.0], &"waterline", &"tropical", 5.5)
	r.call(&"buoy", "harbor", OLGenHarbor.buoy, 3, [30.0, 70.0], &"waterline", &"temperate", 1.6)
	r.call(&"bollard", "harbor", OLGenHarbor.bollard, 2, [12.0, 28.0], &"ground", &"temperate", 0.5)
	r.call(&"crate_stack", "harbor", OLGenHarbor.crate_stack, 3, [20.0, 45.0], &"ground", &"temperate", 1.4)
	r.call(&"barrels", "harbor", OLGenHarbor.barrels, 3, [18.0, 40.0], &"ground", &"temperate", 1.0)
	r.call(&"net_rack", "harbor", OLGenHarbor.net_rack, 2, [22.0, 50.0], &"ground", &"temperate", 2.0)
	r.call(&"breakwater", "harbor", OLGenHarbor.breakwater, 2, [45.0, 100.0], &"waterline", &"temperate", 1.6)
	r.call(&"lamp_post", "harbor", OLGenHarbor.lamp_post, 2, [30.0, 70.0], &"ground", &"temperate", 3.0)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


## Square piles from the seabed to the deck, with a green algae band at the waterline.
static func piles(b: OLMeshBuilder, pal: OLPalette, lod: int, xs: Array, zs: Array, top: float, bottom := -6.0, r := 0.16) -> void:
	for x: float in xs:
		for z: float in zs:
			var sides := D(lod, 6, 5, 4)
			b.cylinder(Vector3(x, bottom, z), Vector3(x, -0.4, z), r, r, sides, pal.wood_dark.lerp(pal.seabed, 0.3), pal.plant.darkened(0.3), false)
			b.cylinder(Vector3(x, -0.4, z), Vector3(x, 0.3, z), r * 1.04, r * 1.04, sides, pal.plant.darkened(0.3), pal.wood_dark, false)
			b.cylinder(Vector3(x, 0.3, z), Vector3(x, top, z), r, r * 0.95, sides, pal.wood_dark, pal.wood, true)


## Pier module: v0 plain, v1 with rope railing and bollards, v2 end platform with a lamp and ladder.
static func pier(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var L := PIER_LEN
	var W := PIER_W * (1.6 if v == 2 else 1.0)
	piles(b, pal, lod, [-W * 0.42, W * 0.42], [-L * 0.4, L * 0.4] if v != 2 else [-L * 0.4, 0.0, L * 0.4], DECK_Y - 0.12)
	# stringers and deck planks
	for x: float in [-W * 0.42, W * 0.42]:
		b.box(Vector3(x, DECK_Y - 0.2, 0), Vector3(0.18, 0.2, L), pal.wood_dark)
	var planks := D(lod, 10, 5, 1)
	var pl := L / planks
	for i in planks:
		var c := pal.wood.lightened(0.1).lerp(pal.wood, float((i * 7) % 3) / 3.0)
		b.box(Vector3(0, DECK_Y, -L * 0.5 + pl * (i + 0.5)), Vector3(W, 0.08, pl * 0.94), c, Basis.IDENTITY, c.lightened(0.05))
	if v == 1 and lod < 2:
		for sgn: float in [-1.0, 1.0]:
			for z: float in [-L * 0.45, L * 0.05]:
				b.cylinder(Vector3(sgn * W * 0.47, DECK_Y, z), Vector3(sgn * W * 0.47, DECK_Y + 0.95, z), 0.06, 0.05, 5, pal.wood_dark, pal.wood)
			b.tube(PackedVector3Array([Vector3(sgn * W * 0.47, DECK_Y + 0.85, -L * 0.45), Vector3(sgn * W * 0.47, DECK_Y + 0.72, -L * 0.2), Vector3(sgn * W * 0.47, DECK_Y + 0.85, L * 0.05)]), [0.025], [pal.cloth.darkened(0.3)], 3, false, false)
		bollard(b, pal, lod, 0, {"at": Vector3(W * 0.35, DECK_Y + 0.04, L * 0.35)})
	if v == 2:
		lamp_post(b, pal, lod, 0, {"at": Vector3(W * 0.4, DECK_Y + 0.04, -L * 0.4)})
		b.use(&"solid")
		if lod < 2:
			# ladder down to the water
			for sgn: float in [-1.0, 1.0]:
				b.box(Vector3(sgn * 0.25, DECK_Y * 0.5 - 0.6, -L * 0.52), Vector3(0.06, DECK_Y + 1.2, 0.06), pal.wood_dark)
			for i in 4:
				b.box(Vector3(0, DECK_Y - 0.3 - i * 0.4, -L * 0.52), Vector3(0.5, 0.05, 0.06), pal.wood)
			bollard(b, pal, lod, 1, {"at": Vector3(-W * 0.38, DECK_Y + 0.04, -L * 0.38)})


## Lighthouse on a rocky base (origin at its foot). v0 red/white, v1 black/white (Lepus), v2 stone.
static func lighthouse(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var white := Color(0.94, 0.93, 0.9)
	var band: Color = [Color(0.8, 0.2, 0.18), Color(0.1, 0.09, 0.12), pal.rock_light.darkened(0.1)][v % 3]
	var trim: Color = [Color(0.12, 0.12, 0.14), Color(0.55, 0.32, 0.85), Color(0.2, 0.25, 0.22)][v % 3]
	var H := 13.0
	b.use(&"solid")
	b.blob(Vector3(0, 0.0, 0), Vector3(4.0, 1.4, 3.6), D(lod, 12, 9, 6), D(lod, 6, 4, 3), 0.25, 0.8, pal.rock_dark, pal.rock, Basis.IDENTITY, 0.0)
	b.cylinder(Vector3(0, 0.8, 0), Vector3(0, 1.6, 0), 2.6, 2.5, D(lod, 14, 10, 7), pal.rock_light.darkened(0.1), pal.rock_light)
	var bands := 5
	var sides := D(lod, 14, 10, 7)
	for i in bands:
		var y0 := 1.6 + (H - 1.6) * float(i) / bands
		var y1 := 1.6 + (H - 1.6) * float(i + 1) / bands
		var r0 := lerpf(1.7, 1.05, float(i) / bands)
		var r1 := lerpf(1.7, 1.05, float(i + 1) / bands)
		var c: Color = white if i % 2 == 0 or v % 3 == 2 else band
		if v % 3 == 2:
			c = c.lerp(pal.rock_light, 0.6).darkened(0.05 * (i % 2))
		b.cylinder(Vector3(0, y0, 0), Vector3(0, y1, 0), r0, r1, sides, c.darkened(0.05), c, false)
	# door and windows
	b.box(Vector3(0, 2.4, -1.62), Vector3(0.8, 1.5, 0.15), pal.wood_dark)
	if lod < 2:
		b.glow = 0.4
		for i in 3:
			var y := 4.5 + i * 2.6
			var rr := lerpf(1.7, 1.05, (y - 1.6) / (H - 1.6))
			b.box(Vector3(0, y, -rr + 0.02), Vector3(0.35, 0.6, 0.1), pal.glow.darkened(0.4))
		b.glow = 0.0
	# gallery, rail, lantern room, roof
	b.cylinder(Vector3(0, H, 0), Vector3(0, H + 0.25, 0), 1.65, 1.65, sides, trim, trim.lightened(0.1))
	if lod < 2:
		var posts := D(lod, 12, 8, 0)
		for i in posts:
			var a := TAU * i / posts
			b.cylinder(Vector3(cos(a) * 1.55, H + 0.25, sin(a) * 1.55), Vector3(cos(a) * 1.55, H + 1.05, sin(a) * 1.55), 0.035, 0.035, 3, trim, trim, false)
		b.torus(Vector3(0, H + 1.05, 0), 1.55, 0.04, D(lod, 16, 12, 8), 3, trim)
	b.cylinder(Vector3(0, H + 0.25, 0), Vector3(0, H + 0.55, 0), 0.95, 0.95, sides, trim, trim)
	b.use(&"glass")
	b.glow = 0.95
	b.cylinder(Vector3(0, H + 0.55, 0), Vector3(0, H + 1.9, 0), 0.85, 0.85, D(lod, 8, 8, 6), pal.glow.lightened(0.3), pal.glow.lightened(0.3), false)
	b.glow = 0.0
	b.use(&"solid")
	b.spike(Vector3(0, H + 1.9, 0), Vector3(0, H + 3.0, 0), 1.15, D(lod, 8, 8, 6), 2, [trim, trim.lightened(0.15)])
	b.cylinder(Vector3(0, H + 3.0, 0), Vector3(0, H + 3.4, 0), 0.04, 0.02, 3, trim, trim, false)
	b.light(Vector3(0, H + 1.2, 0), pal.glow.lightened(0.3), 2.5, 22.0, 2)


## Rotating light beam for the lighthouse (glow surface, additive). Place at lighthouse height
## (OLGenHarbor.lighthouse_top()) and rotate it around Y in game code; it is a separate mesh so
## the rotation is a single transform update.
static func lighthouse_beam(b: OLMeshBuilder, pal: OLPalette, _lod: int, _v: int, o: Dictionary) -> void:
	var length: float = float(o.get("length", 26.0))
	b.use(&"glow")
	var col := pal.glow.lightened(0.4).lerp(Color(1, 1, 0.9), 0.3) * Color(0.55, 0.55, 0.55)
	for sgn: float in [-1.0, 1.0]:
		var sides := 6
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var tip := Vector3(sgn * length, 0, 0)
			var r := length * 0.09
			var p0 := tip + Vector3(0, cos(a0) * r, sin(a0) * r)
			var p1 := tip + Vector3(0, cos(a1) * r, sin(a1) * r)
			b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(0.2, clampf(absf(p.x) / length, 0.0, 1.0))
			b.tri(Vector3(sgn * 0.5, 0, 0), p0, p1, col)
	b.anim_fn = Callable()


static func lighthouse_top() -> float:
	return 13.0 + 1.2


static func harbor_crane(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	b.box(Vector3(0, 0.25, 0), Vector3(2.0, 0.5, 2.0), pal.rock_light.darkened(0.1))
	b.cylinder(Vector3(0, 0.5, 0), Vector3(0, 6.2, 0), 0.28, 0.22, D(lod, 8, 6, 5), pal.wood_dark, pal.wood)
	for sgn: float in [-1.0, 1.0]:
		b.cylinder(Vector3(sgn * 0.9, 0.5, 0.9), Vector3(0, 4.0, 0), 0.08, 0.08, 4, pal.wood_dark, pal.wood_dark)
	var jib := Vector3(0, 0, -5.0).rotated(Vector3.UP, 0.4 + v * 0.8)
	b.cylinder(Vector3(0, 5.5, 0), Vector3(jib.x, 6.6, jib.z), 0.14, 0.1, 5, pal.wood, pal.wood.lightened(0.1))
	b.cylinder(Vector3(0, 6.3, 0), Vector3(jib.x, 6.6, jib.z), 0.04, 0.04, 3, pal.wood_dark, pal.wood_dark, false)
	b.cylinder(Vector3(jib.x, 6.55, jib.z), Vector3(jib.x, 3.2, jib.z), 0.02, 0.02, 3, pal.cloth.darkened(0.3), pal.cloth.darkened(0.3), false)
	b.torus(Vector3(jib.x, 3.1, jib.z), 0.12, 0.03, 6, 3, pal.metal, Basis(Vector3.RIGHT, PI * 0.5))
	b.cylinder(Vector3(0.2, 1.2, 0.5), Vector3(-0.2, 1.2, 0.5), 0.35, 0.35, D(lod, 8, 6, 5), pal.wood, pal.wood)
	if v == 1 and lod < 2:
		# hanging cargo net
		b.use(&"cloth")
		b.blob(Vector3(jib.x, 2.5, jib.z), Vector3(0.6, 0.6, 0.6), 7, 4, 0.15, 2.0, pal.cloth.darkened(0.3), pal.cloth.darkened(0.15))
	b.use(&"solid")


static func _roof(b: OLMeshBuilder, c: Vector3, w: float, d: float, h: float, col: Color, overhang := 0.3) -> void:
	var x := w * 0.5 + overhang
	var z := d * 0.5 + overhang
	var a := c + Vector3(-x, 0, -z)
	var bb := c + Vector3(x, 0, -z)
	var cc := c + Vector3(x, 0, z)
	var dd := c + Vector3(-x, 0, z)
	var r0 := c + Vector3(0, h, -z)
	var r1 := c + Vector3(0, h, z)
	var inside := c + Vector3(0, h * 0.3, 0)
	b.tri_out(a, r0, r1, inside, col)
	b.tri_out(a, r1, dd, inside, col)
	b.tri_out(bb, cc, r1, inside, col.darkened(0.1))
	b.tri_out(bb, r1, r0, inside, col.darkened(0.1))
	b.tri_out(a, bb, r0, inside + Vector3(0, 0, 1), col.darkened(0.2))
	b.tri_out(dd, r1, cc, inside + Vector3(0, 0, -1), col.darkened(0.2))
	# gable walls
	b.tri_out(c + Vector3(-w * 0.5, 0, -d * 0.5), c + Vector3(w * 0.5, 0, -d * 0.5), c + Vector3(0, h * 0.85, -d * 0.5), inside + Vector3(0, 0, 1), col.lerp(Color(0.7, 0.6, 0.45), 0.5))
	b.tri_out(c + Vector3(-w * 0.5, 0, d * 0.5), c + Vector3(w * 0.5, 0, d * 0.5), c + Vector3(0, h * 0.85, d * 0.5), inside + Vector3(0, 0, -1), col.lerp(Color(0.7, 0.6, 0.45), 0.5))


## Boathouse half over the water with an open boat bay.
static func boathouse(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var W := 5.0
	var Dd := 7.0
	piles(b, pal, lod, [-W * 0.45, W * 0.45], [-Dd * 0.45, 0.0, Dd * 0.45], DECK_Y - 0.1)
	for sgn: float in [-1.0, 1.0]:
		b.box(Vector3(sgn * W * 0.35, DECK_Y, 0), Vector3(W * 0.3, 0.1, Dd), pal.wood)
		b.box(Vector3(sgn * W * 0.48, DECK_Y + 1.6, 0), Vector3(0.12, 3.2, Dd), pal.wood.darkened(0.05))
	b.box(Vector3(0, DECK_Y + 1.6, Dd * 0.48), Vector3(W, 3.2, 0.12), pal.wood.darkened(0.08))
	b.box(Vector3(0, DECK_Y + 2.7, -Dd * 0.48), Vector3(W, 1.0, 0.12), pal.wood.darkened(0.08))
	_roof(b, Vector3(0, DECK_Y + 3.2, 0), W, Dd, 1.8, [pal.paint.darkened(0.2), pal.wood_dark, Color(0.12, 0.11, 0.14)][v % 2 * 2])
	if lod < 2:
		b.glow = 0.8
		b.box(Vector3(W * 0.3, DECK_Y + 2.9, -Dd * 0.52), Vector3(0.15, 0.2, 0.15), pal.glow)
		b.glow = 0.0
		b.light(Vector3(W * 0.3, DECK_Y + 2.6, -Dd * 0.7), pal.glow, 0.9, 6.0, 1)
		if v == 1:
			b.xform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.5))
			OLGenBoats.rowboat(b, pal, lod + 1, 0, {})
			b.xform = Transform3D.IDENTITY
	b.use(&"solid")


static func warehouse(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var W := 7.0
	var Dd := 5.0
	b.box(Vector3(0, 0.25, 0), Vector3(W + 0.4, 0.5, Dd + 0.4), pal.rock_light.darkened(0.15))
	var wall: Color = [pal.wood, pal.rock_light, pal.paint.lerp(Color(0.9, 0.88, 0.8), 0.5)][v % 3]
	b.box(Vector3(0, 2.1, 0), Vector3(W, 3.2, Dd), wall, Basis.IDENTITY, wall)
	if lod < 2:
		for i in 4:
			b.box(Vector3(-W * 0.5 + 0.8 + i * 1.8, 2.1, -Dd * 0.5 - 0.03), Vector3(0.14, 3.2, 0.08), wall.darkened(0.2))
		b.box(Vector3(0, 1.6, -Dd * 0.5 - 0.06), Vector3(2.2, 2.2, 0.08), pal.wood_dark)
		b.glow = 0.5
		for x: float in [-2.4, 2.4]:
			b.box(Vector3(x, 2.6, -Dd * 0.5 - 0.06), Vector3(0.7, 0.6, 0.05), pal.glow.darkened(0.3))
		b.glow = 0.0
	_roof(b, Vector3(0, 3.7, 0), W, Dd, 1.8, pal.rock_dark.lerp(pal.paint, 0.35))
	if lod < 2:
		crate_stack(b, pal, lod + 1, 0, {"at": Vector3(W * 0.5 + 0.8, 0.0, -1.0)})
		barrels(b, pal, lod + 1, 1, {"at": Vector3(-W * 0.5 - 0.8, 0.0, -1.5)})
	b.use(&"solid")


## Thatched hut on stilts over shallow water (tropical fishing village).
static func stilt_hut(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var W := 4.0
	piles(b, pal, lod, [-W * 0.4, W * 0.4], [-W * 0.4, W * 0.4], DECK_Y + 0.3, -3.0, 0.13)
	b.box(Vector3(0, DECK_Y + 0.4, 0), Vector3(W + 1.2, 0.12, W + 1.2), pal.wood.lightened(0.05))
	var wall := pal.wood.lerp(pal.sand, 0.35)
	b.box(Vector3(0, DECK_Y + 1.6, 0.3), Vector3(W * 0.85, 2.3, W * 0.7), wall, Basis.IDENTITY, wall)
	b.box(Vector3(0, DECK_Y + 1.3, 0.3 - W * 0.35 - 0.04), Vector3(0.9, 1.7, 0.06), pal.wood_dark)
	# thatched hip roof
	var thatch := pal.sand.lerp(pal.wood, 0.45)
	b.use(&"foliage")
	b.anim = Vector2(0.05, 0)
	# hip roof: four sloped faces from the eaves to the apex, layered in two thatch bands
	var eave := DECK_Y + 2.7
	var apex := Vector3(0, DECK_Y + 4.6, 0.3)
	var hx := W * 0.62
	var hz := W * 0.55
	var corners := [Vector3(-hx, eave, 0.3 - hz), Vector3(hx, eave, 0.3 - hz), Vector3(hx, eave, 0.3 + hz), Vector3(-hx, eave, 0.3 + hz)]
	for i in 4:
		var a0: Vector3 = corners[i]
		var a1: Vector3 = corners[(i + 1) % 4]
		var m0 := a0.lerp(apex, 0.45) + Vector3(0, -0.08, 0)
		var m1 := a1.lerp(apex, 0.45) + Vector3(0, -0.08, 0)
		var shade := 1.0 - 0.07 * i
		var inside := Vector3(0, eave + 0.3, 0.3)
		b.tri_out(a0, a1, m1, inside, thatch.darkened(0.1) * Color(shade, shade, shade), thatch.darkened(0.1), thatch)
		b.tri_out(a0, m1, m0, inside, thatch.darkened(0.1) * Color(shade, shade, shade), thatch, thatch)
		b.tri_out(m0 + Vector3(0, 0.1, 0), m1 + Vector3(0, 0.1, 0), apex, inside, thatch.lightened(0.05) * Color(shade, shade, shade), thatch.lightened(0.05), thatch.lightened(0.15))
	b.anim = Vector2.ZERO
	b.use(&"solid")
	if lod < 2:
		b.glow = 0.8
		b.box(Vector3(W * 0.5, DECK_Y + 1.6, -W * 0.45), Vector3(0.15, 0.22, 0.15), pal.glow)
		b.glow = 0.0
		b.light(Vector3(W * 0.5, DECK_Y + 1.8, -W * 0.6), pal.glow, 0.8, 5.0, 1)
		if v == 1:
			net_rack(b, pal, lod + 1, 0, {"at": Vector3(-W * 0.2, DECK_Y + 0.46, -W * 0.55)})
		b.use(&"solid")


## Navigation buoy: v0 red can, v1 green cone, v2 Lepus black/violet with a light.
static func buoy(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var col: Color = [Color(0.85, 0.2, 0.18), Color(0.2, 0.6, 0.3), Color(0.1, 0.09, 0.12)][v % 3]
	var lc: Color = [Color(1.0, 0.35, 0.3), Color(0.4, 1.0, 0.5), Color(0.65, 0.4, 1.0)][v % 3]
	b.use(&"solid")
	var sides := D(lod, 10, 7, 5)
	b.blob(Vector3(0, -0.15, 0), Vector3(0.55, 0.45, 0.55), sides, 4, 0.0, 1.0, col.darkened(0.5), col)
	b.cylinder(Vector3(0, 0.2, 0), Vector3(0, 0.35, 0), 0.6, 0.6, sides, Color(0.92, 0.92, 0.9), Color(0.92, 0.92, 0.9))
	if v % 3 == 1:
		b.spike(Vector3(0, 0.35, 0), Vector3(0, 1.4, 0), 0.4, sides, 2, [col, col.lightened(0.1)])
	else:
		for i in 3:
			var a := TAU * i / 3.0
			b.cylinder(Vector3(cos(a) * 0.35, 0.35, sin(a) * 0.35), Vector3(cos(a) * 0.08, 1.3, sin(a) * 0.08), 0.04, 0.04, 4, col, col.lightened(0.1))
		b.cylinder(Vector3(0, 1.3, 0), Vector3(0, 1.36, 0), 0.15, 0.15, sides, col, col)
	b.glow = 1.0
	b.blob(Vector3(0, 1.48, 0), Vector3.ONE * 0.1, 6, 4, 0.0, 1.0, lc, lc.lightened(0.3))
	b.glow = 0.0
	if lod < 2:
		b.light(Vector3(0, 1.6, 0), lc, 0.7, 5.0, 0)


static func bollard(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var at: Vector3 = o.get("at", Vector3.ZERO)
	b.use(&"solid")
	var c: Color = [Color(0.18, 0.18, 0.2), pal.wood_dark][v % 2]
	var sides := D(lod, 8, 6, 5)
	b.cylinder(at, at + Vector3(0, 0.4, 0), 0.15, 0.13, sides, c, c.lightened(0.1))
	b.cylinder(at + Vector3(0, 0.4, 0), at + Vector3(0, 0.48, 0), 0.2, 0.2, sides, c, c.lightened(0.15))
	if lod < 2 and v == 0:
		b.torus(at + Vector3(0, 0.22, 0), 0.17, 0.035, 8, 3, pal.cloth.darkened(0.25))


static func crate_stack(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var at: Vector3 = o.get("at", Vector3.ZERO)
	b.use(&"solid")
	var n := 3 + v
	for i in n:
		var s := b.rng.randf_range(0.55, 0.75)
		var p := at + Vector3((i % 2) * 0.75 - 0.35, s * 0.5 + (0.65 if i >= 3 else 0.0), (i / 2 % 2) * 0.7 - 0.35)
		var c := pal.wood.lerp(pal.wood_dark, b.rng.randf() * 0.4)
		var basis := Basis(Vector3.UP, b.rng.randf_range(-0.2, 0.2))
		b.box(p, Vector3.ONE * s, c, basis)
		if lod == 0:
			b.box(p, Vector3(s * 1.02, s * 0.12, s * 1.02), c.darkened(0.25), basis)


static func barrels(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var at: Vector3 = o.get("at", Vector3.ZERO)
	b.use(&"solid")
	var n := 2 + v
	for i in n:
		var a := TAU * i / n
		var p := at + Vector3(cos(a), 0, sin(a)) * (0.0 if n == 1 else 0.45)
		var c := pal.wood.lerp(pal.wood_dark, 0.2)
		var sides := D(lod, 9, 7, 5)
		b.tube(PackedVector3Array([p, p + Vector3(0, 0.45, 0), p + Vector3(0, 0.9, 0)]), [0.3, 0.36, 0.3], [c, c.lightened(0.08), c], sides)
		if lod < 2:
			for y: float in [0.15, 0.75]:
				b.cylinder(p + Vector3(0, y, 0), p + Vector3(0, y + 0.05, 0), 0.335, 0.335, sides, pal.metal, pal.metal, false)


static func net_rack(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var at: Vector3 = o.get("at", Vector3.ZERO)
	b.use(&"solid")
	for x: float in [-1.2, 1.2]:
		b.cylinder(at + Vector3(x, 0, 0), at + Vector3(x, 1.9, 0), 0.05, 0.045, 5, pal.wood_dark, pal.wood)
	b.cylinder(at + Vector3(-1.3, 1.8, 0), at + Vector3(1.3, 1.8, 0), 0.04, 0.04, 4, pal.wood_dark, pal.wood_dark)
	var net := pal.cloth.darkened(0.35).lerp(pal.plant, 0.2)
	OLGenBoats.sail(b, at + Vector3(-1.15, 1.78, 0.02), at + Vector3(1.15, 1.78, 0.02), at + Vector3(1.0, 0.4 + v * 0.2, 0.05), at + Vector3(-1.0, 0.5, 0.05), Vector3(0, -0.15, 0.1), net, net.darkened(0.15), D(lod, 4, 2, 1), 6)
	if lod < 2:
		b.use(&"solid")
		for i in 3:
			b.blob(at + Vector3(-0.8 + i * 0.8, 1.0, 0.08), Vector3.ONE * 0.09, 6, 4, 0.0, 1.0, pal.cloth2.darkened(0.1), pal.cloth2)
	b.use(&"solid")


## Rock breakwater segment (8 m long along Z) with a concrete-like cap.
static func breakwater(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var n := D(lod, 10, 6, 4)
	for i in n:
		var z := -4.0 + 8.0 * (float(i) + 0.5) / n
		for sgn: float in [-1.0, 1.0]:
			var s := b.rng.randf_range(0.9, 1.3)
			b.blob(Vector3(sgn * 1.4, -0.6, z + b.rng.randf_range(-0.3, 0.3)), Vector3(s, s * 0.9, s), D(lod, 7, 6, 5), 4, 0.2, 1.0, pal.rock_dark, pal.rock, Basis(Vector3.UP, b.rng.randf() * TAU))
	b.box(Vector3(0, 0.2, 0), Vector3(2.4, 2.8, 8.0), pal.rock_light.darkened(0.1), Basis.IDENTITY, pal.rock_light)
	if v == 1:
		b.box(Vector3(0, 1.62, 0), Vector3(2.6, 0.06, 8.0), pal.rock_light.lightened(0.05))
	if lod == 0:
		b.emitter(&"spray", Vector3(1.8, 0.3, 0), Vector3(0.6, 0.2, 4.0))


static func lamp_post(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var at: Vector3 = o.get("at", Vector3.ZERO)
	b.use(&"solid")
	var c: Color = [Color(0.15, 0.15, 0.17), pal.wood_dark][v % 2]
	b.cylinder(at, at + Vector3(0, 2.6, 0), 0.07, 0.05, D(lod, 6, 5, 4), c, c.lightened(0.1))
	b.cylinder(at + Vector3(0, 2.55, 0), at + Vector3(0.45, 2.75, 0), 0.03, 0.03, 4, c, c)
	b.cylinder(at + Vector3(0.45, 2.75, 0), at + Vector3(0.45, 2.6, 0), 0.015, 0.015, 3, c, c, false)
	b.use(&"glass")
	b.glow = 0.95
	b.box(at + Vector3(0.45, 2.45, 0), Vector3(0.2, 0.28, 0.2), pal.glow)
	b.glow = 0.0
	b.use(&"solid")
	b.spike(at + Vector3(0.45, 2.6, 0), at + Vector3(0.45, 2.75, 0), 0.18, 4, 1, [c], 0.0, PI * 0.25)
	b.light(at + Vector3(0.45, 2.3, 0), pal.glow, 1.0, 7.0, 1)
