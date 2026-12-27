extends SceneTree

# Low-overhead render of the real controls on controlled station fixtures.
const Journey := preload("res://modules/game/journey.gd")
const UI := preload("res://modules/ui/interface.gd")
const Board := preload("res://modules/ui/production.gd")

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	var g := Journey.new("Пламя",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.inventory.merge({"wood":12,"stone":3,"ingot":2,"copper":1,"meat":1},true)
	g.site.add("forge",Vector2(1,1),0)
	g.site.add("furnace",Vector2(-1,1),0)
	g.site.add("fire",Vector2(0,-1),0)
	assert(not g.tend("fuel") and not g.tend("light"))
	g.workshop.tools.axe = {"grade":0,"left":31}
	g.skills.award("craft",8)
	var ui := UI.new()
	root.add_child(ui)
	var captures := {"sword":"strike","copper_ring":"cool","game_stew":"simmer"}
	for id: String in captures:
		assert(g.begin_order(id))
		for step in 12:
			var w := g.workpiece
			if w.current()==captures[id]:
				break
			if w.heating:
				w.tick(1.9)
			assert(g.step_order(0,w.current())=="В работе")
		var board := Board.new()
		board.open(ui,g)
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		assert(frame.save_jpg("res://docs/screenshots/work16-"+id+".jpg",0.94)==OK)
		g.cancel_order()
	print("Work16 rendered forge, casting and kitchen")
	ui.queue_free()
	await process_frame
	quit()
