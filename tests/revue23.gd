extends SceneTree
## Continuous client demonstration. The test prepares the items, two
## sample quality values and a start at the quay. Change only the model
## between chapters. Equip, walk, consume inventory space, take off,
## discard, split, pick up and save through the production client.
const Main:=preload("res://main.gd")
const G:=Main.Journey
const FIGURES:=[
	["draconid","m","Драконид",1,.88,"armor.scale","armor.sabatons","copper_sword"],
	["draconid","f","Драконид",0,.32,"armor.mail","boots","steel_sabre"],
	["lepus","m","Лепус",0,.12,"shirt","boots","steel_spear"],
	["lepus","f","Лепус",1,.68,"armor.gambeson","armor.sandals","warpick"],
	["human","m","Человек",1,1.,"armor.cuirass_leather","boots","steel_sword"],
	["human","f","Человек",0,.0,"armor.scale","armor.sabatons","steel_sabre"]]
var app:=Main.new()
var g:=G.new("Соляная гряда",5,true)
var directory:=""
var frames:=0
var title:=Label.new()
var moving:=0.

func _initialize()->void:
	run.call_deferred()

func hold(n:int)->void:
	title.visible=app.screen=="play"
	for i in n:
		if app.screen=="play":
			for j in 4:
				var pos:=g.position
				app._physics_process(.05)
				moving+=g.position.distance_to(pos)
		if directory:
			await RenderingServer.frame_post_draw
			var shot:=root.get_texture().get_image()
			assert(shot.save_jpg(directory.path_join("p%04d.jpg"%frames),.895)==OK)
		else:await process_frame
		frames+=1

func action(op:String,n:int)->void:
	app.command(op)
	await hold(n)

func turn(n:int)->void:
	app.command("break/open")
	var hero:=app.ui.frame.find_child("DressedHero",true,false) as TextureRect
	assert(hero)
	for i in n:
		hero.set("zoom",.98)
		hero.set("yaw",-.71+1.57*i/(n-1))
		hero.call("refresh")
		await hold(1)
	app.command("resume")

func show(id:String,n:int)->void:
	for slot:String in g.cargo.cells:
		if g.cargo.cells[slot][0]==id:
			assert(g.cargo.cells[slot][1]>0)
			await action("cell/"+slot,n)
			assert(app.ui.from_slot==slot)
			return
	assert(false,"missing "+id)

func march(axis:float)->void:
	var old:=moving
	app.controls.drive(Vector2(0,axis))
	await hold(9)
	app.controls.reset()
	assert(moving-old>1.5,str([g.position,moving-old]))

func fit(i:int)->void:
	var row:Array=FIGURES[i]
	var id:=StringName(row[0])
	var shape:=VDRaces.default_appearance(id)
	shape.height=VDRaces.RACES[id].height[row[3]]
	shape.build=row[4]
	g.identity.appearance=shape
	g.identity.race=row[0]
	g.identity.hero_name=row[2]+" · "+("м" if row[1]=="m" else "ж")
	g.identity.style.sex=row[1]
	g.identity.style.layers=true
	title.text="%d / 6   ·   %s\nРост ×%.2f   ·   Сложение %d %%"%[i+1,g.identity.hero_name,shape.height,roundi(shape.build*100)]
	app.scene.replace_hero(g.look)
	app.refresh_hud()
	print("model ",frames," · ",g.identity.hero_name," ",shape.height," · ",row[5]," ",row[6]," ",row[7])
	assert(g.hand=="axe" and g.cargo.worn=={"back":"bag.field"})
	await hold(2)
	await turn(8)
	await march(-.57)
	await action("pack",2)
	for key:String in [row[5],row[6]]:
		await show(key,7 if i<2 else 4)
		await action("outfit",2)
		assert(key in g.cargo.worn.values())
	await show(row[7],9 if i<2 else 5)
	await action("quick_equip",2)
	assert(g.hand==row[7])
	await action("resume",2)
	await turn(10)
	await march(.57)
	await action("pack",1)
	for area:String in [Main.Card.slot(row[5]),"feet"]:
		await action("cell/wear:"+area,2)
		await action("unequip",2)
		assert(not area in g.cargo.worn)
	await show("axe",4)
	await action("quick_equip",1)
	await action("resume",2)
	assert(g.hand=="axe" and g.cargo.worn=={"back":"bag.field"})
	await turn(6)
	var restored:=app.slot.read_game()
	assert(restored and restored.identity.race==row[0] and restored.identity.style.sex==row[1])
	assert(restored.cargo.worn==g.cargo.worn and restored.hand=="axe")

func samples()->void:
	print("samples ",frames)
	title.text="Образцы   ·   Лунный камень\nЧастичный подбор"
	await action("pack",2)
	for item:String in ["berry","steel","moonstone"]:
		await show(item,9)
		print(item," · ",g.Data.RARITY[g.Data.rarity(item)])
		if item!="moonstone":app.command("cell/"+app.ui.from_slot)
	await action("split/half",4)
	await action("discard",7)
	assert(g.inventory.moonstone==8)
	await action("discard",3)
	assert(g.inventory.moonstone==4)
	await action("resume",5)
	var pile:=g.drop_near()
	assert(pile)
	app.open_loot(pile)
	await hold(3)
	await action("pick/moonstone",4)
	await action("count/up",3)
	await action("take/part",6)
	assert(g.inventory.moonstone==6)
	await action("take/all",4)
	assert(g.inventory.moonstone==8 and not g.drop_near())
	var restored:=app.slot.read_game()
	assert(restored and restored.inventory.moonstone==8 and not restored.drop_near())
	assert(restored.encounter.temper.steel_sabre==93 and restored.cargo.pieces["armor.scale@0"].temper==91)
	if app.screen!="play":app.command("resume")
	await action("pack",2)
	await show("moonstone",6)

func run()->void:
	if DisplayServer.get_name()!="headless":directory=OS.get_cmdline_user_args()[0]
	assert(not directory or DirAccess.dir_exists_absolute(directory))
	app.slot=Main.SaveSlot.new("user://revue23.json")
	g.guide.configure(false)
	g.encounter.mode=1
	g.position=G.Island.Land.CITY+Vector2(5,1.7)
	g.town.align(g.position)
	g.island.stream_around(g.position)
	g.inventory.merge({"berry":5,"steel":2,"moonstone":8})
	for row:Array in FIGURES:
		for i in range(5,8):g.inventory[row[i]]=1
	g.workshop.tools.axe={"grade":2,"left":109}
	g.offer_slot("axe")
	assert(g.equip("axe"))
	g.encounter.temper.steel_sabre=93
	g.cargo.pieces["armor.scale@0"]={"temper":91,"left":g.Cargo.limit_of("armor.scale")-5}
	g.cargo.sync(g.inventory,g.workshop.tools)
	assert(not g.cargo.problem(g.inventory,g.workshop.tools))
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(1)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-45,29,7)
	app.start(g)
	var layer:=CanvasLayer.new()
	layer.layer=40
	root.add_child(layer)
	layer.add_child(title)
	title.position=Vector2(22,120)
	title.add_theme_color_override("font_outline_color",Color("#160f21"))
	title.add_theme_constant_override("outline_size",7)
	title.add_theme_font_size_override("font_size",22)
	for i in FIGURES.size():await fit(i)
	await samples()
	print("Revue23 · ",frames," frames · walked ",moving," m · recovered ",g.inventory.moonstone)
	app.queue_free()
	await process_frame
	quit()
