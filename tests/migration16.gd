extends SceneTree
## Run this same external script against the dev.5 APK data and then the
## candidate pack (or source). Supply a new, empty directory for generation.
## godot --headless --main-pack OLD.zip --script /repo/tests/migration16.gd -- generate /tmp/slots
## godot --headless --main-pack NEW.zip --script /repo/tests/migration16.gd -- read /tmp/slots
## Keep path16.gd next to this file. Neither test script belongs in the APK.
const Save := preload("res://modules/core/save_slot.gd")
const Journey := Save.Journey
const CASES := ["disabled","intro","farm","city","stairs"]
var folder := ""
var count := 0
var recovered_ok := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["generate","read"] or not args[1].is_absolute_path():
		printerr("Use -- generate|read <absolute fixture directory>")
		quit(2)
		return
	folder = args[1]
	var version: String = ProjectSettings.get_setting("application/config/version","")
	print("migration16 ",args[0]," · ",version," · schema ",Save.VERSION)
	if args[0]=="generate":
		if version!="0.5.0-dev.5" or Save.VERSION!=9 or DirAccess.make_dir_recursive_absolute(folder)!=OK:
			printerr("Generation requires the dev.5 build and a writable folder")
			quit(2)
			return
		create_fixtures()
	elif Save.VERSION>=10:
		for id: String in CASES:
			check_fixture(id)
		check_recovery()
		if not recovered_ok:
			quit(1)
			return
	if count!=CASES.size():
		printerr("migration16 failed, completed ",count,"/",CASES.size())
		quit(1)
		return
	print("MIGRATION16_",args[0].to_upper(),"_OK ",count,"/5")
	quit()

func store(g: RefCounted, id: String) -> void:
	var slot := Save.new(folder.path_join(id+".json"))
	assert(not slot.exists(),"Use a fresh fixture directory")
	var err := slot.write(g)
	assert(err==OK,id+" write")
	var own := slot.read_game()
	assert(own and not slot.recovered and not slot.unsupported,id+" self-read")
	print("dev.5 wrote + self-read ",id," · ",own.guide.step," · ",FileAccess.get_file_as_string(slot.path).length()," chars")
	count += 1

func craft(g: RefCounted, id: String) -> bool:
	if not g.begin_order(id):
		return false
	for _i in 20:
		var w: RefCounted = g.workpiece
		var result: String = g.step_order(0,w.current())
		if not g.order:
			return result.is_empty()
	return false

func create_fixtures() -> void:
	var g := Journey.new("Посвящение",3,true)
	g.encounter.mode = 2
	var profile := VDRaces.default_appearance(&"draconid")
	var ok := g.identity.restore({"name":"Селена","race":"draconid","look":profile,"style":{"sex":"f","mood":"grim","tail":1.26}})
	assert(ok)
	g.guide.configure(false)
	store(g,"disabled")
	g.guide.configure(true)
	for step: String in ["move","zoom","pickup"]:
		g.guide.explaining = false
		ok = g.guide.event(step)
		assert(ok)
	assert(g.guide.step=="gravel")
	store(g,"intro")
	for _i in 32:
		if not g.guide.step:
			break
		g.guide.explaining = false
		ok = g.guide.event(g.guide.step)
		assert(ok)
	ok = g.guide.select("farm",1,2) and g.guide.event("hand_hoe")
	assert(ok and g.guide.step=="till")
	g.inventory.wood = 14
	g.inventory.fiber = 8
	ok = craft(g,"bag.pouch")
	assert(ok)
	var message := g.cargo.dress("bag.pouch",g.inventory,g.workshop.tools)
	assert(message.is_empty(),message)
	message = g.cargo.move("bag.field:0","bag.pouch:0",3)
	assert(message.is_empty(),message)
	g.encounter.loot.drop(g.position,{"stone":10})
	message = g.pickup("1","stone",3)
	assert(message.is_empty() and g.stock("1").stone==7)
	g.encounter.loot.advance(30)
	g.inventory.dagger = 1
	g.encounter.durability.dagger = 32
	ok = g.equip("dagger")
	assert(ok)
	g.offer_slot("dagger")
	ok = craft(g,"axe0")
	assert(ok)
	g.workshop.wear("axe")
	g.offer_slot("axe")
	g.discover("deer","seen",g.position)
	g.skills.award("logging",40)
	g.skills.award("explore",10)
	g.skills.award("building",10)
	var r := g.skills.rpg
	for key: String in ["strength","wind","pack","pack","survey"]:
		ok = r.invest(key)
		assert(ok,key)
	r.reputation("harbour",-4)
	g.apply_stats()
	var structures := {"camp":Vector2(0,2),"chest":Vector2(2,0),"bench":Vector2(0,-2)}
	for kind: String in structures:
		var at: Vector2 = structures[kind]
		message = g.site.problem(g.island,g.position,kind,at,0)
		assert(not message,kind+" "+message)
		g.site.add(kind,at,0)
	g.skills.structure(g.site.parts.size())
	ok = g.site.transfer(1,g.inventory,"stone",true)
	assert(ok and g.sheltered())
	store(g,"farm")
	g.guide.active = false
	g.visit = Journey.District.new(true)
	var w := g.visit.walk
	w.position = g.visit.transforms.tavern*Vector3(2.99,0,-2.43)
	w.locate()
	w.level = 1
	w.progress = 1
	assert(w.room=="tavern" and not w.blocked(w.position))
	store(g,"city")
	w.position = g.visit.transforms.tavern*Vector3(2.99,0,0)
	w.locate()
	assert(w.room=="tavern" and w.climbing and not w.blocked(w.position))
	store(g,"stairs")

func check_fixture(id: String) -> void:
	var original := FileAccess.get_file_as_string(folder.path_join(id+".json"))
	var raw: Dictionary = JSON.parse_string(original)
	assert(raw.version==9 and raw.lessons.v==1)
	var slot := Save.new("user://migration16-%d-%s.json"%[OS.get_process_id(),id])
	assert(not slot.exists())
	var f := FileAccess.open(slot.path,FileAccess.WRITE)
	f.store_string(original)
	f.close()
	var g: Variant = slot.read_game()
	assert(g and not slot.recovered and not slot.unsupported,id+" old slot")
	assert(g.identity.hero_name=="Селена" and g.identity.race=="draconid" and g.identity.style.sex=="f")
	assert(g.encounter.mode==2 and g.guide.step==raw.lessons.step)
	if id=="disabled":
		assert(not g.guide.enabled and not g.guide.active)
	elif id=="intro":
		assert(g.guide.active and g.guide.step=="gravel" and not g.guide.explaining)
	else:
		assert(g.guide.step=="till" and g.guide.seen==["intro"])
		assert(g.cargo.cells["bag.pouch:0"]==["wood",2])
		assert(g.encounter.remaining("dagger")==32 and g.hotbar[0]=="dagger" and g.hand=="dagger")
		assert(g.workshop.tools.axe.left==raw.tools.axe.left and "axe" in g.hotbar)
		assert(g.encounter.loot.sources["1"].items.stone==7 and g.encounter.loot.sources["1"].ttl==1770)
		assert(g.skills.rpg.rank("pack")==2 and g.skills.rpg.standing.harbour==-4 and g.cargo.limit>44000)
		assert(g.observed==["deer"] and g.site.parts[1].stock.stone==1 and g.site.parts[2].kind=="bench")
		if id=="farm":
			assert(g.sheltered() and not g.visit and g.guide.active and not g.guide.explaining)
			assert(g.station_ready("bench"))
		else:
			assert(g.town.walk.room=="tavern" and not g.guide.active and g.town.walk.level==raw.visit.floor)
			assert(g.town.walk.climbing==(id=="stairs") and is_equal_approx(g.town.walk.progress,raw.visit.progress))
			assert(not g.town.walk.blocked(g.town.walk.position) and g.town.walk.elevation>0)
			assert(g.stock("1").is_empty())
	var err := slot.write(g)
	assert(err==OK and FileAccess.get_file_as_string(slot.path+".bak")==original)
	assert(FileAccess.get_file_as_string(slot.path+".pre10")==original)
	var data := FileAccess.get_file_as_string(slot.path)
	var updated: Dictionary = JSON.parse_string(data)
	assert(updated.version==Save.VERSION)
	for k: String in raw:
		if k=="version" or (k in ["position","visit"] and raw.visit):
			continue
		if k=="cargo" and Save.VERSION>=14:
			# Schema 9 has one active knife and no extra copies or worn armour.
			# The new sparse record table must therefore be empty.
			var expected: Dictionary=raw.cargo.duplicate(true)
			expected.pieces={}
			assert(updated.cargo==expected,id+" changed cargo or fabricated wear")
			continue
		if k=="skills":
			for part in ["record","visited"]:assert(raw.skills[part]==updated.skills[part])
			var xp: Dictionary=raw.skills.xp.duplicate()
			if Save.VERSION>=14:xp.alchemy=0.0
			assert(xp==updated.skills.xp,id+" changed practical experience")
			for part in raw.skills.rpg:
				if part!="schema":assert(raw.skills.rpg[part]==updated.skills.rpg[part])
			assert(g.skills.rpg.level()==1+floori(sqrt(raw.skills.rpg.xp/20.0)))
			for part in raw.skills.xp:
				assert(g.skills.level(part)==1+floori(sqrt(raw.skills.xp[part]/10.0)))
			continue
		if k=="wildlife":
			var normalized:Dictionary=raw.wildlife.duplicate(true)
			for a in g.ecology.animals:
				normalized.rows[a.id][12]=float(maxi(1,roundi(normalized.rows[a.id][12]*a.max_health()/a.old_cap())))
			assert(normalized==updated.wildlife)
			continue
		if k=="items":
			for item: String in raw.items:
				assert(updated.items.get(item)==raw.items[item],id+" changed item "+item)
		else:
			assert(updated[k]==raw[k],id+" changed field "+k)
	var copy := Save.new(slot.path)
	var restored: Variant = copy.read_game()
	assert(restored and not copy.recovered and g.guide.journal()==restored.guide.journal())
	assert(restored.inventory==g.inventory and restored.cargo.cells==g.cargo.cells)
	if id in ["city","stairs"]:
		assert(restored.town.walk.climbing==g.town.walk.climbing and restored.town.walk.level==g.town.walk.level)
		assert(is_equal_approx(restored.town.walk.elevation,g.town.walk.elevation))
		assert(not restored.visit and restored.position.is_equal_approx(restored.town.Land.CITY+restored.town.point()))
	if id=="intro":
		var ok: bool = restored.guide.event("gravel")
		assert(ok and restored.guide.step=="axe")
	if id=="farm":
		var route: Variant = load(get_script().resource_path.get_base_dir().path_join("path16.gd"))
		for target: Vector2 in [Vector2(-38,0),Vector2(-62,0),Vector2(-95,0)]:
			var points: PackedVector2Array = route.route(restored,target)
			assert(not points.is_empty())
			for p: Vector2 in points:
				for _i in 500:
					var delta: Vector2 = p-restored.position
					if delta.length()<0.078:
						break
					restored.walk(delta.normalized().rotated(PI/4),minf(.05,delta.length()/3.7))
				assert(restored.position.distance_to(p)<0.08,"Blocked on route to "+str(p))
		assert(restored.at_gate())
		print("Old farm reached western arch on foot through bridge · ",restored.position)
	restored.clock = fposmod(restored.clock+0.01,1.0)
	err = copy.write(restored)
	assert(err==OK and FileAccess.get_file_as_string(copy.path+".bak")==data)
	assert(FileAccess.get_file_as_string(copy.path+".pre10")==original)
	var second: Variant = copy.read_game()
	assert(second and not copy.recovered and second.position.is_equal_approx(restored.position))
	for ext: String in ["",".bak",".pre10"]:
		DirAccess.remove_absolute(copy.path+ext)
	print(id," · version 9 → ",Save.VERSION," · two reads, rolling .bak and byte-exact .pre10")
	count += 1

func check_recovery() -> void:
	# On an interrupted legacy save, the only good schema-9 copy can be .bak.
	# A second ordinary save must not rotate it away before .pre10 is secured.
	var source := folder.path_join("stairs.json")
	var original := FileAccess.get_file_as_string(source)
	var slot := Save.new("user://migration16-%d-recovery.json"%OS.get_process_id())
	assert(not slot.exists())
	var err := DirAccess.copy_absolute(source,slot.path+".bak")
	assert(err==OK)
	var interrupted := FileAccess.open(slot.path,FileAccess.WRITE)
	interrupted.store_string(original.left(100))
	interrupted.close()
	var g := slot.read_game()
	assert(g and slot.recovered and g.town.walk.climbing)
	err = slot.write(g)
	assert(err==OK and not slot.recovered)
	assert(FileAccess.get_file_as_string(slot.path+".bak")==original)
	assert(FileAccess.get_file_as_string(slot.path+".pre10")==original)
	var migrated := FileAccess.get_file_as_string(slot.path)
	g.clock = fposmod(g.clock+0.01,1.0)
	err = slot.write(g)
	assert(err==OK and FileAccess.get_file_as_string(slot.path+".bak")==migrated)
	assert(FileAccess.get_file_as_string(slot.path+".pre10")==original)
	var again := slot.read_game()
	assert(again and again.town.walk.climbing and not slot.recovered)
	for ext: String in ["",".bak",".pre10"]:
		DirAccess.remove_absolute(slot.path+ext)
	recovered_ok = true
	print("Recovered interrupted dev.5 staircase from .bak · byte-exact .pre10 survived backup rotation")
