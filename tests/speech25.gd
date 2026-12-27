extends "res://tests/field_trials21.gd"

func finger(position:Vector2,pressed:bool)->void:
	var event:=InputEventScreenTouch.new()
	event.index=3
	event.pressed=pressed
	event.position=position
	root.push_input(event,true)

func check_view(note:String)->void:
	var ui:=app.ui
	var line:=ui.message
	var panel:=ui.quick
	var box:=line.get_rect()
	var holes:=app.notice_bounds()
	var now:=panel.get_global_rect()
	now.position-=ui.frame.global_position
	check(line.visible and not box.intersects(now),"clear bar "+note)
	check(Rect2(Vector2.ZERO,ui.frame.size).encloses(box),"offscreen "+note)
	check(line.get_line_count()<=line.get_visible_line_count(),"clipped "+note)
	check(app.notices.available(box,holes),"occupied "+note+" "+str(box))
	var point:=line.get_global_rect().get_center()
	finger(point,true)
	check(3 in app.orbit.fingers,"touch through "+note)
	finger(point,false)

func visit(i:int)->void:
	var route:=g.town.streets.sample(i,g.clock)
	g.position=g.town.center+route.at+Vector2(-1,0)
	g.town.align(g.position)
	for j in 3:
		app.scene.update_view(.1,false)
		await process_frame
	app.refresh_hud()
	print("Speaker · ",app.ui.focus_key," ",app.ui.nearby.text," ",g.position)
	check(app.ui.focus_key=="news/"+str(i),"context")
	app.command("nearby")

func first_job(who:String,op:String)->void:
	var spot:Vector2=preload("res://tests/apprentice23.gd").APPROACH[who]
	var where:Vector3=g.town.transforms.guild*Vector3(spot.x,0,spot.y)
	g.position=g.town.center+Vector2(where.x,where.z)
	g.town.align(g.position)
	app.scene.update_view(0.,false)
	app.refresh_hud()
	check(app.ui.focus_key=="speak/"+who,"guild "+who+" "+app.ui.focus_key)
	app.command("nearby")
	check(app.screen=="orders","orders")
	app.command("contract/view/registry")
	await hold(5 if directory else 1)
	app.command("contract/"+op+"/registry")
	check(g.contracts.state("registry")== (1 if op=="accept" else 2),"registry "+op)
	await hold(6 if directory else 1)
	app.command("back")

func run()->void:
	if DisplayServer.get_name()!="headless":directory=OS.get_cmdline_user_args()[0]
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://speech25.json")
	g=G.new("Парус")
	g.guide.configure(false)
	g.encounter.mode=1
	check(g.origin.begin(g,"haven"),"haven")
	g.clock=(18.*60+23.1)/1440.
	app.settings.activate(1)
	app.settings.weather=1
	app.start(g)
	var ui:=app.ui
	var q:=app.notices
	await visit(19)
	var actual:=q.current()
	check(actual.begins_with("Вей"),"Vei")
	await process_frame
	app.show_notice(.01)
	check_view("Вей")
	for i in 12:
		app.scene.update_view(.1,false)
		app.show_notice(.1)
		await frame()
	app.command("pack")
	await hold(5)
	app.command("pack")
	app.show_notice(.01)
	check(app.screen=="play" and actual==q.current(),"return to HUD")
	app.pause_game()
	await process_frame
	app.command("resume")
	check(app.screen=="play" and actual==q.current(),"pause")
	app.command("lesson/start/wild")
	check(app.screen=="lesson","open lesson")
	await process_frame
	app.back()
	check(app.screen=="play" and actual==q.current(),"lesson")
	await visit(0)
	var other:=g.town.news(g,0)
	check(other and q._waiting.size()==1,"second speech")
	for i in 10:
		g.encounter.loot.drop(g.position,{"wood":1})
		app.open_loot(g.drop_near())
		if i==0:await hold(8 if directory else 1)
		app.command("take/all")
		check(app.screen=="play" and g.inventory.wood==i+1,"pickup")
		await process_frame
	await first_job("notice","accept")
	await first_job("warden","deliver")
	check(g.market.purse==16,"payment")
	app.toast("Опасность! Смена караула")
	check(q.current()==actual and q._waiting.size()==4 and q._waiting[0].urgent,"priority")
	var played:=PackedStringArray([actual])
	for i in 145:
		app.scene.update_view(.1,false)
		app.show_notice(.1)
		if played[-1]!=q.current():played.append(q.current())
		if q.current() and ui.stair_marker.visible:
			check(not ui.message.get_rect().intersects(ui.stair_marker.get_rect()),"keep stairs free")
		await frame()
	print("SPEECH25 · ",played)
	check(played.size()>=5 and played[1].begins_with("Опасность") and played[2]==other and played[3]=="Подобрано · Дерево ×10" and played[4]=="✓ Первая доставка · +16 мон.","order")
	q.reset()
	app.toast("Ошибка сохранения")
	app.toast(actual,true)
	for i in 200:app.toast("Нажатие "+str(i))
	check(q._waiting.size()==q.MAX_PENDING and q._waiting[0].note==actual,"preserve")
	q.reset()
	app.toast(actual+" Не опаздывайте к воротам. До закрытия лавки можно успеть в кузницу и трактир.",true)
	for extent:Vector2i in [Vector2i(1536,690),Vector2i(1280,720),Vector2i(1024,768)]:
		root.size=extent
		await process_frame
		for scale_factor in 3:
			for layout in 3:
				app.settings.hud_size=scale_factor
				app.settings.lefty=layout==1
				app.settings.layout.items.hotbar=[{"dx":0.,"dy":0.,"s":1.},{"dx":.12,"dy":-.18,"s":1.},{"dx":0.,"dy":-.9,"s":1.15}][layout]
				app.resume()
				await process_frame
				app.show_notice(.001)
				await process_frame
				app.show_notice(.001)
				check_view(str([extent,scale_factor,layout]))
	app.start(g)
	check(q.current()=="" and not q._waiting,"clear queue")
	print("SPEECH25 · 27 layouts · frames ",frames," errors ",errors)
	label.free()
	app.free()
	var stop:=Time.get_ticks_msec()+180
	while Time.get_ticks_msec()<stop:
		OS.delay_msec(8)
		await process_frame
	quit(int(errors>0))
