class_name VBScenes
extends RefCounted
## The four demo scenes, how to prepare them for a preset and their automatic camera routes.
##
## A route is a list of stops. The runner splits the measured time evenly over the stops it uses
## (quick test: the first QUICK_STOPS, extended test: all) and calls drive(demo, stop, u) every
## frame with u = 0..1 progress inside the stop. Stops call only the demos' public functions and
## camera fields, so the demos themselves are unchanged.

const QUICK_STOPS := 2

const SCENES := [
	{"id": &"nature", "title": "Nature & Building", "library": "visual_library", "path": "res://modules/visual_library/demo/vl_demo.tscn",
		"stops": [
			{"label": "island overview", "pos": Vector3(0, 0, 0), "size": 44.0, "yaw": [30.0, 75.0]},
			{"label": "camp close-up", "pos": Vector3(-3, 0, -3), "size": 16.0, "yaw": [200.0, 250.0]},
			{"label": "forest and ores", "pos": Vector3(-14, 0, -14), "size": 24.0, "yaw": [45.0, 90.0], "pan": Vector3(10, 0, 4)},
			{"label": "abyss grove at dusk", "pos": Vector3(26, 0, 2), "size": 22.0, "yaw": [120.0, 160.0], "time": 0.72},
			{"label": "storm over the island", "pos": Vector3(4, 0, 4), "size": 32.0, "yaw": [60.0, 20.0], "weather": 2},
			{"label": "snow", "pos": Vector3(-20, 0, -20), "size": 26.0, "yaw": [10.0, 50.0], "weather": 3},
			{"label": "asset gallery", "pos": Vector3(190, 0, 22), "size": 40.0, "yaw": [45.0, 45.0], "pan": Vector3(0, 0, -20)},
		]},
	{"id": &"characters", "title": "Characters & Wildlife", "library": "character_library", "path": "res://modules/character_library/demo/cl_demo.tscn",
		"stops": [
			{"label": "camp, full orbit", "size": 15.0, "yaw": [45.0, 225.0]},
			{"label": "close-up", "size": 8.0, "yaw": [200.0, 280.0]},
			{"label": "wide view", "size": 26.0, "yaw": [300.0, 405.0]},
			{"label": "pond", "size": 11.0, "yaw": [100.0, 160.0]},
		]},
	{"id": &"caves", "title": "Caves & Ruins", "library": "underground_library", "path": "res://modules/underground_library/demo/ul_demo.tscn",
		"stops": [
			{"label": "Crystal Hollow", "zone": 1, "zoom": 1.0, "pan": Vector3(4, 0, -3)},
			{"label": "Magma Caverns", "zone": 6, "zoom": 0.8, "pan": Vector3(-4, 0, 3)},
			{"label": "Underground Lake", "zone": 3, "zoom": 1.0, "pan": Vector3(3, 0, 3)},
			{"label": "The Abyss", "zone": 8, "zoom": 0.9, "pan": Vector3(-3, 0, -2)},
			{"label": "Ancient Ruins", "zone": 4, "zoom": 0.8, "pan": Vector3(4, 0, 0)},
			{"label": "Glowcap Forest", "zone": 2, "zoom": 1.0, "pan": Vector3(0, 0, 4)},
			{"label": "Frozen Grotto", "zone": 7, "zoom": 1.0, "pan": Vector3(-3, 0, 3)},
			{"label": "Abandoned Mine", "zone": 5, "zoom": 1.0, "pan": Vector3(3, 0, -3)},
			{"label": "overview", "overview": true},
		]},
	{"id": &"ocean", "title": "Oceans & Islands", "library": "ocean_library", "path": "res://modules/ocean_library/demo/ol_demo.tscn",
		"stops": [
			{"label": "Palm Island", "zone": 0, "pan": Vector3(10, 0, -8)},
			{"label": "Coral Atoll reef dive", "zone": 1, "poi": 1, "dive": true, "pan": Vector3(-6, 0, 4)},
			{"label": "Lighthouse Harbour", "zone": 2, "poi": 0, "pan": Vector3(-6, 0, 6)},
			{"label": "Storm Sea", "zone": 4, "pan": Vector3(8, 0, 8)},
			{"label": "Shipwreck dive", "zone": 3, "poi": 0, "dive": true, "pan": Vector3(4, 0, -4)},
			{"label": "Volcano Isle", "zone": 6, "pan": Vector3(-8, 0, 6)},
			{"label": "Misty Kelp Coast", "zone": 5, "pan": Vector3(6, 0, -6)},
			{"label": "Abyss Sea dive", "zone": 7, "poi": 0, "dive": true, "pan": Vector3(-4, 0, 4)},
		]},
]


static func ids() -> Array[StringName]:
	var r: Array[StringName] = []
	for s in SCENES:
		r.append(s.id)
	return r


static func get_scene(id: StringName) -> Dictionary:
	for s in SCENES:
		if s.id == id:
			return s
	return {}


static func stops(id: StringName, quick: bool) -> Array:
	var all: Array = get_scene(id).get("stops", [])
	return all.slice(0, QUICK_STOPS) if quick else all


## Instantiate a demo with the preset applied before and after its _ready
## (some demos pick their own tier on mobile in _ready).
static func instantiate(id: StringName, preset: int) -> Node:
	var info := get_scene(id)
	if info.is_empty() or not ResourceLoader.exists(info.path):
		push_error("VBScenes: unknown scene %s" % id)
		return null
	VBPresets.apply(preset)
	var demo: Node = (load(info.path) as PackedScene).instantiate()
	if id == &"nature":
		demo.set("start_quality", preset)
	demo.set_meta(&"vb_id", id)
	return demo


## Call after add_child(demo).
static func after_ready(demo: Node, preset: int) -> void:
	VBPresets.apply(preset)
	if demo.get_meta(&"vb_id", &"") == &"characters" and demo.has_method(&"_set_lod_scale"):
		demo.call(&"_set_lod_scale", VBPresets.CL_LOD_SCALE[preset])


## Hide (or show again) the demo's own HUD and buttons, e.g. during an automatic run.
static func set_demo_ui_visible(demo: Node, on: bool) -> void:
	for c in demo.get_children():
		if c is CanvasLayer:
			c.visible = on


## Start of a stop: switch zone / weather / view once.
static func enter_stop(demo: Node, stop: Dictionary) -> void:
	match demo.get_meta(&"vb_id", &""):
		&"nature":
			var w: Node = demo.get("weather")
			if w:
				w.set("kind", int(stop.get("weather", 0)))
			var atmo: Node = demo.get("atmo")
			if atmo:
				atmo.set("time_of_day", float(stop.get("time", 0.36)))
		&"caves":
			if stop.get("overview", false):
				demo.call(&"set_overview", true)
			else:
				demo.call(&"go_to_zone", int(stop.zone), true)
		&"ocean":
			demo.call(&"set_dive", false)
			if int(stop.zone) != int(demo.get("zone")):
				demo.call(&"go_to_zone", int(stop.zone), true)
			else:
				demo.call(&"set_poi", -1)
			if stop.has("poi"):
				demo.call(&"set_poi", int(stop.poi))
			demo.call(&"set_dive", bool(stop.get("dive", false)))
	drive(demo, stop, 0.0)


## Continuous camera motion inside a stop, u = 0..1.
static func drive(demo: Node, stop: Dictionary, u: float) -> void:
	var e := smoothstep(0.0, 1.0, u)
	var pan: Vector3 = stop.get("pan", Vector3.ZERO)
	match demo.get_meta(&"vb_id", &""):
		&"nature":
			var cam: Node3D = demo.get("cam")
			if cam == null:
				return
			var yaw: Array = stop.yaw
			cam.global_position = (stop.pos as Vector3) + pan * (e - 0.5)
			cam.set("yaw_deg", lerpf(yaw[0], yaw[1], e))
			cam.set("ortho_size", float(stop.size) * (1.0 + 0.08 * sin(u * TAU)))
			cam.call(&"_update")
		&"characters":
			var yaw: Array = stop.yaw
			demo.set("cam_yaw", lerpf(yaw[0], yaw[1], e))
			demo.set("cam_size", float(stop.size) * (1.0 + 0.06 * sin(u * TAU)))
		&"caves":
			if stop.get("overview", false):
				return
			demo.set("_target", (demo.call(&"zone_center", int(stop.zone)) as Vector3) + pan * (e - 0.5) * 2.0)
			demo.set("_zoom", float(stop.get("zoom", 1.0)) * (1.0 + 0.1 * sin(u * TAU)))
		&"ocean":
			var c: Vector3 = demo.call(&"zone_center", int(stop.zone))
			if stop.has("poi"):
				var p: Vector2 = (demo.get("ZONES")[int(stop.zone)].poi as Array)[int(stop.poi)]
				c += Vector3(p.x, 0, p.y)
			demo.set("_target", c + pan * (e - 0.5) * 2.0)
			var z := float(demo.get("POI_ZOOM")) if stop.has("poi") else 1.0
			demo.set("_zoom", z * (1.0 + 0.08 * sin(u * TAU)))
