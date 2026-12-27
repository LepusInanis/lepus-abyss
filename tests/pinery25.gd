extends "res://tests/promenade23.gd"
# LOW comparison take. Runs unchanged on both sides. One staged start,
# ordinary directional inputs over a cell line and two reversals.
const START := Vector2(-156.5,-6.)
const PINE := "w-14:-1:1"

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args and DisplayServer.get_name() != "headless":
		directory = args[0]
		assert(DirAccess.make_dir_recursive_absolute(directory) == OK)
	VDQuality.simulate_mobile = true
	app.slot = Main.SaveSlot.new("user://pinery25.json")
	g = Main.Journey.new("Серп",7,true)
	g.guide.configure(false)
	g.position = START
	g.clock = .49
	g.island.stream_around(g.position)
	var initial := Main.Settings.new()
	initial.quality = 0
	initial.style_mode = 0
	initial.weather = 1
	initial.views[0] = Vector3(-42.,37.,13.)
	assert(initial.write() == OK)
	root.add_child(app)
	app.set_physics_process(false)
	app.start(g)
	for i in 12:
		app.scene.update_view(.1,false)
		await process_frame
	assert(app.scene.detail_tier == 0 and is_equal_approx(root.scaling_3d_scale,Main.Settings.SCALES[0]))
	var turns := 0
	var seen := {}
	var crossings := 0
	var missed := 0
	var trail := 0.
	for i in 126:
		var old := g.position
		var cell := g.island.chunk_at(old)
		var heading := 1. if i < 32 or i >= 84 else -1.
		var moving := i < 32 or i >= 45
		if moving:
			for n in 2:
				g.walk(Vector2(0.,heading).rotated(PI/4),.05)
		if cell != g.island.chunk_at(g.position):
			crossings += 1
		trail += old.distance_to(g.position)
		var u := minf(1.,i/120.)
		app.scene.views[0] = Vector3(-42. + 360. * u,37. + 8. * sin(TAU*u),11.5 + 4.5*cos(TAU*u))
		g.advance_time(.1,moving)
		app.scene.update_view(.1,moving)
		app.refresh_hud()
		for id: String in app.scene.models:
			var model := app.scene.models[id]
			if not model.has_meta("tree_render"):
				continue
			var mesh := model.get_child(0) as MeshInstance3D
			if not app.scene.camera.is_position_in_frustum(mesh.to_global(mesh.get_aabb().get_center())):
				continue
			seen[id] = true
			if id == PINE:
				turns += 1
			if not model.is_visible_in_tree():
				missed += 1
				print("hidden ",i," ",id)
		await record()
		if i % 25 == 0:
			print("PINERY25 ",i," ",g.position," ",app.scene.profile)
	print("PINERY25 ",frames," · ",trail," m · cells ",crossings," · pine centre ",turns," · trees ",seen.size()," · hidden ",missed)
	app.free()
	quit(0 if trail > 20. and crossings >= 3 and turns > 30 and not missed else 2)
