extends Node3D
## Ocean Library demo: eight visually distinct sea territories, each around its own island, laid
## out far apart on one ocean. Isometric orthographic camera. "Dive" keeps the camera where it is
## but fades the sea surface and switches to the underwater look (fog, light shafts), so the
## seabed, reefs and wrecks can be inspected from the usual game view.
## Switching territory cross-fades the sea palette, the sky and the underwater look.
##
## Controls: 1-8 / Tab / arrows = territory, P = next close-up spot, U = dive / surface,
## W = weather, Q = quality tier, drag = pan, wheel or +/- = zoom. On-screen buttons for touch.
## Not a game level: placement is hand-authored here only to show the assets.

const ZONES := [
	{"sea": &"tropical", "weather": &"calm", "title": "Palm Island", "kind": 0, "radius": 26.0, "poi": [Vector2(-8, 6), Vector2(34, 2)]},
	{"sea": &"coral", "weather": &"calm", "title": "Coral Atoll", "kind": 2, "radius": 30.0, "poi": [Vector2(0, 0), Vector2(34, 6)]},
	{"sea": &"temperate", "weather": &"breezy", "title": "Lighthouse Harbour", "kind": 1, "radius": 24.0, "poi": [Vector2(26, -18), Vector2(0, 0)]},
	{"sea": &"tropical", "weather": &"breezy", "title": "Shipwreck Bay", "kind": 0, "radius": 22.0, "poi": [Vector2(27, 2), Vector2(-26, -14)]},
	{"sea": &"temperate", "weather": &"storm", "title": "Storm Sea", "kind": 1, "radius": 12.0, "poi": [Vector2(24, -18)]},
	{"sea": &"temperate", "weather": &"foggy", "title": "Misty Kelp Coast", "kind": 1, "radius": 20.0, "poi": [Vector2(26, 2), Vector2(-20, 18)]},
	{"sea": &"volcanic", "weather": &"breezy", "title": "Volcano Isle", "kind": 3, "radius": 26.0, "poi": [Vector2(0, 0), Vector2(32, -8)]},
	{"sea": &"abyss", "weather": &"calm", "title": "Abyss Sea", "kind": 2, "radius": 18.0, "poi": [Vector2(0, 0), Vector2(-36, -6)]},
]
const POI_ZOOM := 0.42
const WEATHERS := [&"calm", &"breezy", &"foggy", &"storm"]
const SPACING := 260.0
const CAM_DIST := 70.0
const VIEW := 46.0

var zone := 0
var dive := false
var poi := -1          ## -1 = whole territory, else index into ZONES[zone].poi
var cam: Camera3D
var focus: Node3D
var ocean: OLOcean
var atm: OLAtmosphere
var budget: OLLightBudget
var hud: Label
var beam: Node3D
var rain: CPUParticles3D
var _target := Vector3.ZERO
var _zoom := 1.0
var _dragging := false
var _objects := 0
var _scatter := 0
var _blend := 1.0
var _from_sea: StringName = &"tropical"
var _zone_root: Array[Node3D] = []
var _rays: Array[OLLightRays] = []


func _ready() -> void:
	OceanLibrary.lod_camera_offset = CAM_DIST
	if OS.has_feature("mobile"):
		OLQuality.set_level(OLQuality.detect_default())
	focus = Node3D.new()
	focus.name = "Focus"
	add_child(focus)
	atm = OLAtmosphere.new()
	add_child(atm)
	ocean = OLOcean.new()
	ocean.follow = focus
	add_child(ocean)
	budget = OLLightBudget.new()
	budget.focus = focus
	add_child(budget)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-38, 45, 0)
	cam.far = 260.0
	add_child(cam)
	cam.current = true
	for i in ZONES.size():
		_build_zone(i)
	_build_hud()
	OLQuality.listen(_on_quality)
	go_to_zone(0, true)


func _exit_tree() -> void:
	OLQuality.unlisten(_on_quality)


func zone_center(i: int) -> Vector3:
	return Vector3((i % 4 - 1.5) * SPACING, 0, (i / 4 - 0.5) * SPACING)


## Terrain height of zone i at world (x, z).
func ground(i: int, x: float, z: float) -> float:
	var c := zone_center(i)
	return OLGenIsland.height(x - c.x, z - c.z, ZONES[i].kind, ZONES[i].radius, i)


func go_to_zone(i: int, instant := false) -> void:
	_from_sea = ZONES[zone].sea if not instant else ZONES[wrapi(i, 0, ZONES.size())].sea
	zone = wrapi(i, 0, ZONES.size())
	var z: Dictionary = ZONES[zone]
	_target = zone_center(zone)
	_zoom = 1.0
	poi = -1
	set_weather(z.weather)
	ocean.sea = z.sea
	atm.sea = z.sea
	_blend = 1.0 if instant else 0.0
	atm.blend_to(_from_sea if not instant else &"", 1.0)
	# seabed depth map of this territory: water colour, transparency and shore foam follow it
	var c := zone_center(zone)
	var zi := zone
	ocean.set_depth_function(func(x: float, zz: float) -> float: return -ground(zi, x, zz), Rect2(c.x - 110, c.z - 110, 220, 220), 176)
	for k in _zone_root.size():
		_zone_root[k].visible = k == zone
	if instant:
		_place_camera(1.0)


func set_weather(w: StringName) -> void:
	ocean.weather = w
	atm.weather = w
	if rain:
		rain.queue_free()
		rain = null
	if w == &"storm":
		rain = OLParticles.make(&"rain", Vector3(18, 1, 18), OLPalette.preset(ZONES[zone].sea))
		if rain:
			rain.amount = int(rain.amount * 2)
			focus.add_child(rain)
			rain.position = Vector3(0, 16, 0)


## Close-up on the territory's i-th point of interest (-1 = whole territory).
func set_poi(i: int) -> void:
	var list: Array = ZONES[zone].poi
	poi = i if i < list.size() else -1
	var c := zone_center(zone)
	if poi < 0:
		_target = c
		_zoom = 1.0
	else:
		var p: Vector2 = list[poi]
		_target = c + Vector3(p.x, 0, p.y)
		_zoom = POI_ZOOM


func set_dive(on: bool) -> void:
	dive = on
	atm.underwater = on
	ocean.surface_alpha = 0.18 if on else 1.0
	for r in _rays:
		r.enabled = on


func _place_camera(k: float) -> void:
	var t := _target
	if dive:
		t.y = -6.0     # look at the seabed rather than the surface
	focus.position = focus.position.lerp(t, k)
	cam.size = lerpf(cam.size if cam.size > 1.0 else VIEW, VIEW * _zoom, k)
	cam.position = focus.position + cam.basis.z * CAM_DIST


func _process(delta: float) -> void:
	_place_camera(1.0 - exp(-delta * 4.0))
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta * 1.2)
		atm.blend_to(_from_sea, 1.0 - smoothstep(0.0, 1.0, _blend))
	if beam:
		beam.rotation.y += delta * 0.9
	_update_hud()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.keycode
		if k >= KEY_1 and k <= KEY_8:
			go_to_zone(k - KEY_1)
		elif k in [KEY_TAB, KEY_RIGHT, KEY_D]:
			go_to_zone(zone + 1)
		elif k in [KEY_LEFT, KEY_A]:
			go_to_zone(zone - 1)
		elif k == KEY_U:
			set_dive(not dive)
		elif k == KEY_P:
			set_poi(poi + 1)
		elif k == KEY_W:
			_cycle_weather()
		elif k == KEY_Q:
			_cycle_quality()
		elif k in [KEY_EQUAL, KEY_KP_ADD]:
			_zoom = maxf(0.35, _zoom * 0.85)
		elif k in [KEY_MINUS, KEY_KP_SUBTRACT]:
			_zoom = minf(3.0, _zoom / 0.85)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(0.35, _zoom * 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(3.0, _zoom / 0.9)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_dragging = e.pressed
	elif (e is InputEventMouseMotion and _dragging) or e is InputEventScreenDrag:
		var rel: Vector2 = e.relative
		var px := cam.size / float(get_viewport().get_visible_rect().size.y)
		var right := cam.global_basis.x
		var fwd := Vector3(cam.global_basis.z.x, 0, cam.global_basis.z.z).normalized()
		_target += (-right * rel.x + -fwd * rel.y * 1.6) * px


func _cycle_quality() -> void:
	OLQuality.set_level((OLQuality.level + 1) % 4)


func _cycle_weather() -> void:
	set_weather(WEATHERS[(WEATHERS.find(ocean.weather) + 1) % WEATHERS.size()])


func _on_quality(_l: int) -> void:
	if ocean.weather == &"storm":
		set_weather(&"storm")   # re-create rain at the new particle density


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
	for spec in [["<", func(): go_to_zone(zone - 1)], [">", func(): go_to_zone(zone + 1)], ["Spot", func(): set_poi(poi + 1)], ["Dive", func(): set_dive(not dive)], ["Weather", _cycle_weather], ["Quality", _cycle_quality], ["+", func(): _zoom = maxf(0.35, _zoom * 0.85)], ["-", func(): _zoom = minf(3.0, _zoom / 0.85)]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(64, 48)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(spec[1])
		box.add_child(b)


func _update_hud() -> void:
	if not hud:
		return
	hud.text = "%d. %s%s\nsea: %s   weather: %s   quality: %s\nFPS: %d   draw calls: %d   lights: %d / %d   ocean tris: %d\n1-8 territory  P spot  U dive  W weather  Q quality  drag pan  wheel zoom" % [
		zone + 1, ZONES[zone].title, "  (under water)" if dive else "", ZONES[zone].sea, ocean.weather,
		OLQuality.NAMES[OLQuality.level].to_upper(), Engine.get_frames_per_second(),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		budget.active_count(), int(OLQuality.get_setting("max_lights")), ocean.triangle_count()]


# ------------------------------------------------------------------------------- territories

var _zn: Node3D
var _zi := 0
var _sea: StringName


## Places an asset at local (x, z) of the current territory. y = null puts it on the terrain;
## a number is an absolute height (0 = water level for boats and piers).
func _put(id: StringName, x: float, z: float, v := 0, yaw := 0.0, y: Variant = null, s := 1.0, opts := {}) -> Node3D:
	var n := OceanLibrary.create(id, v, _sea, opts)
	var c := zone_center(_zi)
	n.position = Vector3(x, float(y) if y != null else ground(_zi, c.x + x, c.z + z), z)
	n.rotation.y = yaw
	if s != 1.0:
		n.scale = Vector3.ONE * s
	_zn.add_child(n)
	_objects += 1
	return n


## Same, but the asset bobs on the waves (OLFloater).
func _float(id: StringName, x: float, z: float, v := 0, yaw := 0.0, length := 3.0) -> Node3D:
	var f := OLFloater.new()
	f.ocean = ocean
	f.length = length
	f.position = Vector3(x, 0, z)
	f.rotation.y = yaw
	_zn.add_child(f)
	var n := OceanLibrary.create(id, v, _sea)
	f.add_child(n)
	_objects += 1
	return f


func _scat(id: StringName, n: int, r: float, at := Vector2.ZERO, min_h := -40.0, max_h := 40.0, s := 0, sr := Vector2(0.75, 1.3)) -> OLScatter:
	var sc := OLScatter.new()
	sc.scale_range = sr
	sc.setup(id, _sea, n, Vector2(r * 2, r * 2), s + _zi * 101)
	var c := zone_center(_zi)
	var zi := _zi
	# keep only points inside the wanted height band (beach, reef ring, seabed...)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([id, zi, s])
	var pts := PackedVector3Array()
	var tries := 0
	while pts.size() < n and tries < n * 30:
		tries += 1
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * r
		var p := Vector3(at.x + cos(a) * rr, 0, at.y + sin(a) * rr)
		var h := ground(zi, c.x + p.x, c.z + p.z)
		if h >= min_h and h <= max_h:
			pts.append(p)
	sc.points = pts
	sc.height_func = func(x: float, z: float) -> float: return ground(zi, c.x + x, c.z + z)
	sc.visibility_end = 70.0
	_zn.add_child(sc)
	_scatter += 1
	return sc


func _add_rays(area: Vector2, count := 16, at := Vector3.ZERO) -> void:
	var rays := OLLightRays.new()
	rays.sea = _sea
	rays.area = area
	rays.count = count
	rays.position = at
	rays.enabled = false
	_zn.add_child(rays)
	_rays.append(rays)


func _school(id: StringName, x: float, z: float, y: float, n := 18, r := 4.0, v := 0) -> OLSchool:
	var sc := OLSchool.new()
	sc.species = id
	sc.variant = v
	sc.sea = _sea
	sc.count = n
	sc.radius = r
	sc.position = Vector3(x, y, z)
	sc.seed_value = int(x * 13.0 + z * 7.0)
	_zn.add_child(sc)
	_scatter += 1
	return sc


## Land spots of the current island (local coordinates).
func _land(n: int, min_h := 0.6, max_h := 9.0, seed_v := 0) -> PackedVector3Array:
	return OLGenIsland.land_points(ZONES[_zi].kind, ZONES[_zi].radius, _zi, n, min_h, max_h, 0.45, seed_v)


func _build_zone(i: int) -> void:
	_zi = i
	_sea = ZONES[i].sea
	_zn = Node3D.new()
	_zn.name = "Zone%d" % (i + 1)
	_zn.position = zone_center(i)
	add_child(_zn)
	_zone_root.append(_zn)
	var isl := OceanLibrary.create(&"island", ZONES[i].kind, _sea, {"radius": ZONES[i].radius, "seed": i})
	isl.position = Vector3.ZERO
	_zn.add_child(isl)
	# zone-local placement: _put uses world ground(), the zone node carries the offset
	var methods := [_zone_palm, _zone_atoll, _zone_harbour, _zone_wreck, _zone_storm, _zone_kelp, _zone_volcano, _zone_abyss]
	methods[i].call()


## local helper: ground height at local (x, z)
func _g(x: float, z: float) -> float:
	var c := zone_center(_zi)
	return ground(_zi, c.x + x, c.z + z)


func _zone_palm() -> void:
	var pts := _land(22, 0.7, 6.0)
	for k in pts.size():
		var p := pts[k]
		var id: StringName = [&"palm", &"palm", &"palm_cluster", &"banana_plant", &"flower_bush", &"palm", &"fern"][k % 7]
		_put(id, p.x, p.z, k % 4, k * 1.3)
	_scat(&"beach_grass", 40, 30.0, Vector2.ZERO, 0.4, 1.4)
	_scat(&"fern", 26, 22.0, Vector2.ZERO, 1.6, 8.0, 1)
	_scat(&"shell", 30, 30.0, Vector2.ZERO, -0.6, 0.6, 2)
	_scat(&"starfish", 14, 32.0, Vector2.ZERO, -2.5, -0.3, 3)
	_scat(&"seagrass", 60, 44.0, Vector2.ZERO, -7.0, -1.5, 4)
	for k in 10:
		var a := TAU * k / 10.0 + 0.3
		var r := 34.0 + (k % 3) * 3.0
		_put([&"reef_cluster", &"coral_branch", &"coral_table", &"reef_rock", &"coral_brain"][k % 5], cos(a) * r, sin(a) * r, k % 4, a)
	_put(&"beach_rocks", 22, -12, 1)
	_put(&"driftwood", -20, 14, 0, 0.7)
	for k in 3:
		_put(&"crab", -14.0 + k * 3.0, 21.0 - k, k % 3, k * 2.0)
	_float(&"rowboat", 31, 8, 0, 1.2)
	_float(&"raft", -30, -16, 0, 0.4)
	_school(&"striped_fish", 38, -10, -2.5, 16, 3.0)
	_school(&"reef_fish", -36, 18, -3.0, 12, 2.5, 1)


func _zone_atoll() -> void:
	# ring island with a lagoon: palms on the rim, the richest reef in the library around it
	var pts := _land(18, 0.4, 3.0)
	for k in pts.size():
		var p := pts[k]
		_put([&"palm", &"palm", &"flower_bush", &"beach_grass"][k % 4], p.x, p.z, k % 4, k * 0.9)
	_scat(&"coral_branch", 36, 18.0, Vector2.ZERO, -2.4, -0.4, 1)
	_scat(&"coral_brain", 20, 18.0, Vector2.ZERO, -2.4, -0.4, 2)
	_scat(&"anemone", 24, 16.0, Vector2.ZERO, -2.4, -0.3, 3)
	_scat(&"seagrass", 50, 16.0, Vector2.ZERO, -2.4, -0.2, 4)
	var big := Vector2(1.1, 2.0)
	_scat(&"coral_branch", 100, 44.0, Vector2.ZERO, -7.0, -1.2, 5, big)
	_scat(&"coral_brain", 60, 44.0, Vector2.ZERO, -7.0, -1.2, 6, big)
	_scat(&"tube_sponge", 45, 44.0, Vector2.ZERO, -7.0, -1.5, 7, big)
	_scat(&"coral_fan", 45, 44.0, Vector2.ZERO, -8.0, -2.0, 8, big)
	_scat(&"coral_pillar", 30, 44.0, Vector2.ZERO, -7.0, -2.0, 9, big)
	for k in 20:
		var a := TAU * k / 20.0
		var r := 33.0 + (k % 4) * 1.8
		_put([&"reef_cluster", &"coral_table", &"coral_fan", &"coral_pillar", &"tube_sponge", &"reef_cluster", &"coral_branch", &"giant_clam"][k % 8], cos(a) * r, sin(a) * r, k % 4, a * 2.0)
	_school(&"reef_fish", 40, 6, -3.0, 22, 3.5, 0)
	_school(&"parrot_fish", -38, -12, -4.0, 8, 3.0, 2)
	_school(&"striped_fish", 4, 4, -1.2, 14, 4.0, 3)
	_put(&"sea_turtle", -30, 30, 0, 0.8, -3.5)
	_put(&"manta_ray", 44, -28, 0, -0.6, -6.0)
	_put(&"seahorse", 36, 20, 1, 0.0, -2.0)
	_add_rays(Vector2(70, 70), 18)
	_float(&"outrigger_canoe", 8, -6, 0, 0.3)


func _zone_harbour() -> void:
	# pier from the beach out to sea, lighthouse on the headland, a working harbour on the shore
	var base := Vector3(26, 0, 0)
	for k in 5:
		_put(&"pier", base.x + k * 0.0, base.z - 6.0 - k * OLGenHarbor.PIER_LEN, 1 if k % 2 == 1 else 0, 0.0, 0.0)
	_put(&"pier", base.x, base.z - 6.0 - 5 * OLGenHarbor.PIER_LEN, 2, 0.0, 0.0)
	var lh := _land(1, 4.0, 11.0, 3)
	var lp := lh[0] if lh.size() > 0 else Vector3(0, _g(0, 0), 0)
	_put(&"lighthouse", lp.x, lp.z, 0, 0.6)
	var b := OceanLibrary.create(&"lighthouse_beam", 0, _sea)
	b.position = Vector3(lp.x, lp.y + OLGenHarbor.lighthouse_top(), lp.z)
	_zn.add_child(b)
	beam = b
	var shore := _land(10, 0.6, 2.5, 5)
	var ids := [&"warehouse", &"harbor_crane", &"crate_stack", &"barrels", &"net_rack", &"lamp_post", &"bollard", &"crate_stack", &"barrels", &"lamp_post"]
	for k in shore.size():
		var p := shore[k]
		_put(ids[k % ids.size()], p.x, p.z, k % 2, -0.8 + k * 0.2)
	_put(&"boathouse", -26, 10, 1, 1.4, 0.0)
	_float(&"fishing_boat", 32, -14, 0, 0.1, 7.0)
	_float(&"fishing_boat", 20, -24, 1, -0.2, 7.0)
	_float(&"rowboat", 31, -30, 2, 1.7)
	_float(&"buoy", 40, -36, 0)
	_float(&"buoy", 14, -40, 1)
	_put(&"breakwater", -6, -36, 0, 1.2, 0.0)
	_put(&"breakwater", -12, -30, 1, 1.0, 0.0)
	_scat(&"beach_grass", 30, 26.0, Vector2.ZERO, 0.5, 6.0)
	_scat(&"beach_rocks", 16, 30.0, Vector2.ZERO, -1.0, 0.8, 1)
	_scat(&"seaweed", 30, 34.0, Vector2.ZERO, -6.0, -1.0, 2)
	_school(&"tuna", 50, -20, -4.0, 8, 6.0)


func _zone_wreck() -> void:
	# a small sandy key with a wreck on its sunny side and sunken ruins on the other, 4-10 m deep
	var pts := _land(6, 0.5, 4.0)
	for k in pts.size():
		_put([&"palm", &"palm_cluster", &"beach_grass"][k % 3], pts[k].x, pts[k].z, k % 4, k * 1.1)
	_put(&"shipwreck", 28, 2, 0, 0.6)
	_put(&"broken_mast", 22, 18, 1, 2.2)
	_put(&"sunken_chest", 30, -9, 1, 0.4)
	_put(&"sunken_chest", 22, 12, 2, 2.0)
	_put(&"treasure_pile", 26, -12, 0, 0.0)
	_put(&"cannon", 26, -6, 0, 0.9)
	_put(&"cannon", 32, 12, 1, 2.4)
	_put(&"ship_anchor", 22, -16, 0, 0.2)
	_put(&"amphora", 29, 13, 0, 0.0)
	_put(&"amphora", 30, 14, 2, 0.0)
	_put(&"ruin_arch", -28, -12, 0, 0.8)
	_put(&"ruin_column", -24, -22, 0, 0.0)
	_put(&"ruin_column", -32, -18, 1, 0.0)
	_put(&"ruin_column", -20, -4, 2, 0.7)
	_put(&"statue_head", -30, 6, 1, 2.6)
	_put(&"temple_steps", -14, -32, 0, 0.3)
	_put(&"trident_relic", -22, -28, 0, 0.0)
	_put(&"pearl_shrine", -34, -4, 0, 0.0)
	_scat(&"seagrass", 50, 40.0, Vector2.ZERO, -10.0, -1.5)
	_scat(&"reef_rock", 14, 40.0, Vector2.ZERO, -10.0, -3.0, 1)
	_scat(&"shell", 20, 36.0, Vector2.ZERO, -8.0, -0.5, 2)
	_put(&"shark", 10, 30, 0, 2.0, -4.0)
	_put(&"shark", -10, -34, 1, -0.8, -4.5)
	_school(&"barracuda", 28, 30, -3.0, 10, 4.0)
	_school(&"striped_fish", -28, -10, -2.5, 16, 3.0, 1)
	_add_rays(Vector2(70, 70), 18)


func _zone_storm() -> void:
	_float(&"sailing_ship", 24, -18, 0, 0.5, 16.0)
	_float(&"buoy", -8, -30, 0)
	_put(&"sea_stack", -28, 18, 0, 0.0, 0.0)
	_put(&"sea_stack", -36, 6, 2, 0.6, 0.0)
	_put(&"sea_stack", 30, 26, 1, 1.4, 0.0)
	_put(&"rock_arch", 0, 34, 1, 0.4, 0.0)
	_scat(&"beach_rocks", 20, 16.0, Vector2.ZERO, -0.5, 4.0)
	_scat(&"beach_grass", 20, 12.0, Vector2.ZERO, 1.0, 10.0, 1)
	_put(&"lighthouse", 0, 0, 2, 0.0)


func _zone_kelp() -> void:
	# a grey rocky coast in sea mist: kelp forest, tide pools, a stilt hut and sea stacks
	for k in 26:
		var a := TAU * k / 26.0 + 0.2
		var r := 30.0 + (k % 5) * 3.0
		var x := cos(a) * r
		var z := sin(a) * r
		var d := -_g(x, z)
		if d > 3.0:
			_put(&"kelp", x, z, k % 3, a, null, 1.0, {"height": d - 0.6})
	_scat(&"seaweed", 40, 30.0, Vector2.ZERO, -5.0, -0.5)
	_scat(&"sea_urchin", 20, 30.0, Vector2.ZERO, -6.0, -1.0, 1)
	_scat(&"beach_grass", 30, 20.0, Vector2.ZERO, 0.8, 9.0, 2)
	var shore := _land(6, 0.3, 1.2, 4)
	for k in shore.size():
		_put([&"tide_pool", &"driftwood", &"beach_rocks"][k % 3], shore[k].x, shore[k].z, k % 2, k * 1.7)
	_put(&"stilt_hut", 22, 6, 1, -0.6, 0.0)
	_put(&"pier", 22, -2, 0, 0.0, 0.0)
	_put(&"sea_stack", -30, -24, 1, 0.0, 0.0)
	_put(&"capsized_boat", -16, 20, 0, 1.3)
	_put(&"octopus", -24, 22, 1, 0.4)
	_float(&"rowboat", 30, 2, 1, 0.9)
	_school(&"striped_fish", 34, -10, -3.0, 14, 3.0, 2)


func _zone_volcano() -> void:
	var pts := _land(14, 0.8, 6.0)
	for k in pts.size():
		_put([&"palm", &"fern", &"banana_plant", &"flower_bush"][k % 4], pts[k].x, pts[k].z, k % 4, k * 0.8)
	_scat(&"beach_rocks", 30, 30.0, Vector2.ZERO, -0.8, 3.0)
	_scat(&"seaweed", 30, 40.0, Vector2.ZERO, -8.0, -1.0, 1)
	_scat(&"sea_urchin", 18, 40.0, Vector2.ZERO, -8.0, -1.0, 2)
	_put(&"rock_arch", 38, 10, 0, 0.9, 0.0)
	_put(&"sea_stack", 34, -22, 1, 0.0, 0.0)
	_float(&"fishing_boat", -36, 14, 2, 2.2, 7.0)
	_school(&"tuna", -40, -20, -5.0, 8, 6.0, 2)
	_put(&"crab", 20, 18, 2, 0.6)
	_put(&"crab", 23, 17, 0, 1.6)


func _zone_abyss() -> void:
	# the black-and-violet sea of Lepus: glowing life, an idol in the lagoon, a dark ship
	_put(&"abyss_idol", 0, 0, 0, 0.8)
	_scat(&"sea_lily", 30, 18.0, Vector2.ZERO, -3.0, -0.3)
	_scat(&"anemone", 20, 40.0, Vector2.ZERO, -12.0, -1.0, 1)
	for k in 10:
		var a := TAU * k / 10.0
		_put(&"jellyfish", cos(a) * (26.0 + k % 3 * 6.0), sin(a) * (26.0 + k % 3 * 6.0), k % 4, a, -2.0 - (k % 4) * 1.5)
	_school(&"lantern_fish", 30, 20, -4.0, 18, 4.0, 0)
	_school(&"lantern_fish", -26, -24, -6.0, 14, 3.5, 2)
	_put(&"giant_clam", 20, -18, 1, 0.3)
	_put(&"pearl_shrine", -22, 16, 1, 0.7)
	_put(&"ruin_arch", 34, -8, 1, 1.2)
	_float(&"sailing_ship", -38, -6, 2, 2.4, 16.0)
	_float(&"buoy", 18, 34, 2)
	_float(&"buoy", -8, -40, 2)
