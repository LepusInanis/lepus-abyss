extends Node3D
## Underground Library demo: nine visually distinct underground territories laid out on a
## 3 x 3 grid, each a ULChamber dressed with library assets. Isometric orthographic camera.
##
## Controls: 1-9 / Tab / arrows = zone, O = overview, Q = quality tier, drag = pan,
## wheel / pinch-less +- buttons = zoom. On-screen buttons for touch.
## Not a game level: placement is hand-authored here only to show the assets.

const ZONES := [
	{"biome": &"stone", "title": "Limestone Caves"},
	{"biome": &"crystal", "title": "Crystal Hollow"},
	{"biome": &"fungal", "title": "Glowcap Forest"},
	{"biome": &"lake", "title": "Underground Lake"},
	{"biome": &"ruins", "title": "Ancient Ruins"},
	{"biome": &"mine", "title": "Abandoned Mine"},
	{"biome": &"lava", "title": "Magma Caverns"},
	{"biome": &"ice", "title": "Frozen Grotto"},
	{"biome": &"abyss", "title": "The Abyss"},
]
const SPACING := 26.0
const ROOM := Vector2(18, 16)
const CAM_DIST := 30.0

var zone := 0
var overview := false
var cam: Camera3D
var focus: Node3D
var env: Environment
var fill: DirectionalLight3D
var budget: ULLightBudget
var hud: Label
var _target := Vector3.ZERO
var _from_biome: StringName = &"stone"
var _to_biome: StringName = &"stone"
var _blend := 1.0
var _zoom := 1.0
var _dragging := false
var _objects := 0
var _scatter := 0


func _ready() -> void:
	UndergroundLibrary.lod_camera_offset = CAM_DIST
	if OS.has_feature("mobile"):
		ULQuality.set_level(ULQuality.detect_default())
	var we := WorldEnvironment.new()
	env = ULAtmosphere.environment(&"stone")
	we.environment = env
	add_child(we)
	fill = ULAtmosphere.make_fill(&"stone")
	add_child(fill)
	focus = Node3D.new()
	focus.name = "Focus"
	add_child(focus)
	budget = ULLightBudget.new()
	budget.focus = focus
	add_child(budget)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-35, 45, 0)
	cam.far = 120.0
	add_child(cam)
	cam.current = true
	for i in ZONES.size():
		_build_zone(i)
	_build_hud()
	ULQuality.listen(_on_quality)
	go_to_zone(0, true)


func _exit_tree() -> void:
	ULQuality.unlisten(_on_quality)


func zone_center(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * SPACING, 0, (i / 3 - 1) * SPACING)


func go_to_zone(i: int, instant := false) -> void:
	overview = false
	_from_biome = _to_biome if not instant else ZONES[i].biome
	zone = wrapi(i, 0, ZONES.size())
	_to_biome = ZONES[zone].biome
	_blend = 1.0 if instant else 0.0
	_target = zone_center(zone)
	_zoom = 1.0
	if instant:
		_place_camera(1.0)
		ULAtmosphere.blend_into(env, _to_biome, _to_biome, 1.0, fill)


func set_overview(on: bool) -> void:
	overview = on
	_target = Vector3.ZERO
	_zoom = 3.4 if on else 1.0


func _place_camera(k: float) -> void:
	focus.position = focus.position.lerp(_target, k)
	cam.size = lerpf(cam.size if cam.size > 1.0 else 22.0, 22.0 * _zoom, k)
	cam.position = focus.position + cam.basis.z * CAM_DIST + Vector3(0, 1.0, 0)
	UndergroundLibrary.lod_camera_offset = CAM_DIST if not overview else CAM_DIST + 40.0


func _process(delta: float) -> void:
	_place_camera(1.0 - exp(-delta * 5.0))
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta * 1.4)
		ULAtmosphere.blend_into(env, _from_biome, _to_biome, smoothstep(0.0, 1.0, _blend), fill)
	_update_hud()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.keycode
		if k >= KEY_1 and k <= KEY_9:
			go_to_zone(k - KEY_1)
		elif k in [KEY_TAB, KEY_RIGHT, KEY_D]:
			go_to_zone(zone + 1)
		elif k in [KEY_LEFT, KEY_A]:
			go_to_zone(zone - 1)
		elif k == KEY_O:
			set_overview(not overview)
		elif k == KEY_Q:
			_cycle_quality()
		elif k in [KEY_EQUAL, KEY_KP_ADD]:
			_zoom = maxf(0.4, _zoom * 0.85)
		elif k in [KEY_MINUS, KEY_KP_SUBTRACT]:
			_zoom = minf(4.0, _zoom / 0.85)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(0.4, _zoom * 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(4.0, _zoom / 0.9)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_dragging = e.pressed
	elif (e is InputEventMouseMotion and _dragging) or e is InputEventScreenDrag:
		var rel: Vector2 = e.relative
		var px := cam.size / float(get_viewport().get_visible_rect().size.y)
		var right := cam.global_basis.x
		var fwd := Vector3(cam.global_basis.z.x, 0, cam.global_basis.z.z).normalized()
		_target += (-right * rel.x + -fwd * rel.y * 1.7) * px


func _cycle_quality() -> void:
	ULQuality.set_level((ULQuality.level + 1) % 4)


func _on_quality(_l: int) -> void:
	ULAtmosphere.blend_into(env, _to_biome, _to_biome, 1.0, fill)
	fill.shadow_enabled = bool(ULQuality.get_setting("fill_shadows"))


# ------------------------------------------------------------------------------- HUD

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(14, 10)
	hud.add_theme_font_size_override("font_size", 18)
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(hud)
	var box := HBoxContainer.new()
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_top = -64
	box.offset_left = 12
	box.add_theme_constant_override("separation", 8)
	layer.add_child(box)
	for spec in [["<", func(): go_to_zone(zone - 1)], [">", func(): go_to_zone(zone + 1)], ["Overview", func(): set_overview(not overview)], ["Quality", _cycle_quality], ["+", func(): _zoom = maxf(0.4, _zoom * 0.85)], ["-", func(): _zoom = minf(4.0, _zoom / 0.85)]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(64, 48)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(spec[1])
		box.add_child(b)


func _update_hud() -> void:
	if not hud:
		return
	var title: String = "Overview" if overview else "%d. %s" % [zone + 1, ZONES[zone].title]
	hud.text = "%s\nQuality: %s   FPS: %d   draw calls: %d\nlights: %d / %d   objects: %d   scattered: %d\n1-9 zone  O overview  Q quality  drag pan  wheel zoom" % [
		title, ULQuality.NAMES[ULQuality.level].to_upper(), Engine.get_frames_per_second(),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		budget.active_count(), int(ULQuality.get_setting("max_lights")), _objects, _scatter]


# ------------------------------------------------------------------------------- zones

var _zone_node: Node3D
var _biome: StringName


func _put(id: StringName, p: Vector3, v := 0, yaw := 0.0, opts := {}, s := 1.0) -> Node3D:
	var n := UndergroundLibrary.create(id, v, _biome, opts)
	n.position = p
	n.rotation.y = yaw
	if s != 1.0:
		n.scale = Vector3.ONE * s
	_zone_node.add_child(n)
	_objects += 1
	return n


func _ceil(id: StringName, p: Vector3, v := 0, yaw := 0.0) -> Node3D:
	return _put(id, Vector3(p.x, 3.9, p.z), v, yaw)


func _scat(id: StringName, n: int, size: Vector2, s := 0, at := Vector3.ZERO, r := 0.0) -> ULScatter:
	var sc := ULScatter.new()
	sc.setup(id, _biome, n, size, s + hash(_biome))
	sc.radius = r
	sc.position = at
	_zone_node.add_child(sc)
	_scatter += 1
	return sc


func _build_zone(i: int) -> void:
	_biome = ZONES[i].biome
	_zone_node = Node3D.new()
	_zone_node.name = String(_biome).capitalize()
	_zone_node.position = zone_center(i)
	add_child(_zone_node)
	var openings := []
	if i % 3 < 2: openings.append(0.0)
	if i % 3 > 0: openings.append(PI)
	if i / 3 < 2: openings.append(PI * 0.5)
	if i / 3 > 0: openings.append(-PI * 0.5)
	_zone_node.add_child(ULChamber.create(_biome, ROOM, i, openings))
	call("_zone_" + String(_biome))


func _zone_stone() -> void:
	_put(&"cave_column", Vector3(-5, 0, -4), 1)
	_put(&"cave_column", Vector3(4.5, 0, -5.5), 0, 1.0, {"height": 3.9})
	for p: Vector3 in [Vector3(-2, 0, -5), Vector3(-1.2, 0, -4.4), Vector3(6, 0, -2), Vector3(-6.5, 0, 1), Vector3(2, 0, 4.5)]:
		_put(&"stalagmite", p, int(abs(p.x)) % 4)
	_ceil(&"stalactite", Vector3(-3, 0, -6.6), 3)
	_ceil(&"stalactite", Vector3(1, 0, -6.8), 2)
	_ceil(&"stalactite", Vector3(-7.6, 0, -2), 1)
	_put(&"flowstone_pools", Vector3(1, 0, -1.5), 1, 0.3)
	_put(&"boulder", Vector3(-4, 0, 3), 2, 0.4)
	_put(&"boulder", Vector3(5.5, 0, 3.5), 1)
	_put(&"rock_cluster", Vector3(-6.5, 0, -6), 2)
	_put(&"pool", Vector3(4.5, 0, 0.5), 1)
	_put(&"ore_gold", Vector3(7, 0, -5.5), 1, -0.6)
	_put(&"floor_slab", Vector3(-1, 0, 3), 1)
	_put(&"glow_bulb_plant", Vector3(-6.8, 0, -3.2), 0)
	_put(&"mine_lantern", Vector3(-2.5, 0, 1.5), 0, 0.8, {}, 1.0)
	_scat(&"rubble", 14, Vector2(16, 14), 1)
	_scat(&"pebbles" if UndergroundLibrary.has_asset(&"pebbles") else &"rubble", 10, Vector2(16, 14), 2)


func _zone_crystal() -> void:
	_put(&"crystal_giant", Vector3(-3.5, 0, -3), 2, 0.3)
	_put(&"crystal_giant", Vector3(4, 0, -4.5), 0, 1.2)
	_put(&"geode", Vector3(4.5, 0, 2.5), 1, -0.8)
	for k in 6:
		var a := k * 1.05
		_put(&"crystal_cluster", Vector3(cos(a) * 5.5, 0, sin(a) * 4.5 + 0.5), k % 4, a)
	_put(&"crystal_wall", Vector3(-1, 1.4, -7.2), 2)
	_put(&"crystal_wall", Vector3(-8.2, 1.2, 0), 1, PI * 0.5)
	_ceil(&"crystal_ceiling", Vector3(1, 0, -6.4), 2)
	_ceil(&"crystal_ceiling", Vector3(-7, 0, -4), 1)
	_put(&"ore_amethyst", Vector3(-6, 0, 4), 2)
	_put(&"ore_sapphire", Vector3(0.5, 0, -5.5), 1)
	_put(&"stalagmite", Vector3(-1, 0, 2.5), 2)
	_put(&"boulder", Vector3(1.5, 0, 4.5), 1)
	_scat(&"crystal_shards", 18, Vector2(16, 14), 3)


func _zone_fungal() -> void:
	_put(&"mushroom_giant", Vector3(-4, 0, -3.5), 0, 0.2)
	_put(&"mushroom_giant", Vector3(3.5, 0, -5), 1, 1.6)
	_put(&"mushroom_giant", Vector3(-6, 0, 3.5), 3, 2.4)
	_put(&"mushroom_giant", Vector3(5, 0, 2.5), 2, 0.9)
	_put(&"spore_pod", Vector3(0, 0, -2), 1)
	_put(&"glow_bulb_plant", Vector3(1.5, 0, 2), 1)
	_put(&"glow_bulb_plant", Vector3(-2, 0, 5), 0)
	_put(&"root_tangle", Vector3(-1, 0, -5.5), 2)
	_put(&"root_tangle", Vector3(6.5, 0, -1), 1, 1.2)
	_put(&"shelf_fungus", Vector3(-8.3, 1.2, -1.5), 2, PI * 0.5)
	_put(&"shelf_fungus", Vector3(1.5, 1.0, -7.2), 1)
	_ceil(&"hanging_vines", Vector3(-3, 0, -6.6), 2)
	_ceil(&"hanging_vines", Vector3(2.5, 0, -6.8), 1)
	_scat(&"mushroom_cluster", 14, Vector2(16, 14), 4)
	_scat(&"glow_moss", 26, Vector2(17, 15), 5)
	_scat(&"cave_fern", 16, Vector2(16, 14), 6)


func _zone_lake() -> void:
	_put(&"lake", Vector3(0.5, 0, 0.5), 1, 0.0)
	_put(&"waterfall", Vector3(-5.5, 0, -4.8), 1, 0.35)
	_put(&"stalagmite", Vector3(6, 0, -4), 2)
	_put(&"stalagmite", Vector3(6.8, 0, -3.2), 1)
	_put(&"cave_column", Vector3(-7, 0, 4.5), 2)
	_put(&"boulder", Vector3(6.5, 0, 4), 3)
	_put(&"flowstone_pools", Vector3(4.5, 0, -5.5), 0)
	_ceil(&"stalactite", Vector3(2, 0, -6.6), 3)
	_ceil(&"stalactite", Vector3(-1, 0, -6.8), 1)
	_put(&"hanging_vines", Vector3(4, 3.9, -6.8), 0)
	_scat(&"glow_moss", 12, Vector2(16, 14), 7)


func _zone_lava() -> void:
	_put(&"lava_river", Vector3(0, 0, 1.5), 1, 0.15, {"length": 18.0})
	_put(&"lava_pool", Vector3(-4, 0, -3.5), 1)
	_put(&"lava_fall", Vector3(4, 0, -5), 0, -0.2)
	_put(&"basalt_columns", Vector3(-6, 0, 4.5), 2)
	_put(&"basalt_columns", Vector3(5.5, 0, 5.5), 1)
	_put(&"magma_vent", Vector3(1, 0, -3), 1)
	_put(&"ore_ruby", Vector3(-7, 0, -6), 2)
	_put(&"stalagmite", Vector3(7, 0, -1.5), 2)
	_put(&"boulder", Vector3(-1.5, 0, 5.5), 1)
	_scat(&"lava_crack", 9, Vector2(16, 12), 8)
	_scat(&"rubble", 8, Vector2(16, 14), 9)


func _zone_ice() -> void:
	_put(&"frozen_pool", Vector3(1, 0, 0.5), 1)
	for p: Vector3 in [Vector3(-5, 0, -4), Vector3(-6, 0, -2.8), Vector3(5.5, 0, -5), Vector3(6.5, 0, 3.5)]:
		_put(&"ice_spike", p, int(abs(p.z)) % 4, p.x)
	_put(&"ice_block", Vector3(-4, 0, 4), 2, 0.4)
	_put(&"ice_block", Vector3(-2.8, 0, 5), 0, 1.1)
	_put(&"frost_crystal", Vector3(4, 0, 4.5), 2)
	_put(&"frost_crystal", Vector3(-1.5, 0, -5), 1)
	_put(&"ore_moonstone", Vector3(7, 0, -1.5), 1)
	_ceil(&"icicles", Vector3(-1, 0, -6.8), 2)
	_ceil(&"icicles", Vector3(3.5, 0, -6.8), 1)
	_ceil(&"icicles", Vector3(-8.2, 0, 1), 0, PI * 0.5)
	_scat(&"snow_drift", 9, Vector2(16, 14), 10)


func _zone_ruins() -> void:
	_put(&"floor_tiles", Vector3(0, 0, 0), 2, 0.0, {"size": 6.0})
	_put(&"ancient_door", Vector3(0, 0, -7.4), 0)
	for x: float in [-2.6, 2.6]:
		for z: float in [-3.5, 0.0, 3.5]:
			_put(&"pillar_broken" if x > 0.0 and z > 3.0 else &"pillar", Vector3(x, 0, z), int(z + 4.0) % 3)
	_put(&"altar", Vector3(0, 0, 0), 2)
	_put(&"statue_guardian", Vector3(-6.5, 0, -5.5), 0, 0.6)
	_put(&"statue_guardian", Vector3(6.5, 0, -5.5), 1, -0.6)
	_put(&"brazier", Vector3(-1.6, 0, -6), 0)
	_put(&"brazier", Vector3(1.6, 0, -6), 1)
	_put(&"obelisk", Vector3(-7, 0, 4.5), 1)
	_put(&"ruin_wall", Vector3(6.5, 0, 2), 2, -PI * 0.5)
	_put(&"ruin_arch", Vector3(-6.5, 0, -0.5), 0, PI * 0.5)
	_put(&"stairs_stone", Vector3(5.5, 0, 6.8), 0, PI)
	_put(&"rune_stone", Vector3(-4.5, 0, 6), 2)
	_put(&"mechanism_gear", Vector3(-4.5, 0, -7.6), 1)
	_put(&"lever", Vector3(-3.2, 0, -6.6), 1)
	_put(&"pressure_plate", Vector3(0, 0, 4.8), 1)
	_put(&"rune_tablet", Vector3(4.2, 0, -2.0), 1, -0.5)
	_put(&"relic_orb", Vector3(-4.2, 0, 2.2), 0)
	_scat(&"rubble", 10, Vector2(16, 14), 11)


func _zone_mine() -> void:
	for k in 4:
		_put(&"mine_support", Vector3(-6 + k * 4, 0, -1.5), k % 3, PI * 0.5, {"width": 3.0})
	for k in 8:
		_put(&"rail_straight", Vector3(-7 + k * 2, 0, -1.5), 1 if k == 5 else 0)
	_put(&"rail_curve", Vector3(7.5, 0, -1.5), 0, PI * 0.5)
	_put(&"minecart", Vector3(-1.5, 0, -1.5), 1)
	_put(&"minecart", Vector3(4.5, 0, 3.5), 2, 0.7)
	_put(&"mine_lantern", Vector3(-4, 0, -3.2), 0)
	_put(&"mine_lantern", Vector3(3.5, 0, -3.2), 1)
	_put(&"scaffold", Vector3(-5.5, 0, -5.5), 0)
	_put(&"ore_pile", Vector3(-5, 0, 3), 1)
	_put(&"ore_pile", Vector3(0.5, 0, 4), 0)
	_put(&"mine_crates", Vector3(5.5, 0, -5.5), 2, 0.3)
	_put(&"wood_stairs", Vector3(1.5, 0, -4.8), 0)
	_put(&"plank_walkway", Vector3(-2, 0, 6), 0)
	_put(&"ore_amethyst", Vector3(7, 0, -6), 0, -0.5)
	_put(&"ore_emerald", Vector3(-7.5, 0, 5.5), 1)
	_put(&"stalagmite", Vector3(6.5, 0, 6), 1)
	_scat(&"rubble", 12, Vector2(16, 14), 12)


func _zone_abyss() -> void:
	_put(&"lepus_sigil", Vector3(0, 0, 1), 1)
	_put(&"void_rift", Vector3(0, 0, -5.5), 1)
	_put(&"floating_monolith", Vector3(-5.5, 0, -3), 0)
	_put(&"floating_monolith", Vector3(5.5, 0, -3.5), 1)
	_put(&"bone_arch", Vector3(-6, 0, 3.5), 1, PI * 0.5)
	_put(&"abyss_shards", Vector3(5.5, 0, 3.5), 1)
	_put(&"abyss_crystal", Vector3(6.5, 0, -6.5), 2)
	_put(&"abyss_crystal", Vector3(-3, 0, -6.5), 0)
	_put(&"void_pool", Vector3(3.5, 0, 5.5), 0)
	_put(&"abyss_tendrils", Vector3(-7, 0, -6), 2)
	_put(&"abyss_tendrils", Vector3(7.5, 0, 0.5), 1)
	_put(&"relic_lantern", Vector3(-2.5, 0, 4.2), 0)
	_put(&"crystal_key", Vector3(2.4, 0, 3.4), 1)
	_put(&"abyss_compass", Vector3(-1.2, 0, 5.4), 0)
	_put(&"relic_orb", Vector3(2.8, 0, -1.5), 1)
	_scat(&"eye_flower", 14, Vector2(16, 14), 13)
