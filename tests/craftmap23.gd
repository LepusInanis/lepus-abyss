extends "res://tests/work21_movie.gd"
## Repeat one assay, then the same assay after purchasing a talent.
## The laboratory, four ingredients and precisely one talent point are fixtures.
var second_pointer:=ColorRect.new()

func brew(expected:int)->void:
	var g:=app.game
	app.book("craft","brew_tide")
	await frames(3)
	app.command("craft")
	await frames(2)
	for point:Vector2 in [Vector2(331,145),Vector2(120,145),Vector2(541,292),Vector2(73,296),Vector2(541,292),Vector2(73,298),Vector2(541,292),Vector2(541,292)]:
		await tap(point,1)
		await frames(2)
	assert(not g.order and g.inventory.get("elixir.tide.prime",0)==expected)
	await frames(5)
	app.command("resume")
	await frames(2)

func point_at(id:int,p:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.position=p
	e.index=id
	e.pressed=pressed
	root.push_input(e,true)
	var marker:=dot if not id else second_pointer
	marker.position=p-marker.size*.5
	marker.visible=pressed

func drag_at(id:int,p:Vector2,d:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.position=p
	e.relative=d
	e.index=id
	root.push_input(e,true)
	var marker:=dot if not id else second_pointer
	marker.position=p-marker.size*.5

func explore()->void:
	var graph:=app.ui.graph
	var center:=graph.get_global_rect().get_center()
	var origin:=graph.zoom
	point_at(0,center-Vector2(60,0),true)
	point_at(1,center+Vector2(60,0),true)
	for i in range(1,7):
		drag_at(0,center-Vector2(60+18*i,0),Vector2(-18,0))
		drag_at(1,center+Vector2(60+18*i,0),Vector2(18,0))
		await frames(1)
	point_at(0,center-Vector2(168,0),false)
	point_at(1,center+Vector2(168,0),false)
	assert(graph.zoom>origin)
	var previous:=graph.offset
	point_at(0,center,true)
	for i in range(1,7):
		drag_at(0,center+Vector2(20,12)*i,Vector2(20,12))
		await frames(1)
	point_at(0,center+Vector2(120,72),false)
	assert(graph.offset.distance_to(previous)>100)
	var line:LineEdit
	for control in app.ui.panel.get_children():
		if control is LineEdit:line=control
	assert(line)
	for text:String in ["Мер","Мерная","Мерная колба"]:
		line.text=text
		line.text_changed.emit(text)
		await frames(3)
	assert(graph.match_count==1 and app.ui.talent_id=="decant")
	await frames(3)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args:folder=args[0]
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://craftmap-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality=0
	app.settings.detailed=false
	var layer:=CanvasLayer.new()
	root.add_child(layer)
	layer.layer=124
	for marker:ColorRect in [dot,second_pointer]:
		layer.add_child(marker)
		marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
		marker.color=Color(1,1,1,.62)
		marker.size=Vector2(23,23)
		marker.hide()
	var g:=Main.Journey.new("Свет",3,true)
	g.guide.configure(false)
	g.encounter.mode=1
	g.inventory.merge({"berry":2,"wheat":2},true)
	g.site.add("lab",Vector2(0,2),0)
	var r:=g.skills.rpg
	r.earn("alchemist",r.threshold(1,"alchemist"))
	app.start(g)
	await frames(3)
	await brew(1)
	assert(r.available("alchemist")==1)
	app.command("break/open")
	app.command("hero/tracks")
	await frames(5)
	var tracks:=r.SOURCES.keys()
	tracks.erase("alchemist")
	tracks.append("alchemist")
	var count:=0
	for key:String in tracks:
		app.command("tree_for/"+key)
		await frames(5)
		var graph:=app.ui.graph
		assert(app.ui.path_id==key and graph.ids.size()>0)
		count+=graph.ids.size()
		print("Map ",key," · ",graph.ids.size()," ",graph.stats)
	assert(count==r.TREE.size())
	for id:String in r.TREE:
		assert(id in app.ui.PERK_ART)
	await explore()
	app.command("invest/decant")
	await frames(6)
	assert(r.rank("decant")==1 and not r.available("alchemist"))
	app.command("resume")
	await brew(3)
	var saved:=app.slot.read_game()
	assert(saved and saved.inventory["elixir.tide.prime"]==3 and saved.skills.rpg.rank("decant")==1)
	print("Craftmap23 movie OK · ",tracks.size()," maps · ",count," talents · 1 + 2 flasks · ",number," frames")
	app.free()
	layer.free()
	quit()
