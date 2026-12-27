extends "res://tests/promenade23.gd"
# Main client, prepared tree and ordinary wooden axe. Use a clean, temporary
# XDG_DATA_HOME. Optional -- output_dir writes continuous gameplay takes only.
const SPOT := Vector2(-82.05,4.)
var target := ""
var seen := 0

func update_tree(v: Vector3) -> void:
	app.scene.views[0] = v
	app.scene.update_view(.1,false)
	app.refresh_hud()
	if target in g.removed:
		assert(target not in app.scene.models and target not in app.scene.masked)
		return
	var model: Node3D = app.scene.models[target]
	assert(model.is_visible_in_tree() and model.has_meta("tree_render"))
	var mesh := model.get_child(0) as MeshInstance3D
	if app.scene.masked.has(target):
		var shadow := app.scene.masked[target]
		assert(shadow.mesh == mesh.mesh and shadow.visible)
		assert(shadow.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		for i in 2:
			var paint := mesh.get_active_material(i) as ShaderMaterial
			assert(paint.get_shader_parameter("on_tree"))
			assert(paint.get_shader_parameter("grove_strokes") == VDMaterials.grove_texture())
		seen += 1
	else:
		assert(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	assert(root.msaa_3d == 0 and not app.scene.sky.glow_enabled)

func switch_profile(level: int) -> void:
	app.command("settings")
	app.command("quality")
	app.command("back")
	for i in 12:
		if not app.guard.rebuilding:
			break
		await process_frame
	assert(not app.guard.rebuilding and app.scene and app.scene.detail_tier == level)
	assert(app.screen == "pause" and not root.disable_3d)
	app.command("back")
	assert(app.screen == "play" and app.game == g)

func run() -> void:
	VDQuality.simulate_mobile = true
	app.slot = Main.SaveSlot.new("user://grove25.json")
	g = Main.Journey.new("Парус",7,true)
	g.guide.configure(false)
	g.workshop.tools.axe = {"grade":0,"left":40}
	assert(g.equip("axe"))
	g.position = SPOT
	g.clock = .49
	g.island.stream_around(SPOT)
	target = g.nearest()
	var at: Vector2 = g.island.objects[target].at
	var cell := g.island.chunk_at(at)
	assert(target and g.island.objects[target].resource == "ash" and g.island.biome(at) == "Лес")
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.style_mode = 0
	app.settings.weather = 1
	app.settings.views[0] = Vector3(40,36,9)
	app.start(g)
	var before := Main.SaveSlot.serialize(g)
	var view := Vector3(50,36,8.5)
	var args := OS.get_cmdline_user_args()
	if args and DisplayServer.get_name() != "headless":
		directory = args[0]
		assert(DirAccess.make_dir_recursive_absolute(directory) == OK)
	for level in 4:
		await switch_profile(level)
		for style in 2:
			app.command("settings")
			for i in 2:
				if app.settings.style_mode != style:
					app.command("style_mode")
			app.command("back")
			app.command("back")
			for i in 4:
				update_tree(view)
				await process_frame
			assert(app.scene.active_style() == ("C" if style else "B"))
			if directory:
				await RenderingServer.frame_post_draw
				var filename := directory.path_join("profile-%d-%d.jpg"%[level,style])
				assert(root.get_texture().get_image().save_jpg(filename,.94) == OK)
			print("GROVE25 hot ", level," ",app.scene.active_style()," ",app.scene.models[target].get_meta("tree_render"))
	assert(Main.SaveSlot.serialize(g) == before)
	g.clock = .02
	app.scene.update_view(0.,false)
	var sun := app.scene.sun.get_base()
	for i in 48:
		var moon := i not in range(24,33)
		app.scene.climate.atmosphere.preset.sun = moon
		if i in [24,33]:
			app.scene.lighting()
		var t := minf(1.,i/40.)
		update_tree(Vector3(50 + t * 360, 36., 10.5 + 4.5*sin(TAU*t)))
		assert(app.scene.sun.visible and app.scene.sun.shadow_enabled and app.scene.sun.get_base() == sun)
		assert((app.scene.sun.light_energy > 0) == moon)
		await record()
	print("GROVE25 ULTRA C moon on/off/on, frame ",frames)
	g.clock = .49
	app.scene.style_mode = 0
	app.scene.update_view(0.,false)
	view = Vector3(-120,41,7.)
	var cuts := 0
	for i in 115:
		g.advance_time(.1,false)
		if app.pending_strike:
			app.advance_strike(.1)
		elif i > 5 and not g.recovery and target not in g.removed:
			app.interact("collect")
			assert(app.pending_strike)
			cuts += 1
		update_tree(view)
		await record()
		if target in g.removed:break
	assert(target in g.removed and target in g.island.stumps[cell])
	await hold(7)
	var source := g.drop_near()
	var first: int = g.inventory.get("ash",0)
	assert(source and source == app.ui.source_id)
	app.command("nearby")
	assert(app.screen == "loot")
	await hold(6)
	app.command("take/all")
	if app.screen == "loot":
		app.back()
	assert(g.inventory.ash > first and not g.drop_near())
	await hold(8)
	print("GROVE25 ",cuts," strikes at ",at," · ash picked up ",g.inventory.ash-first," frame ",frames)
	assert(app.write_game() == OK)
	var after := app.slot.read_game()
	assert(after and after.inventory.ash == g.inventory.ash)
	g = after
	app.start(g)
	update_tree(view)
	assert(g.island.stumps[cell].has(target))
	var old_chunk: WeakRef = weakref(app.scene.chunks[cell])
	g.position = Vector2.ZERO
	g.island.stream_around(g.position)
	app.scene.update_view(0.,false)
	await process_frame
	assert(not old_chunk.get_ref() and not g.island.stumps.has(cell))
	g.position = SPOT
	g.island.stream_around(SPOT)
	app.scene.update_view(0.,false)
	update_tree(view)
	assert(g.island.stumps[cell].has(target))
	assert(app.scene.chunks[cell].get_node_or_null("Cut"))
	g = Main.SaveSlot.new().decode_text(before)
	app.start(g)
	update_tree(view)
	assert(not g.island.stumps.has(cell) and g.nearest() == target)
	print("GROVE25 OK · reload, unload, revisit, restore earlier save · shadow checks ",seen)
	app.free()
	quit()
