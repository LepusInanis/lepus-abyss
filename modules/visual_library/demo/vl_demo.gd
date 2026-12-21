extends Node3D
## Lepus: Abyss — visual library showcase (independent of the game project).
## Builds a procedural island with several biomes, a small camp made of modular pieces,
## water, weather and a day-night cycle, plus a gallery of every asset.
## Runs on Compatibility, Mobile and Forward+ renderers.

const IsoCamera := preload("res://modules/visual_library/demo/vl_iso_camera.gd")
const Atmosphere := preload("res://modules/visual_library/nodes/vl_atmosphere.gd")
const Weather := preload("res://modules/visual_library/nodes/vl_weather.gd")
const Scatter := preload("res://modules/visual_library/nodes/vl_scatter.gd")
const GenNature := preload("res://modules/visual_library/generators/vl_gen_nature.gd")
const GenBuild := preload("res://modules/visual_library/generators/vl_gen_build.gd")

const ISLAND_R := 46.0
const CHUNK := 32.0
const CHUNKS := 3            # 3 x 3 chunks = 96 x 96 m
const WATER_Y := 0.0
const GALLERY_ORIGIN := Vector3(160, 0, 0)

@export var world_seed := 20261220
@export var start_quality := -1          # -1 = VLQuality.detect_default()
@export var show_ui := true

var noise := FastNoiseLite.new()
var cam: Node3D
var atmo: Node3D
var weather: Node3D
var island: Node3D
var gallery: Node3D
var ui: Control
var stats_label: Label
var _view := "island"


func _ready() -> void:
	var q: int = start_quality if start_quality >= 0 else VLQuality.detect_default()
	VLQuality.set_level(q as VLQuality.Level)
	noise.seed = world_seed
	noise.frequency = 0.035
	noise.fractal_octaves = 3
	cam = IsoCamera.new()
	cam.name = "IsoCamera"
	add_child(cam)
	VisualLibrary.lod_camera_offset = cam.distance
	atmo = Atmosphere.new()
	atmo.name = "Atmosphere"
	atmo.camera_distance = cam.distance
	atmo.time_of_day = 0.36
	add_child(atmo)
	weather = Weather.new()
	weather.name = "Weather"
	weather.follow = cam
	weather.atmosphere = atmo
	add_child(weather)
	build_island()
	build_gallery()
	if show_ui:
		_build_ui()


# ============================================================================ terrain

func height_at(x: float, z: float) -> float:
	var d := Vector2(x, z).length() / ISLAND_R
	var land := 1.0 - smoothstep(0.62, 1.02, d)
	var h := land * 2.4 - 1.4
	h += noise.get_noise_2d(x, z) * 1.1 * land
	# mountain (north-west): snowy peak with rocky ridges and ore outcrops
	var m := _bump(x, z, Vector2(-24, -22), 11.0)
	var ridge := 1.0 - absf(noise.get_noise_2d(x * 2.2 + 100.0, z * 2.2))
	h += m * (6.5 + ridge * ridge * 4.0)
	h += _bump(x, z, Vector2(-14, -30), 6.0) * 2.0
	# pond south-east of the camp
	h -= _bump(x, z, Vector2(15, 14), 5.0) * 2.4
	# flat camp plateau
	var camp := _bump(x, z, Vector2(0, 0), 9.0)
	h = lerpf(h, 0.65, smoothstep(0.25, 0.75, camp))
	return h


static func _bump(x: float, z: float, c: Vector2, r: float) -> float:
	var d2 := (Vector2(x, z) - c).length_squared()
	return exp(-d2 / (r * r))


func normal_at(x: float, z: float) -> Vector3:
	var e := 0.5
	return Vector3(height_at(x - e, z) - height_at(x + e, z), 2.0 * e, height_at(x, z - e) - height_at(x, z + e)).normalized()


## Region weights (0..1) used for splat colours and scatter masks.
func region(x: float, z: float) -> Dictionary:
	var h := height_at(x, z)
	var forest := clampf(smoothstep(4.0, -10.0, x + z * 0.6) * smoothstep(-2.0, -12.0, z + x * 0.2), 0.0, 1.0)
	var abyss := smoothstep(14.0, 24.0, x - z * 0.35) * (1.0 - smoothstep(0.6, 1.0, Vector2(x, z).length() / ISLAND_R))
	var beach := 1.0 - smoothstep(0.1, 0.5, h)
	var snow := smoothstep(4.6, 6.0, h)
	var camp := _bump(x, z, Vector2(0, 0), 9.0)
	var meadow := clampf(1.0 - forest - abyss - beach - snow, 0.0, 1.0)
	return {"h": h, "forest": forest * (1.0 - beach) * (1.0 - snow), "abyss": abyss * (1.0 - beach), "beach": beach, "snow": snow, "camp": camp, "meadow": meadow}


func splat_at(x: float, z: float, y: float) -> Color:
	var r := region(x, z)
	var path := 1.0 - smoothstep(0.0, 1.3, absf(z - 2.0 - sin(x * 0.12) * 3.0))
	path *= smoothstep(-28.0, -6.0, x) * (1.0 - smoothstep(4.0, 9.0, x))
	var soil := maxf(path * 0.9, r.camp * 0.55)
	soil = maxf(soil, r.forest * clampf(noise.get_noise_2d(x * 2.5, z * 2.5) + 0.2, 0.0, 0.6))
	var sand := maxf(r.beach, 0.0)
	# rocky band below the snow line, broken up by ridged noise
	var rocky := smoothstep(2.6, 3.8, r.h) * clampf(0.55 + noise.get_noise_2d(x * 3.0 + 40.0, z * 3.0) * 1.2, 0.0, 1.0)
	var snow: float = r.snow * clampf(0.75 + noise.get_noise_2d(x * 2.0, z * 2.0 + 70.0) * 1.0, 0.0, 1.0)
	rocky *= 1.0 - snow * 0.8
	return Color(soil * (1.0 - sand) * (1.0 - rocky), sand, rocky, snow)


func abyss_at(x: float, z: float) -> float:
	return float(region(x, z).abyss)


func build_island() -> void:
	island = Node3D.new()
	island.name = "Island"
	add_child(island)
	var half := CHUNK * CHUNKS * 0.5
	var terrain_mat := VLMaterials.get_material(&"terrain", VLPalette.preset(&"meadow"))
	for cj in CHUNKS:
		for ci in CHUNKS:
			var origin := Vector3(-half + ci * CHUNK, 0, -half + cj * CHUNK)
			var b := VLMeshBuilder.new()
			GenNature.heightfield(b, Vector2(CHUNK, CHUNK), Vector2i(40, 40), height_at, splat_at, origin, abyss_at)
			var mi := MeshInstance3D.new()
			mi.name = "Terrain_%d_%d" % [ci, cj]
			mi.mesh = b.commit({&"terrain": terrain_mat})
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			island.add_child(mi)
			_scatter_chunk(Vector2i(ci, cj), origin)
	# sea + pond share one water plane
	var wb := VLMeshBuilder.new()
	GenNature.water_plane(wb, RandomNumberGenerator.new(), VLPalette.preset(&"beach"), 0, {"size": 240.0, "resolution": 48})
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = wb.commit({&"water": VLMaterials.get_material(&"water", VLPalette.preset(&"beach"))})
	water.position.y = WATER_Y
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	island.add_child(water)
	_build_camp()
	_build_landmarks()


func _scatter_chunk(c: Vector2i, origin: Vector3) -> void:
	var hf := func(x: float, z: float) -> float: return height_at(origin.x + x, origin.z + z)
	var nf := func(x: float, z: float) -> Vector3: return normal_at(origin.x + x, origin.z + z)
	var dry := func(x: float, z: float) -> bool: return height_at(origin.x + x, origin.z + z) > WATER_Y + 0.15
	var not_camp := func(x: float, z: float) -> float: return 1.0 - smoothstep(0.2, 0.5, _bump(origin.x + x, origin.z + z, Vector2(0, 0), 10.0))
	var sets := {
		&"meadow": [
			[&"tree_oak", 0.55], [&"tree_fruit", 0.15], [&"tree_birch", 0.25], [&"bush_round", 1.0], [&"bush_berry", 0.35],
			[&"bush_flowering", 0.4], [&"grass_tuft", 70.0], [&"grass_tall", 6.0], [&"flower_patch", 9.0], [&"flower_daisy", 6.0],
			[&"flower_tulip", 3.0], [&"flower_bell", 2.5], [&"rock_boulder", 0.25], [&"rock_small", 1.2], [&"mushroom_red", 0.6],
			[&"stump", 0.12], [&"log_fallen", 0.08],
		],
		&"forest": [
			[&"tree_pine", 3.2], [&"tree_oak", 0.4], [&"fern", 6.0], [&"bush_round", 0.8], [&"grass_tuft", 25.0],
			[&"mushroom_brown", 2.0], [&"mushroom_red", 0.8], [&"log_fallen", 0.4], [&"stump", 0.5], [&"rock_boulder", 0.5],
			[&"rock_small", 2.0], [&"branch_pile", 1.0], [&"tree_dead", 0.15],
		],
		&"beach": [
			[&"tree_palm", 0.5], [&"grass_dry", 6.0], [&"seashell", 6.0], [&"driftwood", 0.4], [&"rock_small", 1.5], [&"rock_slab", 0.25],
		],
		&"abyss": [
			[&"tree_abyss", 1.1], [&"tree_mushroom", 0.35], [&"mushroom_glow", 3.0], [&"flower_lunar", 5.0], [&"grass_tuft", 30.0],
			[&"crystal_cluster", 0.6], [&"rock_boulder", 0.4], [&"bones", 0.1],
		],
		&"tundra": [
			[&"tree_pine", 1.0], [&"rock_boulder", 1.2], [&"rock_small", 2.0], [&"grass_dry", 6.0],
		],
	}
	for biome in sets:
		var s: Node3D = Scatter.new()
		s.name = "Scatter_%s_%d_%d" % [biome, c.x, c.y]
		s.position = origin
		s.size = Vector2(CHUNK, CHUNK)
		s.world_seed = world_seed + int(String(biome).hash() & 0xffff)
		s.chunk = c
		s.biome = biome
		s.height_fn = hf
		s.normal_fn = nf
		var key := String(biome) if biome != &"tundra" else "snow"
		s.mask_fn = func(x: float, z: float, id: StringName) -> float:
			if not dry.call(x, z):
				# reeds and lily pads like the water's edge
				return 0.0
			var w: float = region(origin.x + x, origin.z + z)[key]
			if id.begins_with("tree") or id == &"rock_boulder" or id == &"log_fallen":
				w *= not_camp.call(x, z)
			return w
		for rule in sets[biome]:
			var id: StringName = rule[0]
			var deco := id.begins_with("flower_") or id in [&"seashell", &"branch_pile", &"bones", &"mushroom_brown", &"grass_tall"]
			s.add_rule(id, rule[1], {"min_quality": VLQuality.Level.MEDIUM} if deco else {})
		island.add_child(s)
		s.build()
	# pond edge plants (reeds, lily pads) - placed by height instead of region
	var pond: Node3D = Scatter.new()
	pond.name = "Scatter_pond_%d_%d" % [c.x, c.y]
	pond.position = origin
	pond.size = Vector2(CHUNK, CHUNK)
	pond.world_seed = world_seed + 77
	pond.chunk = c
	pond.biome = &"swamp"
	pond.height_fn = hf
	pond.mask_fn = func(x: float, z: float, id: StringName) -> float:
		var h := height_at(origin.x + x, origin.z + z)
		var near_pond := _bump(origin.x + x, origin.z + z, Vector2(15, 14), 7.0)
		if id == &"lily_pad":
			return near_pond * (1.0 if h < WATER_Y - 0.25 else 0.0)
		return near_pond * (1.0 - smoothstep(0.1, 0.6, absf(h - WATER_Y)))
	pond.add_rule(&"reeds", 18.0)
	pond.add_rule(&"lily_pad", 10.0, {"y_offset": 0.0})
	island.add_child(pond)
	pond.build()
	# lily pads float: snap them to the water level
	for child in pond.get_children():
		if child is MultiMeshInstance3D and String(child.name).begins_with("lily_pad"):
			var mm: MultiMesh = child.multimesh
			for k in mm.instance_count:
				var tr := mm.get_instance_transform(k)
				tr.origin.y = WATER_Y + 0.01
				tr.basis = Basis(Vector3.UP, tr.basis.get_euler().y)
				mm.set_instance_transform(k, tr)


# ============================================================================ camp

func _place(id: StringName, pos: Vector3, yaw_deg := 0.0, variant := 0, biome: StringName = &"meadow", opts: Dictionary = {}) -> Node3D:
	var n := VisualLibrary.create(id, variant, biome, opts)
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	island.add_child(n)
	return n


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


func _build_camp() -> void:
	var y := height_at(0, 0)
	var g := GenBuild.GRID
	var ft := GenBuild.FLOOR_T
	# 2 x 2 cell cabin centred at (-3, -3): floors, walls, door, windows, roof, gables
	var c := Vector3(-3.0, y, -3.0)
	for i in 2:
		for j in 2:
			_place(&"floor_wood", c + Vector3((i - 0.5) * g, 0, (j - 0.5) * g), 0, i + j * 2)
	# walls face outwards: front (+Z) door + window, back stone, sides wood
	_place(&"wall_wood_door", c + Vector3(-g * 0.5, ft, g), 0, 0)
	_place(&"wall_wood_window", c + Vector3(g * 0.5, ft, g), 0, 1)
	_place(&"wall_stone", c + Vector3(-g * 0.5, ft, -g), 180, 0)
	_place(&"wall_stone_window", c + Vector3(g * 0.5, ft, -g), 180, 1)
	_place(&"wall_wood", c + Vector3(-g, ft, -g * 0.5), -90, 2)
	_place(&"wall_wood_window", c + Vector3(-g, ft, g * 0.5), -90, 3)
	_place(&"wall_wood", c + Vector3(g, ft, -g * 0.5), 90, 1)
	_place(&"wall_wood", c + Vector3(g, ft, g * 0.5), 90, 3)
	for corner in [Vector3(g, 0, g), Vector3(-g, 0, -g), Vector3(g, 0, -g), Vector3(-g, 0, g)]:
		_place(&"pillar_wood", c + corner + Vector3(0, ft, 0), 0, 0)
	# roof: two slopes per side rising to a ridge along X over the cabin centre
	var roof_h := ft + GenBuild.WALL_H
	for i in 2:
		var x := (i - 0.5) * g
		_place(&"roof_shingle", c + Vector3(x, roof_h, g * 0.5), 0, i)
		_place(&"roof_shingle", c + Vector3(x, roof_h, -g * 0.5), 180, i + 2)
	_place(&"roof_gable_wood", c + Vector3(-g, roof_h, 0), -90, 0, &"meadow", {"span": 2})
	_place(&"roof_gable_wood", c + Vector3(g, roof_h, 0), 90, 1, &"meadow", {"span": 2})
	# porch details
	_place(&"lantern_post", c + Vector3(-2.4, 0, g + 0.7), 90, 0)
	_place(&"barrel", _ground(c.x + g + 0.6, c.z + g + 0.5), 0, 0)
	_place(&"crate", _ground(c.x + g + 0.6, c.z + g - 0.4), 15, 1)
	# camp yard
	_place(&"campfire", _ground(3.2, 2.6), 0, 0)
	_place(&"workbench", _ground(5.6, -1.8), -100, 0)
	var chest := _place(&"chest_wood", _ground(1.6, -0.2), 20, 0)
	var lid: Node3D = chest.get_node_or_null("lid")
	if lid:
		lid.rotation_degrees.x = -55.0
	_place(&"shelter_lean_to", _ground(6.4, 5.0), -150, 0)
	_place(&"banner_lepus", _ground(1.0, 5.8), 30, 0)
	_place(&"torch", _ground(1.4, 3.8), 0, 0)
	_place(&"torch", _ground(5.0, 1.0), 0, 0)
	_place(&"lantern_post", _ground(8.2, -0.5), 180, 1, &"abyss", {"violet": true})
	# fenced garden: corner posts + segments (each segment brings its own left post)
	var gx := -8.5
	var gz := 2.0
	var cells := 3
	for i in cells:
		_place(&"fence_wood", _ground(gx + i * g + 1.0, gz + cells * g), 0, i)
		_place(&"fence_wood", _ground(gx + i * g + 1.0, gz), 0, i + 2)
		_place(&"fence_wood", _ground(gx, gz + i * g + 1.0), -90, i + 1)
		if i == 1:
			_place(&"fence_gate", _ground(gx + cells * g, gz + i * g + 1.0), -90, 0)
		else:
			_place(&"fence_wood", _ground(gx + cells * g, gz + i * g + 1.0), -90, i + 3)
	for corner in [Vector2(gx + cells * g, gz + cells * g), Vector2(gx + cells * g, gz), Vector2(gx, gz + cells * g)]:
		_place(&"fence_post", _ground(corner.x, corner.y), 0, 0)
	var garden := Scatter.new()
	garden.name = "Garden"
	var gpos := Vector3(gx + 0.4, 0, gz + 0.4)
	garden.position = gpos
	garden.size = Vector2(cells * g - 0.8, cells * g - 0.8)
	garden.world_seed = world_seed + 5
	garden.fixed_density = true
	garden.height_fn = func(x: float, z: float) -> float: return height_at(gpos.x + x, gpos.z + z)
	garden.add_rule(&"flower_tulip", 70.0)
	garden.add_rule(&"flower_daisy", 40.0)
	garden.add_rule(&"bush_berry", 6.0, {"scale_min": 0.6, "scale_max": 0.8})
	island.add_child(garden)
	garden.build()
	# small stone tool shed with a thatched roof
	var s := _ground(-10.0, -5.0)
	_place(&"floor_stone", s, 0, 0)
	_place(&"wall_stone_door", s + Vector3(0, ft, g * 0.5), 0, 0)
	_place(&"wall_stone", s + Vector3(0, ft, -g * 0.5), 180, 1)
	_place(&"wall_stone_window", s + Vector3(-g * 0.5, ft, 0), -90, 2)
	_place(&"wall_stone", s + Vector3(g * 0.5, ft, 0), 90, 3)
	_place(&"roof_thatch_ridge", s + Vector3(0, roof_h, 0), 0, 0)
	_place(&"roof_gable_wood", s + Vector3(-g * 0.5, roof_h, 0), -90, 1)
	_place(&"roof_gable_wood", s + Vector3(g * 0.5, roof_h, 0), 90, 2)
	_place(&"lantern_hanging", s + Vector3(0.75, ft + 2.35, g * 0.5 + 0.3), 0, 0)


func _build_landmarks() -> void:
	# ore outcrops at the foot of the mountain
	var ores := [[&"ore_copper", Vector2(-12, -14)], [&"ore_iron", Vector2(-16, -10)], [&"ore_coal", Vector2(-9, -19)],
		[&"ore_gold", Vector2(-20, -14)], [&"ore_silver", Vector2(-17, -18)], [&"ore_crystal", Vector2(-12, -21)]]
	for i in ores.size():
		var p: Vector2 = ores[i][1]
		_place(ores[i][0], Vector3(p.x, height_at(p.x, p.y) - 0.1, p.y), i * 47.0, i, &"forest")
	_place(&"rock_spire", Vector3(-27, height_at(-27, -12) - 0.2, -12), 0, 1, &"tundra")
	_place(&"rock_spire", Vector3(-30, height_at(-30, -30) - 0.2, -30), 40, 2, &"tundra")
	# abyss grove landmarks
	for i in 3:
		var p := Vector2(28 + i * 3.5, -6 + i * 5.0)
		_place(&"ore_abyssite", Vector3(p.x, height_at(p.x, p.y) - 0.1, p.y), i * 60.0, i, &"abyss")
	_place(&"lantern_post", Vector3(24, height_at(24, 4), 4), 200, 2, &"abyss")
	_place(&"campfire", Vector3(31, height_at(31, 10), 10), 0, 1, &"abyss")
	# beach driftwood camp
	_place(&"rock_slab", Vector3(10, height_at(10, 36), 36), 20, 1, &"beach")


# ============================================================================ gallery

func build_gallery() -> void:
	gallery = Node3D.new()
	gallery.name = "Gallery"
	gallery.position = GALLERY_ORIGIN
	add_child(gallery)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 90)
	ground.mesh = pm
	ground.material_override = VLMaterials.surface_material(0)
	ground.position = Vector3(30, 0, 25)
	gallery.add_child(ground)
	var x := 0.0
	var z := 0.0
	var row_h := 0.0
	for cat in VisualLibrary.list_categories():
		if cat == "surface":
			continue
		for sid in VisualLibrary.list_assets(cat):
			var info := VisualLibrary.get_info(StringName(sid))
			var r: float = maxf(float(info.radius), 0.5)
			if x + r * 2.0 > 60.0:
				x = 0.0
				z += row_h + 1.0
				row_h = 0.0
			var n := VisualLibrary.create(StringName(sid), 0, &"meadow")
			n.position = Vector3(x + r, (1.6 if sid == "lantern_hanging" else 0.0), z + r)
			gallery.add_child(n)
			var label := Label3D.new()
			label.text = sid
			label.font_size = 36
			label.pixel_size = 0.004
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			label.position = Vector3(x + r, 0.05, z + r * 2.0 + 0.2)
			label.modulate = Color(0.08, 0.08, 0.1)
			label.outline_modulate = Color(1, 1, 1, 0.85)
			label.outline_size = 8
			gallery.add_child(label)
			x += r * 2.0 + 0.8
			row_h = maxf(row_h, r * 2.0)
		x = 0.0
		z += row_h + 2.0
		row_h = 0.0


# ============================================================================ UI / views

func set_view(view: String) -> void:
	_view = view
	if view == "gallery":
		cam.global_position = GALLERY_ORIGIN + Vector3(30, 0, 22)
		cam.ortho_size = 40.0
	else:
		cam.global_position = Vector3.ZERO
		cam.ortho_size = 28.0
	cam._update()


func set_quality(level: int) -> void:
	VLQuality.set_level(level as VLQuality.Level)
	# rebuild everything so densities, LODs and shadows follow the new tier
	for n in [island, gallery]:
		if n:
			n.queue_free()
	island = null
	gallery = null
	await get_tree().process_frame
	build_island()
	build_gallery()
	atmo.set("biome", atmo.get("biome"))
	weather.set("kind", weather.get("kind"))


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = PanelContainer.new()
	ui.position = Vector2(10, 10)
	layer.add_child(ui)
	var v := VBoxContainer.new()
	ui.add_child(v)
	var title := Label.new()
	title.text = "Lepus: Abyss — visual library %s" % VisualLibrary.VERSION
	v.add_child(title)
	v.add_child(_row("View", ["Island", "Gallery"], func(i): set_view(["island", "gallery"][i])))
	v.add_child(_row("Quality", ["Low", "Medium", "High", "Ultra"], func(i): set_quality(i)))
	v.add_child(_row("Weather", ["Clear", "Rain", "Storm", "Snow", "Fog"], func(i): weather.set("kind", i)))
	v.add_child(_row("Time", ["Dawn", "Noon", "Dusk", "Night"], func(i): atmo.set("time_of_day", [0.27, 0.45, 0.72, 0.02][i])))
	var auto := CheckBox.new()
	auto.text = "Day-night cycle"
	auto.toggled.connect(func(on): atmo.set("advance_time", on))
	v.add_child(auto)
	stats_label = Label.new()
	v.add_child(stats_label)
	var help := Label.new()
	help.text = "WASD/drag: pan  Q/E/right-drag: rotate  wheel/Z/X/pinch: zoom"
	help.add_theme_font_size_override("font_size", 12)
	v.add_child(help)


func _row(label: String, items: Array, cb: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size.x = 70
	h.add_child(l)
	for i in items.size():
		var b := Button.new()
		b.text = items[i]
		b.pressed.connect(cb.bind(i))
		h.add_child(b)
	return h


func _process(_delta: float) -> void:
	if stats_label:
		# real, measured numbers from the running renderer - nothing estimated
		stats_label.text = "FPS %d | draw calls %d | objects %d | primitives %dk | quality %s | %s" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
			VLQuality.level_name(VLQuality.level),
			RenderingServer.get_current_rendering_method(),
		]
