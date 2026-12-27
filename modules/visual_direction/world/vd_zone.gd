class_name VDZone
extends RefCounted
## Natural zones (TASK-ART-011). A zone is data over the approved look B: palette changes, the mix
## of plants, water and air. The shapes, shaders and textures are shared, so a new zone needs no
## new models, and B / C, the time of day and every quality preset work in it unchanged.
##
##   VDZone.mesh(&"autumn", &"oak", variant, lod)       model in the zone's colours
##   VDMaterials.get_set(VDZone.style(&"autumn")).terrain / .water
##   VDZone.pick_tree(&"autumn", roll)                  kind for a roll 0..1
##   VDZone.amount(&"autumn", &"grass")                 share of the forest's density, never above 1
##   VDZone.register(&"glass_moor", {...})              the game's own zone, same keys as DEFS
##
## Placement, seeds and resources stay with the game: these are looks, not a world generator.

const REFERENCE := &"forest"
## palette: VDStyle.PAL keys; trees: [[kind, weight], ...]; amounts: share of the reference density;
## tree_amount: the same for trees; floor: [colour key, colour key, patch amount] mixed over grass;
## earth / rock: base weight of bare earth and stone; air: "", leaves, snow, pollen, fireflies, mist.
const DEFS := {
	&"forest": {"title": "Светлый лес", "palette": {}, "trees": [[&"oak", 0.62], [&"birch", 0.20], [&"pine", 0.18]],
		"tree_amount": 1.0, "amounts": {}, "floor": ["grass", "grass2", 0.8], "earth": 0.1, "rock": 0.0, "air": "pollen"},
	&"meadow": {"title": "Луга", "palette": {"grass": "7fa544", "grass2": "a3b954", "grass_dark": "5b8238", "grass_tip": "d0d678"},
		"trees": [[&"birch", 0.6], [&"oak", 0.4]], "tree_amount": 0.2, "amounts": {"mushrooms": 0.2, "rock": 0.6},
		"floor": ["grass", "grass2", 1.0], "earth": 0.0, "rock": 0.0, "air": "pollen"},
	&"highland": {"title": "Хвойное нагорье", "palette": {"grass": "5f8048", "grass2": "74905a", "grass_dark": "456341", "grass_tip": "9db07a",
		"grass_dry": "9a9368", "dirt": "7d6b57", "path": "93826b", "rock": "8b8f96", "moss": "647c4c"},
		"trees": [[&"pine", 0.86], [&"birch", 0.14]], "tree_amount": 0.8, "amounts": {"grass": 0.6, "flowers": 0.4, "bush": 0.5},
		"floor": ["grass", "grass_dark", 0.9], "earth": 0.2, "rock": 0.38, "air": "mist"},
	&"autumn": {"title": "Осенняя роща", "palette": {"grass": "94903f", "grass2": "b09a48", "grass_dark": "6d6a32", "grass_tip": "d2b765",
		"grass_dry": "b98a48", "leaf_dark": "8a3b1f", "leaf": "c5642a", "leaf_light": "e3a344", "birch_leaf": "d9a93a", "birch_leaf_light": "f0cf62",
		"dirt": "8d6845", "moss": "858238"},
		"trees": [[&"oak", 0.55], [&"birch", 0.4], [&"pine", 0.05]], "tree_amount": 1.0, "amounts": {"flowers": 0.3, "grass": 0.8},
		"floor": ["grass", "grass_dry", 1.0], "earth": 0.18, "rock": 0.0, "air": "leaves"},
	&"swamp": {"title": "Топи", "palette": {"grass": "5a6b38", "grass2": "6d7a42", "grass_dark": "3c4c2c", "grass_tip": "93985a", "grass_dry": "7f7747",
		"leaf_dark": "2d4327", "leaf": "4a6432", "leaf_light": "76854a", "dirt": "54452f", "path": "6b5a3f", "sand": "6f6446", "sand_wet": "4d452f",
		"lakebed": "38371f", "water_shallow": "7d8a4e", "water_deep": "273a2c", "foam": "c9cfa4", "moss": "6b8433", "bark": "4c4131"},
		"trees": [[&"oak", 0.5], [&"birch", 0.5]], "tree_amount": 0.55, "amounts": {"flowers": 0.2, "rock": 0.4},
		"floor": ["grass", "grass_dark", 1.0], "earth": 0.3, "rock": 0.0, "air": "fireflies"},
	&"snow": {"title": "Снежный край", "palette": {"grass": "b4c2d0", "grass2": "c3cfda", "grass_dark": "93a6ba", "grass_tip": "cfc9a8", "grass_dry": "b8ad86",
		"dirt": "8c8378", "path": "b8b3ac", "sand": "aebbc5", "sand_wet": "82929e", "lakebed": "5b6e78", "rock": "8a929d", "rock_dark": "6a727e",
		"moss": "eef3f8", "pine_dark": "2c5148", "pine": "5d8580", "pine_light": "eaf1f6", "birch_leaf": "c9d6df", "birch_leaf_light": "f2f6f9",
		"leaf_dark": "7f94a3", "leaf": "c4d3de", "leaf_light": "f4f8fb", "water_shallow": "a9d3df", "water_deep": "3c6c88"},
		"trees": [[&"pine", 0.92], [&"birch", 0.08]], "tree_amount": 0.7, "amounts": {"grass": 0.15, "flowers": 0.0, "bush": 0.4, "mushrooms": 0.0, "reeds": 0.3},
		"floor": ["grass", "grass2", 1.0], "earth": 0.0, "rock": 0.25, "air": "snow"},
	&"coast": {"title": "Дюны", "palette": {"grass": "a3a85c", "grass2": "bfb970", "grass_dark": "7c8a4a", "grass_tip": "d9cf8c", "grass_dry": "cdb878",
		"sand": "cfb984", "sand_wet": "a08c62", "lakebed": "8f9a78", "rock": "a69d8e", "water_shallow": "74d0c4", "water_deep": "1c6c8c",
		"pine_dark": "3c5f3c", "pine": "587f4c", "pine_light": "8ba566"},
		"trees": [[&"pine", 1.0]], "tree_amount": 0.15, "amounts": {"grass": 0.35, "flowers": 0.3, "bush": 0.4, "mushrooms": 0.0},
		"floor": ["grass", "grass_dry", 1.0], "earth": 0.0, "rock": 0.0, "sand": 0.5, "air": ""},
	&"steppe": {"title": "Сухая степь", "palette": {"grass": "a39a58", "grass2": "b8ac6c", "grass_dark": "827c48", "grass_tip": "dccd90", "grass_dry": "b59a62",
		"dirt": "a97c4e", "path": "c0945f", "rock": "b08e6c", "rock_dark": "8a6a4e", "moss": "a59a55", "leaf_dark": "5d6a32", "leaf": "87904a", "leaf_light": "b3b061"},
		"trees": [[&"oak", 1.0]], "tree_amount": 0.08, "amounts": {"grass": 0.7, "flowers": 0.3, "bush": 0.5, "mushrooms": 0.0, "reeds": 0.3},
		"floor": ["grass", "grass_dry", 1.0], "earth": 0.32, "rock": 0.15, "air": ""},
}

static var _own := {}


static func register(id: StringName, def: Dictionary) -> void:
	var d := (DEFS[REFERENCE] as Dictionary).duplicate(true)
	d.merge(def, true)
	_own[id] = d
	VDStyle.zone_palettes[id] = d.palette


static func get_def(id: StringName) -> Dictionary:
	return _own.get(id, DEFS.get(id, DEFS[REFERENCE]))


static func ids() -> Array:
	return DEFS.keys() + _own.keys()


## Style id for VDNature / VDMaterials / VDStyle.c. The forest is look B itself.
static func style(id: StringName) -> StringName:
	if id == REFERENCE or (not DEFS.has(id) and not _own.has(id)):
		return &"B"
	if not VDStyle.zone_palettes.has(id):
		VDStyle.zone_palettes[id] = get_def(id).palette
	return StringName("B." + id)


static func mesh(id: StringName, kind: StringName, variant := 0, lod := 0) -> ArrayMesh:
	return VDNature.get_mesh(kind, style(id), variant, lod)


static func pick_tree(id: StringName, roll: float) -> StringName:
	var list: Array = get_def(id).trees
	var sum := 0.0
	for e: Array in list:
		sum += float(e[1])
	var at := roll * sum
	for e: Array in list:
		at -= float(e[1])
		if at <= 0.0:
			return e[0]
	return list[-1][0]


## Share of the reference density for a plant kind (&"tree" for trees): 0..1, so no zone can hold
## more objects than the forest the owner accepted.
static func amount(id: StringName, kind: StringName) -> float:
	var d := get_def(id)
	return clampf(float(d.tree_amount if kind == &"tree" else (d.amounts as Dictionary).get(String(kind), 1.0)), 0.0, 1.0)


## Ground colour at a noise value 0..1 (large soft patches).
static func floor_color(id: StringName, noise: float) -> Color:
	var f: Array = get_def(id).floor
	var s := style(id)
	return VDStyle.c(s, f[0]).lerp(VDStyle.c(s, f[1]), smoothstep(0.25, 0.8, noise) * float(f[2]))


## Drifting particles of the zone around `center` (one node, at most 60), or null. dusk 0..1.
static func air(id: StringName, preset: Dictionary, extent := Vector3(14, 5, 10)) -> CPUParticles3D:
	var kind := String(get_def(id).air)
	var k := float(preset.get("motes", 0.0))
	if kind == "" or k <= 0.0:
		return null
	# colour, size, amount, fall speed, sideways, unshaded glow
	var a: Array = {"pollen": [Color("fff3c4", 0.7), 0.035, 18, 0.03, 0.15, true], "leaves": [Color("d98a35"), 0.13, 22, -0.7, 0.5, false],
		"snow": [Color("ffffff", 0.95), 0.06, 60, -0.9, 0.35, true], "fireflies": [Color("d8f27a"), 0.05, 14, 0.02, 0.25, true],
		"mist": [Color("dfe8ee", 0.07), 4.5, 7, 0.0, 0.2, true]}[kind]
	var p := CPUParticles3D.new()
	p.name = "Air_" + kind
	p.amount = maxi(4, int(float(a[2]) * minf(k, 1.0)))
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extent
	p.direction = Vector3(1, 0, 0.3)
	p.spread = 50.0
	p.initial_velocity_min = float(a[4]) * 0.5
	p.initial_velocity_max = float(a[4])
	p.gravity = Vector3(0, float(a[3]) * 0.12, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	if kind == "leaves":
		p.angle_max = 360.0
		p.angular_velocity_max = 90.0
		p.angular_velocity_min = -90.0
	var grad := Gradient.new()   # nothing appears or vanishes at once
	grad.set_color(0, Color(1, 1, 1, 0))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.2, Color.WHITE)
	grad.add_point(0.8, Color.WHITE)
	p.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2.ONE * float(a[1])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if a[5] else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = a[0]
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	if kind != "leaves":
		m.albedo_texture = _dot()
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static var _dot_tex: ImageTexture

static func _dot() -> Texture2D:
	if _dot_tex == null:
		var img := Image.create(32, 32, false, Image.FORMAT_LA8)
		for y in 32:
			for x in 32:
				img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - Vector2(x - 15.5, y - 15.5).length() / 16.0, 0.0, 1.0) ** 1.5))
		_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex
