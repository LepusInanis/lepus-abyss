extends SceneTree
## World map uses actual HUD commands, no special mode in production.
const Main:=preload("res://main.gd")
var app:=Main.new()
func _initialize()->void:
	run.call_deferred()

func snap(id:String)->void:
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if OS.get_cmdline_user_args():
		var image:=root.get_texture().get_image()
		assert(image.save_png(OS.get_cmdline_user_args()[0].path_join(id+".png"))==OK)

func run()->void:
	app.slot=Main.SaveSlot.new("user://chart20.json")
	root.add_child(app)
	app.set_physics_process(false)
	var g:=Main.Journey.new("Чайка",4,true)
	g.guide.configure(false)
	const land:=Main.Journey.Island.Land
	var ui:=app.ui
	app.start(g)
	var mini:=ui.mini
	for button in [ui.hud_parts.status,ui.hud_parts.menu,ui.clock]:
		assert(not mini.get_global_rect().intersects(button.get_global_rect()))
	var prev:=g.position
	var yaw:=app.scene.yaw
	await snap("field")
	mini.get_parent().pressed.emit()
	assert(app.screen=="chart")
	var map:=ui.atlas_view
	assert(map.known(Vector2(15,0)) and not map.known(land.RUIN) and not map.found(land.RUIN))
	app.command("atlas/book")
	assert(not ui.atlas_view.species)
	app.command("atlas/species/deer")
	assert(not ui.atlas_view.species)
	app.command("atlas/book")
	app.command("atlas/in")
	map.move(Vector2(116,23))
	var mark:=map.center.round()
	app.command("atlas/pin")
	assert(g.island.flags==[mark] and app.slot.read_game().island.flags==[mark])
	app.command("atlas/center")
	assert(map.center==g.position)
	app.command("back")
	assert(app.screen=="play" and app.scene.yaw==yaw and g.position==prev)
	var path:=[Vector2(-37,0),land.JUNCTION,land.TURN,land.WEST,land.CITY+Vector2(-8,5)]
	for point:Vector2 in path:
		for n in 1000:
			var offset:=point-g.position
			if offset.length()<.08:break
			g.walk(offset.normalized().rotated(PI/4),minf(.05,offset.length()/3.7))
		# The first leg may require detouring around an island tree.
		if g.position.distance_to(point)>=.08:
			var trail:=preload("res://tests/path16.gd").route(g,point)
			for t:Vector2 in trail:
				for i in 600:
					var gap:=t-g.position
					if gap.length()<.08:break
					g.walk(gap.normalized().rotated(PI/4),minf(.05,gap.length()/3.7))
		assert(g.position.distance_to(point)<.08,str(g.position))
		app.scene.update_view(0,true)
		app.refresh_hud()
		await snap("sector"+str(path.find(point)))
	g.discover("deer","seen",Vector2(-18,-10))
	g.discover("deer","rumour",Vector2(-160,-70))
	assert(g.at_market())
	app.command("chart")
	app.command("atlas/book")
	app.command("atlas/species/deer")
	assert(ui.atlas_view.species=="deer")
	assert(ui.atlas_view.knowledge("deer").fact and ui.atlas_view.knowledge("deer").story)
	await snap("tide")
	app.command("atlas/out")
	app.command("atlas/out")
	ui.atlas_view.move(Vector2(0,-130))
	await snap("range")
	assert(ui.atlas_view.known(land.JUNCTION) and not ui.atlas_view.found(land.RUIN))
	app.back()
	assert(app.screen=="play")
	assert(app.slot.write(g)==OK)
	var loaded:=app.slot.read_game()
	assert(loaded and loaded.island.flags==[mark] and loaded.skills.surveyed==g.skills.surveyed)
	print("Chart20 · minimap, hidden sites, mixed sources, pan/zoom, flags, shore walk and reload OK")
	app.queue_free()
	await process_frame
	quit()
