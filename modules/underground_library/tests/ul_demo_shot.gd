extends SceneTree
## Renders demo zones to PNG and prints draw calls / primitives / active lights per view.
##   godot --path <project> --script res://modules/underground_library/tests/ul_demo_shot.gd -- <outdir> [quality 0-3] [zones: all | 0,4,8] [overview 0/1]
var demo: Node
var queue := []
var wait := 0
var outdir := ""
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	outdir = a[0]
	if a.size() > 1:
		ULQuality.set_level(int(a[1]))
	demo = load("res://modules/underground_library/demo/ul_demo.tscn").instantiate()
	get_root().add_child(demo)
	var zs: String = a[2] if a.size() > 2 else "all"
	for i in 9:
		if zs == "all" or str(i) in zs.split(","):
			queue.append(i)
	if a.size() > 3 and a[3] == "1":
		queue.append(-1)
	wait = 10
var first := true
func _process(_d: float) -> bool:
	if first:
		first = false
		if queue[0] >= 0:
			demo.go_to_zone(queue[0], true)
		else:
			demo.set_overview(true)
			demo._place_camera(1.0)
	if wait > 0:
		wait -= 1
		if wait == 0 and not queue.is_empty():
			_shoot()
		return false
	if queue.is_empty():
		return true
	var z: int = queue[0]
	if z < 0:
		demo.set_overview(true)
		demo._place_camera(1.0)
	else:
		demo.go_to_zone(z, true)
	demo.budget.refresh()
	wait = 6
	return false
func _shoot() -> void:
	var z: int = queue.pop_front()
	var img := get_root().get_texture().get_image()
	var nm := "overview" if z < 0 else "zone_%d_%s" % [z + 1, demo.ZONES[z].biome]
	img.save_png("%s/%s.png" % [outdir, nm])
	print("%s draws=%d prims=%d lights=%d fps=%d" % [nm, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), demo.budget.active_count(), Engine.get_frames_per_second()])
	if not queue.is_empty():
		var nz: int = queue[0]
		if nz < 0:
			demo.set_overview(true)
			demo._place_camera(1.0)
		else:
			demo.go_to_zone(nz, true)
		demo.budget.refresh()
		wait = 6
