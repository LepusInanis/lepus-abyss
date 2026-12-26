extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")
const District := Main.Journey.District
const Slot := Main.SaveSlot
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func checkpoint(d: District) -> void:
	var restored := District.restore(JSON.parse_string(JSON.stringify(d.encode(),"",true,true)))
	assert(restored, str(d.encode()))
	assert(restored.walk.position.is_equal_approx(d.walk.position))
	assert(is_equal_approx(restored.walk.elevation,d.walk.elevation))
	assert(restored.walk.climbing==d.walk.climbing)
	assert(restored.facing.is_equal_approx(d.facing))

func sync() -> void:
	app.scene.update_view(0,true)
	app.refresh_hud()

func go(id: String, x: float, z: float) -> void:
	var inn := app.scene.port
	var target: Vector3 = inn.state.transforms[id]*Vector3(x,0,z)
	for i in 120:
		var delta := target-inn.walk.position
		if delta.length()<0.018:
			break
		app.game.walk(Vector2(delta.x,delta.z).normalized().rotated(PI/4),minf(0.05,delta.length()/3.7))
	assert(inn.walk.position.distance_to(target)<0.05,id+" blocked at "+str(inn.walk.position)+" to "+str(target))
	sync()

func arrive(id: String) -> void:
	var d := app.game.town
	var door: Vector3 = d.views[id].portals[0].exit
	d.walk.position = d.transforms[id]*door
	d.walk.locate()
	app.game.position = app.game.island.Land.CITY+d.point()
	assert(not d.walk.room and not d.walk.blocked(d.walk.position),id)
	sync()
	assert(not is_instance_valid(app.ui.door_marker) or (not app.ui.door_marker.visible and not app.ui.stair_marker.visible))
	go(id,0,d.walk.plans[id].depth/2-0.62)
	assert(app.scene.port.active==id and app.ui.door_marker.visible)
	checkpoint(d)

func flights() -> void:
	var d := app.game.town
	for id: String in d.views:
		arrive(id)
		if d.walk.current.plan.has("stairs"):
			var st: Dictionary = d.walk.current.plan.stairs
			go(id,st.x,st.front+0.66)
			for f: float in [0.12,0.53,0.91]:
				go(id,st.x,lerpf(st.front,st.back,f))
				assert(d.walk.climbing and d.walk.level==int(f>=0.83))
				assert(d.workplaces().is_empty())
				checkpoint(d)
			go(id,st.x,st.back-0.62)
			assert(not d.walk.climbing and d.walk.level==1)
			checkpoint(d)
			for i in 14:
				sync()
				assert(not app.ui.door_marker.visible and app.ui.stair_marker.visible)
			go(id,st.x,st.front+0.66)
			assert(d.walk.level==0 and not d.walk.climbing)
			go(id,0,st.front+0.66)
		go(id,0,d.walk.plans[id].depth/2+1.78)
		assert(app.scene.port.loaded==-1 and app.scene.port.kits[id].inside.get_child_count()==0)

func streets(d: District) -> void:
	# Check that all outdoor doorsteps are connected to the spawn around the fountain.
	var targets := {}
	for id: String in d.views:
		targets[id] = d.transforms[id]*d.views[id].portals[0].exit
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var seen := {Vector2i.ZERO:true}
	var cursor := 0
	while cursor<queue.size() and targets:
		var cell := queue[cursor]
		cursor += 1
		for dir: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.LEFT]:
			var next := cell+dir
			if seen.has(next):
				continue
			seen[next] = true
			var p := d.walk.position+Vector3(next.x,0,next.y)*0.36
			if maxf(absf(p.x),absf(p.z))>33 or d.walk.blocked(p):
				continue
			queue.append(next)
			for id: String in targets.keys():
				if p.distance_to(targets[id])<0.34:
					targets.erase(id)
	assert(targets.is_empty(),str(targets))

func denied(g: Main.Journey, station: String, key: String) -> void:
	var bag := g.inventory.duplicate()
	assert(g.town.station(station) and not g.station_ready(station) and app.ui.nearby.visible)
	app.open_station(station)
	assert(app.screen=="pack" and app.ui.station==station)
	assert(g.craft_problem(key)==g.Yard.DENIED and not g.begin_order(key))
	app.start_work(key)
	assert(app.screen=="pack" and not g.order and not g.jobs and g.inventory==bag)
	app.back()

func stations(g: Main.Journey) -> void:
	arrive("forge")
	denied(g,"forge","sword")
	g.market.purse=12
	g.workshop.tools.axe.left-=5
	app.open_station("forge")
	app.command("workshop_repair/axe")
	assert(g.workshop.tools.axe.left==g.Crafting.capacity(g.workshop.tools.axe) and g.market.purse==9)
	app.command("workshop_repair/axe")
	assert(g.market.purse==9)
	app.back()
	go("forge",0.6,1.91)
	go("forge",0.6,-1.02)
	go("forge",0.22,-1.02)
	denied(g,"furnace","crystal_hook")
	arrive("workshop")
	go("workshop",0,0)
	denied(g,"bench","glue")

func run() -> void:
	app.slot = Slot.new("user://district-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	var g := Main.Journey.new("Дом",3,true)
	g.guide.configure(false)
	for i in 16:
		var spot := Vector2(1.95,0).rotated(i*PI/8)
		if not g.site.problem(g.island,g.position,"camp",spot,0):
			g.site.add("camp",spot,0)
			break
	assert(g.sheltered())
	g.encounter.mode = 1
	g.inventory.merge({"wood":12,"ingot":2,"stone":8,"resin":1,"quartz":1},true)
	assert(Steps.craft(g,"axe0")=="" and Steps.craft(g,"pick0")=="")
	g.inventory.spear = 1
	g.inventory.sword = 1 # Gear fixture, unavailable at the public forge.
	g.inventory.shield = 1
	assert(g.equip("spear") and g.assign_slot(0,"spear"))
	for item: String in ["bag.pouch","armor.hood","bag.creel"]:
		g.inventory[item] = 1
		assert(g.cargo.dress(item,g.inventory,{})=="")
	g.position=g.island.Land.CITY+Vector2(0,3.73)
	app.start(g)
	assert(app.screen=="play" and not g.visit and g.town.city)
	assert(not g.gather() and g.cast(false) and g.town.rules.allowed("trade",Vector2.ZERO))
	assert(not g.town.rules.allowed("gather",Vector2(29,28)) and g.regions.allowed("gather",Vector2.ZERO))
	checkpoint(g.town)
	assert(app.write_game()==OK and app.slot.read_game(),"initial visit not restored")
	var outside := app.scene.profile
	app.command("higher")
	app.back()
	assert(app.scene.profile.y==minf(outside.y+5,58))
	streets(g.town)
	flights()
	stations(g)
	for variant in 2*VDRaces.IDS.size():
		var race := VDRaces.IDS[variant/2]
		var sex := "m" if variant%2==0 else "f"
		var profile := VDRaces.default_appearance(race)
		profile.height = VDRaces.RACES[race].height[1]
		profile.build = VDRaces.RACES[race].build[1]
		assert(g.identity.restore({"race":String(race),"name":"Лира","look":profile}))
		g.identity.style.sex = sex
		app.start(g)
		var model := app.scene.traveler.rig.model
		assert(model.scene_file_path.contains(String(race)+"_"+sex))
		for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			if part.name in ["Body","Worn"]:
				var top := part.get_aabb().end.y*model.scale.y
				for plan: Dictionary in g.town.views.values():
					assert(top<plan.portals[0].height*plan.scale)
		arrive("tavern")
		go("tavern",2.99,2.5)
		go("tavern",2.99,-2.43)
		var previous := app.scene.port.spot
		var mass := g.cargo.mass(g.inventory,g.workshop.tools)
		var contents := g.cargo.encode(g.inventory,g.workshop.tools).duplicate(true)
		app._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		var saved := app.slot.read_game()
		assert(saved and not app.slot.recovered and saved.town.walk.level==1)
		assert(saved.cargo.worn==g.cargo.worn and saved.hotbar==g.hotbar and saved.hand=="spear")
		assert(saved.identity.style.sex==sex)
		assert(saved.inventory.shield==1 and saved.identity.race==String(race))
		app.start(saved)
		g = saved
		assert(app.screen=="play" and app.scene.indoor and app.scene.port.spot.is_equal_approx(previous))
		assert(app.scene.traveler.attachment.get_bone_idx()>=0 and not app.scene.traveler.rig.model.get_meta("worn_meshes").is_empty())
		assert(g.cargo.mass(g.inventory,g.workshop.tools)==mass)
		assert(g.cargo.encode(g.inventory,g.workshop.tools)==contents)
		for id: String in g.cargo.worn.values():
			assert(app.scene.traveler.Rig.Studio.GEAR[id] in app.scene.traveler.rig.model.get_meta("worn_meshes"),id)
		for weapon: String in ["shield","sword","spear"]:
			assert(g.equip(weapon))
			sync()
			assert(app.scene.traveler.held_weapon==weapon and app.scene.traveler.attachment.get_bone_idx()>=0)
		assert(not g.station_ready("fire"))
		go("tavern",2.99,0)
		app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		g = app.slot.read_game()
		assert(g and g.town.walk.climbing and not app.slot.recovered)
		app.start(g)
		go("tavern",2.99,2.5)
		await process_frame
	var raw: Dictionary = JSON.parse_string(Slot.serialize(g))
	assert(app.slot.write(g)==OK)
	var file := FileAccess.open(app.slot.path,FileAccess.WRITE)
	file.store_string("{")
	file.close()
	var recovery := app.slot.read_game()
	assert(recovery and app.slot.recovered and recovery.town.walk.climbing)
	assert(app.slot.write(g)==OK)
	for field: String in ["floor","progress","building","region","at","facing","schema"]:
		var bad := raw.duplicate(true)
		bad.visit[field] = {"floor":2,"progress":0.3,"building":"forge","region":"bad","at":[0,0],"facing":[0,0],"schema":3}[field]
		assert(not app.slot.decode_text(JSON.stringify(bad)),field)
	raw.erase("visit")
	assert(not app.slot.decode_text(JSON.stringify(raw)))
	raw.version = 7
	# Synthesize a full-health population using the historical HP scale.
	for animal in g.ecology.animals:
		raw.wildlife.rows[animal.id][12]=animal.old_cap()
	var old := app.slot.decode_text(JSON.stringify(raw))
	assert(old and not old.visit and old.cargo.worn==g.cargo.worn)
	var final := g.position
	app.back()
	assert(app.screen=="pause" and g.position==final)
	app.slot.unsupported = true
	assert(app.write_game()!=OK and g.position==final and app.game.town==app.scene.port.state)
	app.slot.unsupported = false
	app.back()
	assert(app.screen=="play" and not g.visit and g.position==final)
	for ext in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path+ext)
	app.queue_free()
	await process_frame
	print("District · eight doors, four stairways, markers, three equipped races, disk restore and v7 OK")
	quit()
