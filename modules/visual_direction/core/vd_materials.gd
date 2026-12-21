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
static var _detail: NoiseTexture2D


static func get_set(style: StringName) -> Dictionary:
	if _sets.has(style):
		return _sets[style]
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
	s.trunks.set_shader_parameter(&"use_custom_fade", true)
	s.trunks.set_shader_parameter(&"wind_strength", 0.07)   # branch sway = the leaves' sway
	s.trunks.set_shader_parameter(&"wind_speed", 1.6)
	s.trees.set_shader_parameter(&"flutter", 0.025)
	s.terrain = _mat("vd_terrain")
	s.terrain.set_shader_parameter(&"detail", detail_texture())
	s.water = _mat("vd_water")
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


## Day / night and quality dependent parameters (cheap uniform updates on shared materials).
static func configure(style: StringName, night: bool, preset: Dictionary) -> void:
	var s := get_set(style)
	var l := VDStyle.light(style, night)
	var sat: float = l.saturation
	var tint := Color.html(l.tint)
	for k in [&"lit", &"foliage", &"grass", &"trees", &"trunks", &"terrain", &"glow", &"ember", &"window"]:
		var m: ShaderMaterial = s[k]
		m.set_shader_parameter(&"saturation", sat)
		m.set_shader_parameter(&"tint", tint)
	for k in [&"lit", &"trunks", &"glow", &"window", &"ember"]:
		(s[k] as ShaderMaterial).set_shader_parameter(&"rim", preset.rim)
	for k in [&"foliage", &"trees"]:
		(s[k] as ShaderMaterial).set_shader_parameter(&"rim", preset.rim * 0.6)
		(s[k] as ShaderMaterial).set_shader_parameter(&"backlight", 0.3 if preset.lod == 0 else 0.15)
	s.window.set_shader_parameter(&"glow_strength", 2.4 if night else 0.0)
	# without the glow post effect strong emission clips to white: keep the hue on LOW / MEDIUM
	var bloom: bool = bool(preset.glow)
	s.glow.set_shader_parameter(&"glow_strength", ((2.6 if bloom else 1.2) if night else 1.1) if VDStyle.shape(style).abyss else (0.9 if night else 0.0))
	s.terrain.set_shader_parameter(&"detail_strength", VDStyle.shape(style).detail if preset.detail else 0.0)
	s.water.set_shader_parameter(&"wave_detail", preset.water)
	s.grass.set_shader_parameter(&"fade_start", preset.fade_grass * 0.7)
	s.grass.set_shader_parameter(&"fade_end", preset.fade_grass)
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
	for c in _copies:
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


static func detail_texture() -> NoiseTexture2D:
	if _detail == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.035
		n.fractal_octaves = 3
		n.seed = 4242
		_detail = NoiseTexture2D.new()
		_detail.width = 128
		_detail.height = 128
		_detail.seamless = true
		_detail.generate_mipmaps = true
		_detail.noise = n
	return _detail


static func clear() -> void:
	_sets.clear()
	_copies.clear()


static func _mat(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DIR + file + ".gdshader")
	m.resource_name = file
	return m
