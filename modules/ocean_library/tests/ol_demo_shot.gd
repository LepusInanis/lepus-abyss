extends SceneTree
## Renders demo territories to PNG and prints draw calls / primitives / lights per view.
##   godot --path <project> --script res://modules/ocean_library/tests/ol_demo_shot.gd -- <outdir> [quality 0-3] [views]
## views: comma list of territory numbers 0-7 with optional suffixes: "d" = dived view,
## "p<n>" = close-up spot n, "w<weather>" = weather (last). e.g. 0,1d,3p0d,4wstorm.
## Default: every territory above water plus a few close-ups.
var demo: Node
var queue := []
var wait := -1
var outdir := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	outdir = a[0]
	if a.size() > 1:
		OLQuality.set_level(int(a[1]))
	var views: String = a[2] if a.size() > 2 else "0,1,2,3,4,5,6,7,1p1d,3p0d,3p1d,0p0,2p0,7p0d"
	queue = Array(views.split(","))
	demo = load("res://modules/ocean_library/demo/ol_demo.tscn").instantiate()
	get_root().add_child(demo)


func _process(_d: float) -> bool:
	if wait < 0:
		if queue.is_empty():
			return true
		_setup(queue[0])
		wait = 14
		return false
	wait -= 1
	if wait == 0:
		_shoot(queue.pop_front())
		wait = -1
	return false


func _setup(v: String) -> void:
	var dive := "d" in v
	var weather := ""
	if "w" in v:
		weather = v.substr(v.find("w") + 1)
	var z := int(v.left(1))
	demo.go_to_zone(z, true)
	if "p" in v:
		demo.set_poi(int(v.substr(v.find("p") + 1, 1)))
	if weather != "":
		demo.set_weather(StringName(weather))
	demo.set_dive(dive)
	demo._place_camera(1.0)
	demo.budget.refresh()


func _shoot(v: String) -> void:
	var z := int(v.left(1))
	var img := get_root().get_texture().get_image()
	var nm := "zone_%d_%s%s" % [z + 1, demo.ZONES[z].sea, "_" + v.substr(str(z).length()) if v.length() > str(z).length() else ""]
	img.save_png("%s/%s.png" % [outdir, nm])
	print("%s draws=%d prims=%d lights=%d ocean_tris=%d" % [nm, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), demo.budget.active_count(), demo.ocean.triangle_count()])
