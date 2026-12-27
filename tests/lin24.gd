extends SceneTree
## Same route, clock and exposure as tests/lens24.gd, house. Check
## actual projected player positions while Lin walks across the guild.
const Main:=preload("res://main.gd")
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var g:=Main.Journey.new("Парус",7,true)
	var app:=Main.new()
	var save:=OS.get_cmdline_user_args()
	g.guide.configure(false)
	VDQuality.simulate_mobile=true
	g.encounter.mode=0
	g.vitals.mode=0
	assert(g.origin.begin(g,"haven"))
	g.clock=.49
	var room:Transform3D=g.town.transforms.guild
	var at:=room*Vector3(0.,0.,9.)
	var dest:=room*Vector3(0.,0.,1.4)
	g.position=g.town.center+Vector2(at.x,at.z)
	var goal:=g.town.center+Vector2(dest.x,dest.z)
	g.town.align(g.position)
	g.island.stream_around(g.position)
	app.slot=Main.SaveSlot.new("user://lin24.json")
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.weather=1
	app.settings.style_mode=2
	app.settings.views[0]=Vector3(-42,37,13.4)
	app.start(g)
	for i in 8:
		app.scene.update_view(.1,false)
		await process_frame
	var checked:=0
	var courier:=0
	var errors:=0
	for i in 28:
		app.scene.views[0]=Vector3(-73,50,12.5)
		var prev:=g.position
		for n in 2:
			var to:=goal-g.position
			if to.length()<.05:break
			g.walk(to.normalized().rotated(PI/4),minf(.046,to.length()/3.7))
		g.advance_time(.1,g.position!=prev)
		app.scene.update_view(.1,g.position!=prev)
		app.refresh_hud()
		await process_frame
		var b:=app.ui.nearby
		if b.visible and not b.disabled and app.ui.nearest_action in ["news","speak"]:
			if b.text.begins_with("Лин"):courier+=1
			var hero:=app.scene.hero.global_position
			var box:=b.get_global_rect()
			for elevation:float in [.8,1.3,1.73,2.01]:
				var point:=app.scene.camera.unproject_position(hero+Vector3.UP*elevation)
				if box.has_point(point):errors+=1
				checked+=1
		if save and i in [17,22,25]:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(save[0].path_join("lin%02d.jpg"%i),.95)==OK)
	print("Lin24 · ",checked," projections / ",courier," courier labels / ",errors," overlaps")
	app.free()
	quit(0 if checked>=4 and courier>0 and not errors else 2)
