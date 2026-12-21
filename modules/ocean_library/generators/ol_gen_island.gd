class_name OLGenIsland
extends RefCounted
## Islands, coast and seabed: four island types (tropical, rocky, atoll, volcanic) whose land
## and underwater slope are one heightfield (origin = water level), plus sea stacks, rock arches,
## beach rocks, reef rocks, tide pools, driftwood and sand-ripple seabed patches.
## OLGenIsland.height() is public: the same function bakes the ocean depth map (OLOcean) and finds
## spots for palms (land_points), so water colour, foam and props always match the terrain.

const TYPES := ["tropical", "rocky", "atoll", "volcanic"]
const PROFILES := [
	[[0.0, 7.0], [0.35, 5.0], [0.62, 2.4], [0.8, 0.9], [0.95, 0.15], [1.05, -0.6], [1.25, -3.0], [1.6, -12.0], [2.0, -24.0]],
	[[0.0, 12.0], [0.5, 10.0], [0.76, 7.0], [0.86, 1.2], [0.93, 0.2], [1.0, -1.5], [1.2, -8.0], [1.6, -20.0], [2.0, -30.0]],
	[[0.0, -2.2], [0.5, -1.9], [0.64, 0.15], [0.76, 1.5], [0.88, 0.6], [0.97, 0.0], [1.08, -1.5], [1.3, -8.0], [1.7, -25.0], [2.0, -34.0]],
	[[0.0, 11.0], [0.12, 16.0], [0.3, 12.0], [0.6, 5.0], [0.82, 1.0], [0.95, 0.1], [1.05, -1.2], [1.3, -6.0], [1.7, -22.0], [2.0, -34.0]],
]
const EXTENT := 1.7   ## mesh reaches radius * EXTENT

static var _noises := {}


static func register(r: Callable) -> void:
	r.call(&"island", "terrain", OLGenIsland.island, 4, [90.0, 180.0], &"waterline", &"tropical", 8.0)
	r.call(&"sea_stack", "rock", OLGenIsland.sea_stack, 3, [40.0, 90.0], &"waterline", &"temperate", 9.0)
	r.call(&"rock_arch", "rock", OLGenIsland.rock_arch, 2, [40.0, 90.0], &"waterline", &"temperate", 7.0)
	r.call(&"beach_rocks", "rock", OLGenIsland.beach_rocks, 3, [18.0, 40.0], &"ground", &"tropical", 0.8)
	r.call(&"reef_rock", "rock", OLGenIsland.reef_rock, 3, [18.0, 40.0], &"ground", &"tropical", 1.5)
	r.call(&"tide_pool", "rock", OLGenIsland.tide_pool, 2, [15.0, 32.0], &"ground", &"temperate", 0.4)
	r.call(&"driftwood", "shore", OLGenIsland.driftwood, 3, [12.0, 28.0], &"ground", &"temperate", 0.4)
	r.call(&"sand_ripples", "terrain", OLGenIsland.sand_ripples, 2, [25.0, 55.0], &"ground", &"tropical", 0.2)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


static func _noise(seed_value: int) -> FastNoiseLite:
	if not _noises.has(seed_value):
		var n := FastNoiseLite.new()
		n.seed = seed_value
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 1.0
		_noises[seed_value] = n
	return _noises[seed_value]


## Island terrain height (m, relative to the water level) at local (x, z).
## kind: 0 tropical, 1 rocky, 2 atoll, 3 volcanic. Pure function of its arguments.
static func height(x: float, z: float, kind: int, radius: float, seed_value := 0) -> float:
	var n := _noise(seed_value + kind * 7919)
	var a := atan2(z, x)
	var rr := sqrt(x * x + z * z)
	var k := 1.0 + 0.16 * n.get_noise_2d(cos(a) * 1.3, sin(a) * 1.3) + 0.06 * n.get_noise_2d(cos(a) * 4.0 + 9.0, sin(a) * 4.0)
	var t := rr / (radius * k)
	var prof: Array = PROFILES[clampi(kind, 0, 3)]
	var h: float = prof[prof.size() - 1][1]
	for i in prof.size() - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		if t <= p1[0]:
			var u := smoothstep(0.0, 1.0, (t - p0[0]) / (p1[0] - p0[0]))
			h = lerpf(p0[1], p1[1], u)
			break
	# hills and gullies on land, gentle dunes under water
	var hn := n.get_noise_2d(x * 0.06, z * 0.06) * 0.7 + n.get_noise_2d(x * 0.17 + 40.0, z * 0.17) * 0.3
	if h > 0.8:
		h += hn * minf(h * 0.18, 2.2)
	elif h < -1.0:
		h += hn * 0.6
	return h


## Seabed depth below the water level for an island placed at `origin` (for OLOcean depth maps).
static func depth(x: float, z: float, origin: Vector3, kind: int, radius: float, seed_value := 0) -> float:
	return -(height(x - origin.x, z - origin.z, kind, radius, seed_value) + origin.y)


## Deterministic land spots with heights in [min_h, max_h] and gentle slope (palms, huts, props).
## seed_value is the island's shape seed (as passed to height / the "seed" option);
## pick_seed draws a different set of spots on the same island.
static func land_points(kind: int, radius: float, seed_value: int, count: int, min_h := 0.5, max_h := 6.0, max_slope := 0.45, pick_seed := 0) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, radius, seed_value, pick_seed, "pts"])
	var out := PackedVector3Array()
	var tries := 0
	while out.size() < count and tries < count * 40:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius * 1.05
		var x := cos(a) * r
		var z := sin(a) * r
		var h := height(x, z, kind, radius, seed_value)
		if h < min_h or h > max_h:
			continue
		var s := absf(height(x + 0.5, z, kind, radius, seed_value) - h) + absf(height(x, z + 0.5, kind, radius, seed_value) - h)
		if s * 2.0 > max_slope:
			continue
		out.append(Vector3(x, h, z))
	return out


static func terrain_color(pal: OLPalette, h: float, slope: float, kind: int, nz: float) -> Color:
	var c: Color
	if h < -4.0:
		c = pal.seabed.darkened(clampf((-h - 4.0) * 0.03, 0.0, 0.45))
	elif h < -0.4:
		c = pal.seabed.lerp(pal.sand_wet, smoothstep(-4.0, -0.4, h))
	elif h < 0.3:
		c = pal.sand_wet.lerp(pal.sand, smoothstep(-0.4, 0.3, h))
	elif h < 1.1:
		c = pal.sand
	else:
		# stylised patches: meadow / jungle with a narrow transition, lighter hill tops
		var g := pal.grass.lerp(pal.jungle, smoothstep(-0.05, 0.08, nz))
		g = g.lightened(clampf((h - 4.0) * 0.04, 0.0, 0.12))
		c = pal.sand.lerp(g, smoothstep(1.0, 1.5, h))
	if slope > 0.75 and h > -2.0:
		c = c.lerp(pal.rock.lerp(pal.rock_dark, clampf(nz + 0.5, 0.0, 1.0)), smoothstep(0.75, 1.3, slope))
	if kind == 3 and h > 9.0:
		c = c.lerp(pal.rock_dark, smoothstep(9.0, 12.0, h))
	return c


## Island terrain. opts: radius (m, default 28), seed (shape), kind override.
static func island(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var radius: float = float(o.get("radius", 28.0))
	var sd: int = int(o.get("seed", 0))
	var kind: int = int(o.get("kind", v))
	var size := radius * EXTENT * 2.0
	var step: float = [1.6, 3.2, 6.4][clampi(lod, 0, 2)] * maxf(1.0, radius / 28.0)
	var res := maxi(8, int(size / step))
	var n := _noise(sd + 31)
	b.shade = 0.02
	b.use(&"solid")
	var hf := func(x: float, z: float) -> float: return height(x, z, kind, radius, sd)
	var cf := func(x: float, z: float, y: float) -> Color:
		var s := absf(height(x + 0.8, z, kind, radius, sd) - y) + absf(height(x, z + 0.8, kind, radius, sd) - y)
		return terrain_color(pal, y, s, kind, n.get_noise_2d(x * 0.08, z * 0.08))
	b.grid(Vector3.ZERO, Vector2(size, size), Vector2i(res, res), hf, cf)
	if kind == 3 and lod < 2:
		# glowing crater lake of the volcano
		b.glow = 0.8
		b.disc(Vector3(0, height(0, 0, kind, radius, sd) + 0.25, 0), radius * 0.09, 12, pal.glow, pal.glow2)
		b.glow = 0.0
		b.emitter(&"ember", Vector3(0, height(0, 0, kind, radius, sd) + 1.0, 0), Vector3(1.5, 0.5, 1.5))
		b.light(Vector3(0, height(0, 0, kind, radius, sd) + 2.0, 0), pal.glow, 1.6, 10.0, 2)
	b.shade = 0.07


## Tall wave-cut rock pillar standing in the water (origin at the waterline, base at -4 m).
static func sea_stack(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 6.0 + v * 3.0
	var r := 1.8 + v * 0.5
	b.use(&"solid")
	var prof := func(t: float) -> float: return 1.05 - 0.35 * t + 0.12 * sin(t * 11.0) - 0.25 * pow(t, 6.0)
	b.spike(Vector3(0, -4.0, 0), Vector3(b.rng.randf_range(-0.5, 0.5), h, b.rng.randf_range(-0.5, 0.5)), r, D(lod, 11, 8, 6), D(lod, 10, 6, 3), [pal.rock_dark, pal.rock, pal.rock_light, pal.rock], 0.22, 0.5, prof)
	# grassy cap and nesting ledge
	if lod < 2:
		b.use(&"foliage")
		b.anim = Vector2(0.15, 0)
		b.blob(Vector3(0, h - 0.1, 0) + Vector3(b.rng.randf_range(-0.3, 0.3), 0, 0), Vector3(r * 0.7, 0.35, r * 0.65), 9, 4, 0.2, 1.2, pal.grass.darkened(0.2), pal.grass)
		b.anim = Vector2.ZERO
		b.use(&"solid")
		b.blob(Vector3(0, -0.2, 0), Vector3(r * 1.6, 0.5, r * 1.5), D(lod, 10, 8, 6), 4, 0.25, 1.0, pal.rock_dark, pal.rock, Basis.IDENTITY)
	if lod == 0:
		b.emitter(&"spray", Vector3(0, 0.2, 0), Vector3(r, 0.1, r))


## Natural sea arch (opening along X, ~6 m wide), origin at the waterline.
static func rock_arch(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var w := 5.0 + v * 1.5
	var h := 5.5 + v * 1.0
	b.use(&"solid")
	var n := D(lod, 13, 9, 6)
	for i in n:
		var t := float(i) / (n - 1)
		var a := PI * (1.0 - t)
		var p := Vector3(cos(a) * (w * 0.5 + 1.0), sin(a) * h, 0)
		var s := 1.4 + 0.8 * (1.0 - sin(a)) + b.rng.randf_range(-0.1, 0.1)
		if i == 0 or i == n - 1:
			p.y = -1.5
			s *= 1.4
		b.blob(p, Vector3(s, s * 1.1, s * 1.2), D(lod, 9, 7, 5), D(lod, 7, 5, 4), 0.22, 0.8, pal.rock_dark, pal.rock_light, Basis(Vector3.FORWARD, a))
	if lod < 2:
		b.use(&"foliage")
		b.anim = Vector2(0.15, 0)
		b.blob(Vector3(0, h + 1.1, 0), Vector3(w * 0.45, 0.4, 1.3), 10, 4, 0.2, 1.2, pal.grass.darkened(0.2), pal.grass)
		b.anim = Vector2.ZERO


static func beach_rocks(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var cnt := 3 + v * 2
	for i in cnt:
		var a := b.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else b.rng.randf_range(0.5, 1.4))
		var s := b.rng.randf_range(0.25, 0.7) * (1.4 if i == 0 else 1.0)
		var radii := Vector3(1.0, b.rng.randf_range(0.5, 0.8), 0.85) * s
		b.blob(p + Vector3(0, radii.y * 0.5, 0), radii, D(lod, 9, 7, 5), D(lod, 6, 5, 3), 0.2, 1.3, pal.rock_dark, pal.rock_light, Basis(Vector3.UP, a), 0.0)


## Underwater boulder with barnacles, sponges and seaweed tufts.
static func reef_rock(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var s := 1.0 + v * 0.5
	b.use(&"solid")
	b.blob(Vector3(0, s * 0.55, 0), Vector3(1.3, 0.85, 1.1) * s, D(lod, 12, 9, 6), D(lod, 8, 6, 4), 0.25, 0.9, pal.rock_dark, pal.rock, Basis(Vector3.UP, b.rng.randf() * TAU), 0.0)
	if lod < 2:
		for i in D(lod, 9, 4, 0):
			var a := b.rng.randf() * TAU
			var e := b.rng.randf_range(0.2, 1.2)
			var p := Vector3(cos(a) * cos(e) * 1.25 * s, 0.55 * s + sin(e) * 0.8 * s, sin(a) * cos(e) * 1.05 * s)
			b.blob(p, Vector3.ONE * b.rng.randf_range(0.06, 0.12) * s, 5, 3, 0.0, 1.0, pal.rock_light, pal.coral2.lerp(pal.rock_light, 0.6))
		b.use(&"foliage")
		for i in D(lod, 5, 3, 0):
			var a := b.rng.randf() * TAU
			var base := Vector3(cos(a) * 0.9 * s, 0.9 * s + b.rng.randf_range(0, 0.4) * s, sin(a) * 0.8 * s)
			OLGenFlora.blades(b, base, 5, 0.5 * s, 0.05, pal.plant, pal.plant2, b.rng.randf() * TAU)
		b.use(&"solid")


## Rock pool left by the tide, with a starfish and a shell.
static func tide_pool(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var r := 1.2 + v * 0.6
	var sides := D(lod, 16, 11, 8)
	b.use(&"solid")
	for i in sides:
		var a0 := TAU * i / sides
		var p := Vector3(cos(a0), 0, sin(a0)) * r * b.rng.randf_range(0.95, 1.15)
		var s := b.rng.randf_range(0.25, 0.45)
		b.blob(p + Vector3(0, s * 0.35, 0), Vector3(s * 1.4, s * 0.7, s), 7, 4, 0.2, 1.4, pal.rock_dark, pal.rock_light, Basis(Vector3.UP, a0), 0.0)
	b.disc(Vector3(0, 0.03, 0), r, sides, pal.sand_wet.darkened(0.2), pal.rock)
	b.use(&"glass")
	b.disc(Vector3(0, 0.16, 0), r * 0.98, sides, pal.water_shallow.lerp(pal.water_deep, 0.4), pal.water_shallow)
	if lod < 2:
		OLGenReef.starfish(b, pal, lod + 1, v, {"at": Vector3(r * 0.3, 0.05, 0.1), "scale": 0.7})
		b.use(&"solid")


static func driftwood(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var l := 2.0 + v * 0.8
	var a := b.rng.randf() * TAU
	var d := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-d.z, 0, d.x)
	var pts := PackedVector3Array([-d * l * 0.5 + Vector3(0, 0.12, 0), -d * l * 0.1 + side * 0.15 + Vector3(0, 0.15, 0), d * l * 0.3 + Vector3(0, 0.12, 0), d * l * 0.5 + side * -0.1 + Vector3(0, 0.08, 0)])
	var bleached := pal.wood.lerp(Color(0.86, 0.84, 0.80), 0.55)
	b.tube(pts, [0.14, 0.13, 0.1, 0.05], [bleached.darkened(0.1), bleached], D(lod, 7, 5, 4))
	if lod < 2:
		b.tube(PackedVector3Array([pts[1], pts[1] + side * 0.6 + d * 0.2 + Vector3(0, 0.35, 0)]), [0.06, 0.02], [bleached], 4, false, true)
		b.tube(PackedVector3Array([-d * l * 0.5 + Vector3(0, 0.12, 0), -d * l * 0.62 + side * 0.3 + Vector3(0, 0.2, 0)]), [0.08, 0.03], [bleached], 4, false, true)


## Seabed patch with sand ripples (20 m square), place it on the sea floor.
static func sand_ripples(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var size: float = float(o.get("size", 20.0))
	var res := D(lod, 32, 16, 8)
	b.shade = 0.0
	var amp := 0.06 + v * 0.04
	var hf := func(x: float, z: float) -> float:
		var edge := smoothstep(size * 0.5, size * 0.38, maxf(absf(x), absf(z)))
		return (sin(x * 1.6 + sin(z * 0.4) * 1.5) * amp + 0.08) * edge
	var cf := func(x: float, z: float, y: float) -> Color: return pal.seabed.lerp(pal.sand, clampf(y * 4.0, 0.0, 0.6))
	b.grid(Vector3.ZERO, Vector2(size, size), Vector2i(res, res), hf, cf)
	b.shade = 0.07
