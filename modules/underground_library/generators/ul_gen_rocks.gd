class_name ULGenRocks
extends RefCounted
## Natural cave rock: stalagmites, stalactites, columns, boulders, walls, arches, flowstone.
## Biome-aware: limestone (stone), slate (crystal), mossy (fungal), wet (lake), basalt (lava),
## ice (glass surface in the ice biome), sandstone (ruins), earth (mine), obsidian (abyss).


static func register(r: Callable) -> void:
	r.call(&"stalagmite", "rock", ULGenRocks.stalagmite, 4, [12.0, 30.0], &"floor", &"stone", 2.0)
	r.call(&"stalactite", "rock", ULGenRocks.stalactite, 4, [12.0, 30.0], &"ceiling", &"stone", 2.0)
	r.call(&"cave_column", "rock", ULGenRocks.column, 3, [18.0, 40.0], &"floor", &"stone", 4.5)
	r.call(&"boulder", "rock", ULGenRocks.boulder, 4, [15.0, 35.0], &"floor", &"stone", 1.4)
	r.call(&"rock_cluster", "rock", ULGenRocks.rock_cluster, 3, [12.0, 30.0], &"floor", &"stone", 1.0)
	r.call(&"rubble", "rock", ULGenRocks.rubble, 3, [8.0, 18.0], &"floor", &"stone", 0.3)
	r.call(&"cave_wall", "rock", ULGenRocks.cave_wall, 4, [25.0, 55.0], &"floor", &"stone", 3.4)
	r.call(&"cave_arch", "rock", ULGenRocks.cave_arch, 2, [25.0, 55.0], &"floor", &"stone", 3.6)
	r.call(&"flowstone_pools", "rock", ULGenRocks.flowstone, 2, [15.0, 35.0], &"floor", &"lake", 0.9)
	r.call(&"floor_slab", "rock", ULGenRocks.floor_slab, 3, [12.0, 30.0], &"floor", &"stone", 0.2)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


## Rock surface + colours of a biome. Ice rock is glass; lava rock is dark basalt.
static func rock_surface(b: ULMeshBuilder, pal: ULPalette) -> void:
	b.use(&"glass" if pal.name == &"ice" else &"solid")


static func cols(pal: ULPalette) -> Array:
	return [pal.rock_dark, pal.rock, pal.rock_light]


static func stalagmite(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var h: float = [0.6, 1.2, 2.0, 3.0][v % 4] * b.rng.randf_range(0.85, 1.15) * float(o.get("scale", 1.0))
	var r := h * 0.2 + 0.08
	rock_surface(b, pal)
	var prof := func(t: float) -> float: return pow(1.0 - t, 0.9) * (1.0 + 0.35 * exp(-t * 9.0))
	b.spike(Vector3.ZERO, Vector3(b.rng.randf_range(-0.05, 0.05) * h, h, b.rng.randf_range(-0.05, 0.05) * h), r, D(lod, 9, 7, 5), D(lod, 6, 4, 2), cols(pal), 0.16 if lod < 2 else 0.0, 0.3, prof)
	if v >= 2 and lod < 2:
		var off := Vector3(r * 1.3, 0, -r * 0.6)
		b.spike(off, off + Vector3(0.05, h * 0.45, 0.02), r * 0.55, D(lod, 7, 5, 4), D(lod, 4, 3, 2), cols(pal), 0.15, 0.0, prof)
	if lod == 0:
		b.blob(Vector3(0, 0, 0), Vector3(r * 1.5, r * 0.35, r * 1.4), 8, 4, 0.2, 1.2, pal.rock_dark, pal.rock, Basis.IDENTITY, 0.0)
	_biome_trim(b, pal, lod, Vector3.ZERO, r, false)


static func stalactite(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var h: float = [0.7, 1.3, 2.1, 3.0][v % 4] * b.rng.randf_range(0.85, 1.15) * float(o.get("scale", 1.0))
	var r := h * 0.17 + 0.07
	rock_surface(b, pal)
	var prof := func(t: float) -> float: return pow(1.0 - t, 1.2) * (1.0 + 0.25 * exp(-t * 7.0))
	var tip := Vector3(b.rng.randf_range(-0.04, 0.04) * h, -h, 0)
	b.spike(Vector3.ZERO, tip, r, D(lod, 8, 6, 5), D(lod, 6, 4, 2), [pal.rock, pal.rock_light, pal.rock_light.lightened(0.15)], 0.14 if lod < 2 else 0.0, 0.2, prof)
	if v % 2 == 1 and lod < 2:
		var off := Vector3(-r * 1.2, 0, r * 0.5)
		b.spike(off, off + Vector3(0, -h * 0.5, 0), r * 0.5, 6, 3, [pal.rock, pal.rock_light], 0.12, 0.0, prof)
	if pal.name in [&"stone", &"lake", &"mine", &"ruins"]:
		b.emitter(&"drip", tip + Vector3(0, -0.05, 0), Vector3(0.02, 0.0, 0.02))
	if pal.name == &"crystal" and lod < 2:
		b.use(&"glass")
		b.glow = 0.7
		b.prism(tip * 0.6, Vector3(0.3, -1, 0.1), r * 0.4, h * 0.35, 5, pal.accent, pal.glow)
		b.glow = 0.0


## Natural column (stalagnate): floor to ceiling, hourglass profile. opts.height (default 4.5).
static func column(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var h: float = float(o.get("height", 4.5))
	var r: float = [0.45, 0.65, 0.9][v % 3] * b.rng.randf_range(0.9, 1.1)
	rock_surface(b, pal)
	var prof := func(t: float) -> float: return 0.42 + 0.75 * pow(absf(t - 0.52) * 2.0, 1.6) + 0.18 * sin(t * 19.0) * (1.0 - absf(t - 0.5))
	b.spike(Vector3.ZERO, Vector3(0, h, 0), r, D(lod, 10, 8, 6), D(lod, 9, 6, 3), [pal.rock_dark, pal.rock, pal.rock_light, pal.rock], 0.18 if lod < 2 else 0.05, 0.6, prof)
	if lod == 0:
		b.blob(Vector3.ZERO, Vector3(r * 1.6, r * 0.4, r * 1.6), 9, 4, 0.22, 1.0, pal.rock_dark, pal.rock, Basis.IDENTITY, 0.0)
	_biome_trim(b, pal, lod, Vector3.ZERO, r, true)


static func boulder(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var s: float = [0.6, 0.9, 1.3, 1.8][v % 4] * float(o.get("scale", 1.0))
	var radii := Vector3(1.0, 0.72, 0.88) * s
	rock_surface(b, pal)
	b.blob(Vector3(0, radii.y * 0.62, 0), radii, D(lod, 12, 9, 6), D(lod, 8, 6, 4), 0.2, 0.8, pal.rock_dark, pal.rock_light, Basis(Vector3.UP, b.rng.randf() * TAU), 0.0)
	_biome_trim(b, pal, lod, Vector3.ZERO, s, false)


static func rock_cluster(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	rock_surface(b, pal)
	var n := 3 + v
	for i in n:
		var s := b.rng.randf_range(0.25, 0.6) * (1.3 if i == 0 else 1.0)
		var a := b.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else b.rng.randf_range(0.4, 0.8))
		var radii := Vector3(1.0, b.rng.randf_range(0.55, 0.9), 0.85) * s
		b.blob(p + Vector3(0, radii.y * 0.6, 0), radii, D(lod, 9, 7, 5), D(lod, 6, 5, 3), 0.18, 1.1, pal.rock_dark, pal.rock_light, Basis(Vector3.UP, a), 0.0)


static func rubble(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	rock_surface(b, pal)
	var n := D(lod, 9, 6, 4) + v * 2
	for i in n:
		var s := b.rng.randf_range(0.06, 0.18)
		var p := Vector3(b.rng.randf_range(-0.6, 0.6), 0, b.rng.randf_range(-0.6, 0.6))
		b.blob(p + Vector3(0, s * 0.4, 0), Vector3(s, s * 0.7, s * 0.9), 6, 4 if lod == 0 else 3, 0.2, 2.0, pal.rock_dark, pal.rock_light, Basis(Vector3.UP, b.rng.randf() * TAU), 0.0)


## Wall segment for assembling chambers: ~4 m wide (x), 3.4 m high, faces +Z (into the room).
static func cave_wall(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var w: float = float(o.get("width", 4.0))
	var h: float = float(o.get("height", 3.4)) * [1.0, 0.8, 1.15, 0.65][v % 4]
	rock_surface(b, pal)
	var n := D(lod, 5, 4, 3)
	for i in n:
		var t := (float(i) + 0.5) / n
		var x := lerpf(-w * 0.5, w * 0.5, t)
		var hh := h * b.rng.randf_range(0.75, 1.05)
		var radii := Vector3(w / n * 0.85, hh * 0.55, b.rng.randf_range(0.6, 0.9))
		b.blob(Vector3(x, hh * 0.5, -radii.z * 0.3), radii, D(lod, 10, 8, 6), D(lod, 8, 6, 4), 0.22, 0.7, pal.rock_dark, pal.rock_light, Basis(Vector3.FORWARD, b.rng.randf_range(-0.15, 0.15)), 0.0)
	if lod < 2:
		for i in 3:
			var x := b.rng.randf_range(-w * 0.4, w * 0.4)
			b.blob(Vector3(x, 0.15, 0.35), Vector3(0.35, 0.25, 0.3), 7, 4, 0.2, 1.5, pal.rock_dark, pal.rock, Basis.IDENTITY, 0.0)
	_biome_trim(b, pal, lod, Vector3(0, 0, 0.4), w * 0.3, false)


## Natural rock arch (tunnel mouth / passage): opening width ~3 m, height ~3 m, along X.
static func cave_arch(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var w := 3.0 + v * 0.8
	var h := 3.0 + v * 0.5
	rock_surface(b, pal)
	var n := D(lod, 11, 8, 6)
	for i in n:
		var t := float(i) / (n - 1)
		var a := PI * (1.0 - t)
		var p := Vector3(cos(a) * (w * 0.5 + 0.5), sin(a) * h, 0)
		var s := 0.75 + 0.35 * (1.0 - sin(a)) + b.rng.randf_range(-0.08, 0.08)
		b.blob(p + Vector3(0, s * 0.3 if i in [0, n - 1] else 0.0, 0), Vector3(s, s * 0.9, s * 1.1), D(lod, 9, 7, 5), D(lod, 7, 5, 4), 0.2, 0.9, pal.rock_dark, pal.rock_light, Basis(Vector3.FORWARD, a), 0.0)


## Terraced rimstone pools with still water (signature of wet limestone caves).
static func flowstone(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var tiers := 3 + v
	var sides := D(lod, 16, 11, 8)
	for i in tiers:
		var r := 1.6 - i * 0.32
		var y := i * 0.22
		var c := Vector3(i * 0.18, 0, -i * 0.12)
		b.use(&"solid")
		b.spike(c, c + Vector3(0, y + 0.22, 0), r, sides, 2, [pal.rock_dark, pal.rock_light], 0.12, 0.0, func(t: float) -> float: return 1.0 - t * 0.08)
		b.use(&"water")
		b.glow = 0.25 if pal.name in [&"lake", &"crystal", &"fungal", &"abyss"] else 0.0
		b.disc(c + Vector3(0, y + 0.215, 0), r * 0.82, sides, pal.water)
		b.glow = 0.0


static func floor_slab(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	rock_surface(b, pal)
	var s := 1.0 + v * 0.4
	b.blob(Vector3(0, 0.06, 0), Vector3(1.6, 0.14, 1.2) * s, D(lod, 12, 8, 6), D(lod, 5, 4, 3), 0.15, 0.6, pal.floor_col.darkened(0.2), pal.floor_alt, Basis(Vector3.UP, b.rng.randf() * TAU), 0.0)


## Biome dressing on rock: crystals (crystal), glowing moss (fungal), glowing cracks (lava),
## frost (ice), violet veins (abyss).
static func _biome_trim(b: ULMeshBuilder, pal: ULPalette, lod: int, at: Vector3, r: float, tall: bool) -> void:
	if lod >= 2:
		return
	match pal.name:
		&"crystal":
			b.use(&"glass")
			b.glow = 0.75
			for i in 3:
				var a := b.rng.randf() * TAU
				var p := at + Vector3(cos(a), 0, sin(a)) * r * 1.1
				b.prism(p, Vector3(cos(a) * 0.5, 1, sin(a) * 0.5), r * 0.16, r * b.rng.randf_range(0.6, 1.1), 5, pal.accent if i % 2 == 0 else pal.accent2, pal.glow)
			b.glow = 0.0
		&"fungal":
			b.use(&"foliage")
			b.glow = 0.6
			for i in 4:
				var a := b.rng.randf() * TAU
				var p := at + Vector3(cos(a), 0.02, sin(a)) * r * b.rng.randf_range(0.9, 1.3)
				b.blob(p, Vector3(0.12, 0.05, 0.1) * (1.0 + r * 0.3), 6, 3, 0.1, 2.0, pal.plant, pal.plant_glow, Basis.IDENTITY, 0.0)
			b.glow = 0.0
		&"lava":
			b.use(&"lava")
			for i in 2:
				var a := b.rng.randf() * TAU
				var p0 := at + Vector3(cos(a), 0.0, sin(a)) * r * 0.9
				var p1 := p0 + Vector3(cos(a + 0.6), 0.0, sin(a + 0.6)) * r * 0.9
				b.tube(PackedVector3Array([p0 + Vector3(0, 0.02, 0), (p0 + p1) * 0.5 + Vector3(0, 0.04, 0), p1 + Vector3(0, 0.02, 0)]), [0.05, 0.06, 0.03], [pal.glow], 4)
		&"abyss":
			b.use(&"solid")
			b.glow = 0.9
			var a := b.rng.randf() * TAU
			var p0 := at + Vector3(cos(a), 0.05, sin(a)) * r * 0.9
			b.tube(PackedVector3Array([p0, p0 + Vector3(0, (1.5 if tall else 0.5) * r, 0) + Vector3(cos(a), 0, sin(a)) * 0.05]), [0.025, 0.015], [pal.glow], 4)
			b.glow = 0.0
		&"ice":
			b.use(&"solid")
			for i in 3:
				var a := b.rng.randf() * TAU
				var p := at + Vector3(cos(a), 0, sin(a)) * r * 1.2
				b.blob(p, Vector3(0.3, 0.12, 0.25) * maxf(r, 0.5), 7, 3, 0.15, 1.5, pal.floor_col, pal.floor_alt, Basis.IDENTITY, 0.0)
	b.use(&"solid")
