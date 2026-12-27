extends SceneTree
const Main:=preload("res://main.gd")
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var app:=Main.new()
	app.slot=Main.SaveSlot.new("user://street23.json")
	root.add_child(app)
	app.set_physics_process(false)
	var g:=Main.Journey.new("Штиль")
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	g.clock=.33
	app.start(g)
	var coast:=g.island.land
	var service:={}
	var spoken:=false
	var district:=g.town.streets
	var peak:=0
	var renderer:=app.scene.residents
	for i in district.ROUTES.size():
		var second:float=district.ROUTES[i][7]+5
		var state:=district.sample(i,second/480.)
		g.clock=fposmod(second/480.,1.)
		g.position=state.at+coast.CITY+Vector2(.065,0)
		g.town.align(g.position)
		for j in 3:
			app.scene.update_view(.1,false)
			await process_frame
		assert(renderer.neighbours.has(i),str([i,state]))
		peak=maxi(peak,renderer.neighbours.size())
		for key:int in renderer.neighbours:service[key]=true
		var prompt:=g.town.street_prompt(g)
		if prompt:
			var news:=g.town.news(g,str(prompt.id).to_int())
			assert(news)
			spoken=true
		var args:=OS.get_cmdline_user_args()
		if args and i in [3,0,9,15] and DisplayServer.get_name()!="headless":
			g.position+=Vector2(-3,3)
			app.scene.update_view(.12,false)
			app.refresh_hud()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(args[0].path_join("look%d.jpg"%i))
	g.position=Vector2.ZERO
	app.scene.update_view(.1,false)
	assert(not renderer.neighbours and spoken)
	print("Street23 · ",service.size()," models, peak ",peak,", unloaded on return to island")
	app.queue_free()
	await process_frame
	quit()
