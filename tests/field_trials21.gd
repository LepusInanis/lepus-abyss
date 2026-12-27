extends SceneTree
## Isolated profile. Screens are rendered by Main, with a test-only caption.
## Only the initial conditions of each trial are fixtures. Health, attack
## outcomes, warnings, deaths, disk writes and revival run through Main.
const Main:=preload("res://main.gd")
const G:=Main.Journey
var g:=G.new("Лагуна",2)
var app:=Main.new()
var label:=Label.new()
var directory:=""
var frames:=0
var errors:=0
var tag:=""

func _initialize()->void:run.call_deferred()

func check(ok:bool, reason:String)->void:
	if ok:return
	push_error(reason)
	errors+=1

func frame()->void:
	if directory:
		await RenderingServer.frame_post_draw
		var picture:=root.get_texture().get_image()
		check(picture.save_jpg(directory.path_join("p%04d.jpg"%frames),.88)==OK,"frame")
	else:await process_frame
	frames+=1

func hold(n:int)->void:
	for i in n:await frame()

func caption(title:String)->void:
	tag=title
	label.text=title
	print(frames," · ",title)

func mortality()->void:
	g.inventory.flask=1
	for i in range(1,7):
		var v:=g.vitals
		v.mode=1
		v.health=1.2
		if i in [1,6]:v.food=0
		if i in [2,6]:v.water=0
		if i==3:v.fatigue=100
		if i==4:
			v.chill=1
			v.temperature=-18
			v.wet=.87
		if i==5:
			v.heat=1
			v.temperature=46
		caption("Проверка %d/6  ·  %s"%[i,v.CAUSES[i]])
		app.next_climate=10
		app.refresh_hud()
		check(v.warning()!="" and app.ui.danger.visible,"warning")
		for n in 26:
			for sub in 3:
				if app.screen=="play":app._physics_process(.05)
			if app.screen=="death":break
			label.text="%s\nОЗ %.2f   ·   отдача %d %%"%[tag,v.health,roundi(v.efficiency()*100)]
			await frame()
		var saved:=app.slot.read_game()
		label.text=tag
		check(saved and not app.slot.recovered and saved.vitals.health==0 and saved.vitals.cause==v.CAUSES[i] and app.screen=="death","cause or disk")
		print("  ",v.cause," · ",app.screen," · reload ",saved!=null)
		await hold(7)
		app.command("respawn")
		check(app.screen=="play" and g.vitals.health>0 and g.inventory.flask==1,"revive")
		label.text="Возрождение  ·  фляга ×%d"%g.inventory.flask
		await hold(3)
	var v:=g.vitals
	v.mode=0
	v.food=0
	v.water=0
	v.fatigue=100
	var health:=v.health
	caption("Спокойный режим  ·  ОЗ %.0f"%health)
	for n in 9:
		for i in 3:app._physics_process(.05)
		await frame()
	check(v.health==health and not v.warning(),"calm")

const KIT:=["armor.hood","armor.cloak","armor.cuirass_leather","armor.pauldrons_leather","armor.bracers","armor.greaves_iron","boots"]
var enemies:Array[G.Ecology.Creature]=[]

func reset_trial(kind:String,count:int,weapon:String,armor:bool)->void:
	if app.screen=="death":app.command("respawn")
	g.encounter.cancel()
	for a in enemies:
		a.pos=a.home
		a.absent=0
		a.alarm=0
		a.health=a.max_health()
	enemies.clear()
	g.position=Vector2.ZERO
	g.direction=Vector2.RIGHT
	g.encounter=G.Encounter.new()
	g.encounter.mode=2
	g.vitals=G.Vitals.new()
	g.vitals.mode=1
	g.inventory={"sword":1,"shield":1,"wood":0,"stone":0,"bag.field":1}
	g.cargo=G.Cargo.new()
	if armor:
		for id in KIT:
			g.inventory[id]=1
			check(not g.cargo.dress(id,g.inventory,{}),"armour "+id)
	g.apply_stats()
	check(g.equip(weapon),"equip")
	if kind=="bandit":g.ecology.open_frontier()
	# Standardise the number of opponents without suppressing the AI of
	# participating animals. Keep the population indices and save shape.
	for a in g.ecology.animals:a.absent=100.
	for a in g.ecology.animals:
		if a.kind!=kind or a.elite:continue
		if a.regional:
			g.island.stream_around(a.home)
			var found:=false
			for n in 160:
				var at:=a.home+Vector2.RIGHT.rotated(n*2.39996)*sqrt(float(n))*.48
				var start:=at-Vector2.RIGHT
				if not g.island.clear_at(start,.58) or not g.island.clear_at(at,.58):continue
				if not g.encounter.clear_path(g.ecology,g.site,start,at):continue
				g.position=start
				found=true
				break
			if not found:continue
		a.pos=g.position+g.direction.rotated(enemies.size()*.75)
		a.absent=0
		a.health=a.max_health()
		g.ecology.halt(a,"idle")
		a.alarm=6.
		a.dir=a.pos.direction_to(g.position)
		enemies.append(a)
		if enemies.size()==count:break
	check(enemies.size()==count,"opponents")
	if kind=="bandit" and enemies:
		print("Road · ",g.position," → ",enemies[0].pos," home ",enemies[0].home,
			" · ",g.encounter.clear_path(g.ecology,g.site,g.position,enemies[0].pos))
	g.island.stream_around(g.position)
	g.ecology.ticks+=1
	g.update_temperature(1)
	app.next_climate=1
	app.scene.replace_hero(g.look)
	app.scene.update_view(0,false)
	app.resume()
	app.ui.message.hide()
	app.refresh_hud()

func combat(title:String,kind:String,count:int,weapon:String,armor:bool,method:String="strike")->Array:
	reset_trial(kind,count,weapon,armor)
	caption(title)
	var c:=g.encounter
	var v:=g.vitals
	var answered:=false
	var minimum:=100.
	var seconds:=0.
	var hits:=0
	var avoided:=false
	var initiated:=false
	var opening:=false
	await hold(3)
	for i in 90:
		for sub in 3:
			if method=="strike" or (method=="counter" and (c.opening>0 or answered)):
				if c.target<0 and c.recovery<=0 and not c.guard and v.stamina>=c.cost(c.Arsenal.WEAPONS[weapon].cost,v):
					app.command("strike")
					if c.charged:answered=true
			elif not initiated and c.warning>=0:
				if method=="counter" and c.countdown<=.38:
					app.command("block")
					initiated=true
				elif method in ["lane","side"] and c.countdown<=.18:
					# With a neutral joystick Main dodges opposite the facing.
					g.direction=Vector2.RIGHT if method=="lane" else Vector2.DOWN
					app.command("evade")
					initiated=true
			app._physics_process(.05)
			hits+=int(c.landed)
			opening=opening or c.opening>0
			minimum=minf(minimum,v.stamina)
			seconds+=.05
			if app.screen=="death":break
		label.text=tag+"\n%.1f с   ·   ОЗ %.0f   ·   Энергия %.0f"%[seconds,v.health,v.stamina]
		await frame()
		if v.health<=0 or enemies.all(func(a):return a.absent>0):break
		if method in ["lane","side"] and initiated and seconds>=1.75:
			avoided=v.health==100
			break
	var outcome:=[roundi(v.health),roundi(minimum),hits,seconds,opening,answered,avoided]
	print("  ",outcome," · ",v.cause," · ",app.screen)
	if app.screen=="death":
		check(v.cause==v.CAUSES[7],"death cause")
		var saved:=app.slot.read_game()
		check(saved and not app.slot.recovered and saved.vitals.health==0 and saved.vitals.cause==v.CAUSES[7],"combat disk")
	await hold(6)
	return outcome

func bouts()->void:
	var fists:=await combat("Волк   ·   без оружия","wolf",1,"fists",false)
	var blade:=await combat("Волк   ·   меч","wolf",1,"sword",false)
	var geared:=await combat("Волк   ·   меч и броня","wolf",1,"sword",true)
	var pack:=await combat("Два волка   ·   меч","wolf",2,"sword",false)
	var back:=await combat("Кабан   ·   назад по линии","boar",1,"sword",false,"lane")
	var side:=await combat("Кабан   ·   в сторону","boar",1,"sword",false,"side")
	var counter:=await combat("Кабан   ·   блок и ответ","boar",1,"sword",false,"counter")
	check(fists[0]==0 and blade[0]>0 and geared[0]>blade[0] and pack[0]<blade[0],"baseline")
	check(not back[6] and side[6] and counter[5],"timing")

func roadside()->void:
	var boar:=await combat("Кабан   ·   без оружия","boar",1,"fists",false)
	check(boar[0]==0,"boar")

func outlaw()->void:
	var bare:=await combat("Разбойник   ·   без оружия","bandit",1,"fists",false)
	# Compare control of the encounter at the same 13.5 s horizon. A forced
	# player death is not a requirement. Guard and withdrawal change timing.
	var held:=enemies.size()==1 and enemies[0].absent==0
	var sword:=await combat("Разбойник   ·   меч","bandit",1,"sword",false)
	var won:=enemies.size()==1 and enemies[0].absent>0
	check(held and won and bare[2]>0 and sword[2]>0 and bare[0]<sword[0]
		and bare[1]<sword[1] and bare[3]>sword[3],"road encounters")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless":directory=args[0]
	var mode:="all" if args.size()<2 else args[1]
	if mode in ["road","outlaw"]:g=G.new("Дорога",2)
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://field21-"+mode+".json")
	g.guide.configure(false)
	app.settings.activate(1)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-27,43,7.3)
	app.start(g)
	var layer:=CanvasLayer.new()
	layer.layer=40
	root.add_child(layer)
	layer.add_child(label)
	label.position=Vector2(21,114)
	label.add_theme_color_override("font_outline_color",Color("#150d1d"))
	label.add_theme_constant_override("outline_size",7)
	label.add_theme_font_size_override("font_size",20)
	if mode in ["survival","all"]:await mortality()
	if mode in ["combat","all"]:await bouts()
	if mode=="road":await roadside()
	if mode=="outlaw":await outlaw()
	print("Field21 · ",frames," frames, failures ",errors)
	app.queue_free()
	await process_frame
	quit(int(errors>0))
