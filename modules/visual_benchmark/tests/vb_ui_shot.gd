extends SceneTree
## Screenshots of the benchmark UI (needs a display or xvfb-run):
##   godot --path <build> --rendering-driver opengl3 --resolution 1280x720 \
##     --script res://modules/visual_benchmark/tests/vb_ui_shot.gd -- <out_dir> [preset]
## Saves menu.png, demo_<scene>.png, run.png and results.png (latest saved report).

var out := ""
var main: VBMain
var step := 0
var wait := 0
var queue: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://modules/visual_benchmark/ui/vb_main.tscn").instantiate()
	get_root().add_child(main)
	var p := int(a[1]) if a.size() > 1 else 2
	queue = [["menu", func(): main.set_preset(p), 6]]
	for id in VBScenes.ids():
		queue.append(["demo_%s" % id, main.open_demo.bind(id), 45])
	queue.append(["demo_ocean_route", func(): main.set_auto_route(true), 60])
	queue.append(["run", func(): main.close_demo(); main._start_run("quick", [&"caves"], [2]), 40])
	queue.append(["results", func(): main.stop_run(); main._show_saved(), 6])


func _process(_d: float) -> bool:
	if wait > 0:
		wait -= 1
		if wait == 0:
			var name: String = queue[step][0]
			get_root().get_texture().get_image().save_png(out.path_join(name + ".png"))
			print("saved ", name)
			step += 1
		return false
	if step >= queue.size():
		quit()
		return true
	var q: Array = queue[step]
	(q[1] as Callable).call()
	wait = q[2]
	return false
