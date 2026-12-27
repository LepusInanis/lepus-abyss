class_name VDMaterials
extends RefCounted
## Shared materials, one set per style (A, B, C): every model of the location uses these few
## materials, so draw calls are bounded by the number of meshes, not by materials.
##   lit      props, buildings, trunks, rocks, creatures      (vd_lit.gdshader)
##   foliage  canopies, bushes, crops                         (vd_foliage.gdshader)
##   grass    MultiMesh grass and flowers (distance fade)      (vd_foliage.gdshader)
##   terrain  ground                                          (vd_terrain.gdshader)
##   water    lake                                            (vd_water.gdshader)
##   fire     flame cards                                     (vd_fire.gdshader)
##   glow     lit + emission for crystals / embers / windows  (vd_lit.gdshader)

const DIR := "res://modules/visual_direction/shaders/"

static var _sets := {}
static var _copies := []   ## [[base, copy, kept_keys]] per-object copies (see copy_of)
static var _zones := []    ## [[base material, zone material, kept keys]]
static var _detail: ImageTexture


static func get_set(style: StringName) -> Dictionary:
	if _sets.has(style):
		return _sets[style]
	if String(style).contains("."):
		return _zone_set(style)
	var s := {}
	s.lit = _mat("vd_lit")
	s.foliage = _mat("vd_foliage")
	s.grass = _mat("vd_foliage")
	s.grass.set_shader_parameter(&"wind_strength", 0.16)
	s.grass.set_shader_parameter(&"ao_strength", 0.85)
	s.trees = _mat("vd_foliage")
	s.trees.set_shader_parameter(&"use_custom_fade", true)
	s.grass.set_shader_parameter(&"use_custom_fade", false)
	s.trees.set_shader_parameter(&"wind_strength", 0.07)
	s.trunks = _mat("vd_lit")
	if style != &"A":
		for material: ShaderMaterial in [s.trunks, s.trees]:
			material.set_shader_parameter(&"grove_strokes", grove_texture())
			material.set_shader_parameter(&"on_tree", true)
	s.trunks.set_shader_parameter(&"use_custom_fade", true)
	s.trunks.set_shader_parameter(&"wind_strength", 0.07)   # branch sway = the leaves' sway
	s.trunks.set_shader_parameter(&"wind_speed", 1.6)
	s.trees.set_shader_parameter(&"flutter", 0.025)
	s.terrain = _mat("vd_terrain")
	s.terrain.set_shader_parameter(&"detail", detail_texture())
	_ground_colors(s.terrain, style)
	s.water = _mat("vd_water")
	s.water.set_shader_parameter(&"detail", detail_texture())
	s.fire = _mat("vd_fire")
	s.fire_small = _mat("vd_fire")
	s.fire_small.set_shader_parameter(&"flame", 0.7)
	s.glow = _mat("vd_lit")
	s.glow.set_shader_parameter(&"wind_strength", 0.0)
	s.glow.set_shader_parameter(&"glow_color", VDStyle.c(style, "abyss_glow"))
	s.ember = _mat("vd_lit")
	s.ember.set_shader_parameter(&"glow_color", VDStyle.c(style, "ember"))
	s.ember.set_shader_parameter(&"glow_strength", 2.2)
	s.window = _mat("vd_lit")
	s.window.set_shader_parameter(&"glow_color", VDStyle.c(style, "window"))
	s.water.set_shader_parameter(&"shallow", VDStyle.c(style, "water_shallow"))
	s.water.set_shader_parameter(&"deep", VDStyle.c(style, "water_deep"))
	s.water.set_shader_parameter(&"foam", VDStyle.c(style, "foam"))
	s.water.set_shader_parameter(&"glow_color", VDStyle.c(style, "abyss"))
	var sh: Dictionary = VDStyle.shape(style)
	s.water.set_shader_parameter(&"glow_amount", 0.35 if sh.abyss else 0.0)
	s.water.set_shader_parameter(&"clarity", 0.55 if style == &"A" else 0.68)
	s.terrain.set_shader_parameter(&"detail_strength", sh.detail)
	if style == &"C":
		s.fire.set_shader_parameter(&"outer", Color(1.0, 0.36, 0.22))
		s.fire_small.set_shader_parameter(&"outer", Color(1.0, 0.36, 0.22))
	_sets[style] = s
	return s


const GROUND_KEYS := [&"dirt", &"path", &"sand", &"sand_wet", &"lakebed", &"rock"]


static func _ground_colors(m: ShaderMaterial, style: StringName) -> void:
	for k: StringName in GROUND_KEYS:
		m.set_shader_parameter(k, VDStyle.c(style, String(k)))


## A natural zone shares every material of its base style except the ground and the water.
static func _zone_set(style: StringName) -> Dictionary:
	var b := get_set(VDStyle.base(style))
	var s := b.duplicate()
	s.terrain = (b.terrain as ShaderMaterial).duplicate()
	_ground_colors(s.terrain, style)
	s.water = (b.water as ShaderMaterial).duplicate()
	for e: Array in [[&"shallow", "water_shallow"], [&"deep", "water_deep"], [&"foam", "foam"]]:
		s.water.set_shader_parameter(e[0], VDStyle.c(style, e[1]))
	_zones.append([b.terrain, s.terrain, GROUND_KEYS])
	_zones.append([b.water, s.water, [&"shallow", &"deep", &"foam"]])
	_sets[style] = s
	return s


## Day / night and quality dependent parameters (cheap uniform updates on shared materials).
## Compatibility wrapper of configure_look() for a fixed style and day / night.
static func configure(style: StringName, night: bool, preset: Dictionary) -> void:
	var g := VDStyle.geo(style)
	var abyss := 1.0 if style == &"C" else 0.0
	var dusk := 1.0 if night else 0.0
	configure_look(g, VDStyle.look_light(g, abyss, dusk), abyss, dusk, preset)


## Look parameters (TASK-ART-009A): geo = geometry style (A or B), l = blended light
## (VDStyle.look_light), abyss 0..1 (B -> C), dusk 0..1 (day -> evening -> night). Cheap uniform
## updates; called every frame only while a look transition runs.
static func configure_look(geo: StringName, l: Dictionary, abyss: float, dusk: float, preset: Dictionary) -> void:
	var s := get_set(geo)
	var sat: float = l.saturation
	var tint := VDStyle.lc(l.tint)
	for k in [&"lit", &"foliage", &"grass", &"trees", &"trunks", &"terrain", &"glow", &"ember", &"window"]:
		var m: ShaderMaterial = s[k]
		m.set_shader_parameter(&"saturation", sat)
		m.set_shader_parameter(&"tint", tint)
	for k in [&"lit", &"trunks", &"glow", &"window", &"ember"]:
		(s[k] as ShaderMaterial).set_shader_parameter(&"rim", preset.rim)
	for k in [&"foliage", &"trees"]:
		(s[k] as ShaderMaterial).set_shader_parameter(&"rim", preset.rim * 0.6)
		(s[k] as ShaderMaterial).set_shader_parameter(&"backlight", 0.3 if preset.lod == 0 else 0.15)
	var dark := smoothstep(0.3, 1.0, dusk)
	s.window.set_shader_parameter(&"glow_strength", 2.4 * smoothstep(0.25, 0.8, dusk))
	# without the glow post effect strong emission clips to white: keep the hue on LOW / MEDIUM
	var bloom: bool = bool(preset.glow)
	var g_abyss := lerpf(1.1, 2.6 if bloom else 1.2, dark)
	var g_plain := 0.9 * dark
	var abyss_look := geo != &"A"
	s.glow.set_shader_parameter(&"glow_strength", lerpf(g_plain, g_abyss, abyss) if abyss_look else g_plain)
	s.terrain.set_shader_parameter(&"detail_strength", VDStyle.shape(geo).detail if preset.detail else 0.0)
	s.water.set_shader_parameter(&"wave_detail", preset.water)
	s.grass.set_shader_parameter(&"fade_start", preset.fade_grass * 0.7)
	s.grass.set_shader_parameter(&"fade_end", preset.fade_grass)
	if abyss_look:
		# water and fire of the C look, blended over B's
		s.water.set_shader_parameter(&"shallow", VDStyle.c(&"B", "water_shallow").lerp(VDStyle.c(&"C", "water_shallow"), abyss))
		s.water.set_shader_parameter(&"deep", VDStyle.c(&"B", "water_deep").lerp(VDStyle.c(&"C", "water_deep"), abyss))
		s.water.set_shader_parameter(&"glow_amount", 0.35 * abyss)
	s.water.set_shader_parameter(&"sky", VDStyle.lc(l.bg))
	if abyss_look:
		var outer := Color(1.0, 0.38, 0.08).lerp(Color(1.0, 0.36, 0.22), abyss)   # vd_fire default -> C
		s.fire.set_shader_parameter(&"outer", outer)
		s.fire_small.set_shader_parameter(&"outer", outer)
	sync_copies()


## A private copy of a shared material for one object that needs its own value (see-through
## fade of a building). Instance uniforms are avoided on purpose: on the Compatibility renderer
## every instance of a material with instance uniforms reserves 16 of 4096 buffer slots, which
## the hundreds of MultiMesh chunks of the location overflowed. Copies follow the base material
## on every configure(); `kept` names parameters that stay as set on the copy.
static func copy_of(base: ShaderMaterial, kept: Array = [&"vd_fade"]) -> ShaderMaterial:
	var m := base.duplicate() as ShaderMaterial
	_copies.append([base, m, kept])
	return m


static func sync_copies() -> void:
	for c in _copies + _zones:
		var base: ShaderMaterial = c[0]
		var m: ShaderMaterial = c[1]
		for u in base.shader.get_shader_uniform_list():
			var n := StringName(u.name)
			if n not in c[2]:
				m.set_shader_parameter(n, base.get_shader_parameter(n))


## Forgets the per-object copies (the location calls this before it rebuilds).
static func drop_copies() -> void:
	_copies.clear()


static func set_push(style: StringName, center: Vector3) -> void:
	if _sets.has(style):
		(_sets[style].grass as ShaderMaterial).set_shader_parameter(&"push_center", center)


## Tiling 256 px RGBA texture of the ground and the water (built once, about 0.35 MB):
## r soft noise, g grass strokes, b pebbles, a caustic web.
static func detail_texture() -> ImageTexture:
	if _detail:
		return _detail
	const N := 256
	var ch := []
	for e: Array in [[FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.0175, 3, 4242], [FastNoiseLite.TYPE_CELLULAR, 0.055, 1, 77], [FastNoiseLite.TYPE_CELLULAR, 0.024, 1, 9]]:
		var n := FastNoiseLite.new()
		n.noise_type = e[0]
		n.frequency = e[1]
		n.fractal_octaves = e[2]
		n.fractal_type = FastNoiseLite.FRACTAL_FBM if int(e[2]) > 1 else FastNoiseLite.FRACTAL_NONE
		n.seed = e[3]
		if e[0] == FastNoiseLite.TYPE_CELLULAR:
			n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE if ch.size() == 1 else FastNoiseLite.RETURN_DISTANCE2_SUB
		var im := n.get_seamless_image(N, N, ch.size() > 0)   # pebbles / web: near the cell point / border = bright
		im.convert(Image.FORMAT_L8)
		ch.append(im.get_data())
	var blades := PackedByteArray()
	blades.resize(N * N)
	blades.fill(105)
	var r := RandomNumberGenerator.new()
	r.seed = 31
	for i in 2600:   # short strokes, mostly one way
		var p := Vector2(r.randf() * N, r.randf() * N)
		var d := Vector2.from_angle(r.randfn(1.35, 0.45))
		var v := r.randi_range(60, 230)
		for k in r.randi_range(5, 12):
			blades[posmod(int(p.y), N) * N + posmod(int(p.x), N)] = v
			p += d
	var out := PackedByteArray()
	out.resize(N * N * 4)
	for i in N * N:
		out[i * 4] = ch[0][i]
		out[i * 4 + 1] = blades[i]
		out[i * 4 + 2] = ch[1][i]
		out[i * 4 + 3] = ch[2][i]
	var img := Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, out)
	img.generate_mipmaps()
	_detail = ImageTexture.create_from_image(img)
	return _detail


static func clear() -> void:
	_sets.clear()
	_copies.clear()
	_zones.clear()


static func _mat(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DIR + file + ".gdshader")
	m.resource_name = file
	return m

# One original, tileable brush sheet for every tree and its cutaway twin.
# R = paired leaf strokes, G = furrows, B = birch lenticels. Paint once,
# then mipmap so the texture resolves to the same mid-grey at a distance.
static var _grove: ImageTexture

static func grove_texture() -> ImageTexture:
	if _grove:
		return _grove
	const N := 128
	var paint := PackedByteArray()
	paint.resize(N * N * 3)
	paint.fill(128)
	var rng := RandomNumberGenerator.new()
	rng.seed = 246025
	for patch in 166:
		var x := rng.randi_range(0, N - 1)
		var y := rng.randi_range(0, N - 1)
		var shade := rng.randi_range(66, 180)
		var bend := rng.randf_range(-.47, .47)
		for leaf in 3:
			var width := rng.randi_range(4, 8)
			var dx := x + (leaf - 1) * width
			var dy := y + 3 * absi(leaf - 1) + leaf
			for i in width:
				var t := float(i) / width
				var cx := dx + roundi(i * (bend + .48 * (leaf - 1)))
				var radius := roundi(.41 * width * sin(PI * pow(t,.82)))
				for j in range(-radius,radius+1):
					var v := shade + (-32 if i == 0 else (48 if j > 0 else 8))
					paint[3 * (posmod(dy + i,N) * N + posmod(cx + j,N))] = v
	for streak in 188:
		var x := rng.randi_range(0,N-1)
		var y := rng.randi_range(0,N-1)
		var length := rng.randi_range(6,42)
		var shade := rng.randi_range(14,106)
		for i in length:
			if rng.randf() < .18: x += rng.randi_range(-1,1)
			var j := posmod(y + i,N) * N
			paint[3 * (j + posmod(x,N)) + 1] = shade
			paint[3 * (j + posmod(x + 1,N)) + 1] = 172
			if i < length / 3:
				paint[3 * (posmod(y,N) * N + posmod(x+i,N)) + 2] = shade
	var im := Image.create_from_data(N,N,false,Image.FORMAT_RGB8,paint)
	im.generate_mipmaps()
	_grove = ImageTexture.create_from_image(im)
	return _grove
