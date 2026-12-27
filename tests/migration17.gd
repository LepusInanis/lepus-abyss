extends SceneTree
## Run as an external script with a dev.6–12 and 0.6.0-dev.1–3 APK resource pack, then with the candidate.
## -- generate <empty-directory> / -- read <same-directory>. Never edit a source slot.
const Save := preload("res://modules/core/save_slot.gd")
const RACES := [&"lepus",&"human",&"draconid"]
var checked := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1].is_absolute_path() or args[0] not in ["generate","read"]:
		quit(2)
		return
	var version: String = ProjectSettings.get_setting("application/config/version")
	var generate := args[0]=="generate"
	if generate and (version not in ["0.5.0-dev.6","0.5.0-dev.7","0.5.0-dev.8","0.5.0-dev.9","0.5.0-dev.10","0.5.0-dev.11","0.5.0-dev.12","0.6.0-dev.1","0.6.0-dev.2","0.6.0-dev.3"] or DirAccess.make_dir_recursive_absolute(args[1])!=OK):
		quit(2)
		return
	for needs in 3:
		for wildlife in 3:
			var slot := Save.new(args[1].path_join("world-%d-%d.json"%[needs,wildlife]))
			if generate:
				create(slot,needs,wildlife)
			else:
				check(slot,needs,wildlife)
	print("Migration17 · ",version," ",args[0]," ",checked,"/9")
	quit(0 if checked==9 else 1)

func create(slot: RefCounted, needs: int, wildlife: int) -> void:
	assert(not slot.exists())
	var game := Save.Journey.new("Посвящение",3,true)
	game.guide.configure(false)
	game.encounter.mode = wildlife
	game.vitals.mode = needs
	var id: StringName = RACES[(needs+wildlife)%3]
	var look := VDRaces.default_appearance(id)
	look.build = VDRaces.RACES[id].build[0 if needs==0 else 1]
	var style := {"sex":"f" if wildlife!=1 else "m","mood":"serious","tail":1.26}
	var valid := game.identity.restore({"name":"Мира","race":String(id),"look":look,"style":style})
	assert(valid)
	game.inventory.wood = 8
	game.inventory.dagger = 1
	game.encounter.durability.dagger = 29
	var ready := game.equip("dagger")
	assert(ready==(wildlife!=0))
	game.offer_slot("dagger")
	game.skills.award("logging",40)
	game.skills.rpg.reputation("harbour",8)
	game.market.purse = 81
	game.market.stock.wood = 9
	game.encounter.loot.drop(game.position,{"stone":4})
	if needs==1:
		game.position = Vector2(-95,0)
		game.island.stream_around(game.position)
	elif needs==2:
		game.position = Save.Journey.Island.Land.GATE+Vector2(0,.7)
		game.island.stream_around(game.position)
		game.visit = Save.Journey.District.new(true)
		var w := game.visit.walk
		w.position = game.visit.transforms.tavern*Vector3(2.99,0,0)
		w.locate()
		assert(w.climbing)
	var err: Error = slot.write(game)
	assert(err==OK and slot.read_game() and not slot.recovered)
	checked += 1

func check(slot: RefCounted, needs: int, wildlife: int) -> void:
	var source := FileAccess.get_file_as_string(slot.path)
	var original: Dictionary = JSON.parse_string(source)
	var game: Variant = slot.read_game()
	assert(game and not slot.recovered and not slot.unsupported and int(original.version) in [10,11,12,13,14,15,16])
	assert(game.origin.id=="legacy" and not game.origin.begin(game,"haven"))
	assert(game.vitals.mode==needs and game.encounter.mode==wildlife)
	assert(game.market.purse==81 and game.market.stock.wood==9 and game.skills.rpg.standing.harbour==8)
	assert(game.hand==("dagger" if wildlife else "fists") and game.encounter.remaining("dagger")==29)
	assert(game.hotbar==original.hotbar)
	assert(game.encounter.loot.sources["1"].items.stone==4)
	assert(not game.identity.style.has("bust") and game.identity.appearance.build==original.identity.look.build)
	if needs==1:
		assert(game.position==Vector2(-95,0))
	elif needs==2:
		assert(game.town.walk.climbing and game.town.walk.room=="tavern")
	var current: Dictionary = JSON.parse_string(Save.serialize(game))
	for key: String in original:
		if key=="angling" and original.version<12:
			var expected:Dictionary=original.angling.duplicate(true)
			expected.layer=0.0
			assert(current.angling==expected,"Depth defaults to automatic, landed catch and records must match")
			continue
		if key=="cargo":
			for k in original.cargo:assert(original.cargo[k]==current.cargo[k])
			assert(current.cargo.has("pieces"))
			continue
		if key=="skills":
			for k in ["record","visited"]:assert(original.skills[k]==current.skills[k])
			for k in original.skills.xp:assert(original.skills.xp[k]==current.skills.xp[k])
			assert(current.skills.xp.alchemy==0)
			for k in original.skills.rpg:
				if k not in ["schema","origins"]:assert(original.skills.rpg[k]==current.skills.rpg[k])
			if original.version>=14:
				assert(game.skills.rpg.level()==1 and game.skills.level("logging")==2 and game.skills.rpg.level("gather")==(2 if original.version==14 else 1))
				continue
			assert(game.skills.rpg.level()==1+floori(sqrt(original.skills.rpg.xp/20.0)))
			for k in original.skills.xp:assert(game.skills.level(k)==1+floori(sqrt(original.skills.xp[k]/10.0)))
			continue
		if key=="wildlife" and original.version<12:
			var old:Dictionary=original.wildlife.duplicate(true)
			for a in game.ecology.animals:
				old.rows[a.id][12]=float(maxi(1,roundi(old.rows[a.id][12]*a.max_health()/a.old_cap())))
			assert(old==current.wildlife)
			continue
		if key=="contracts":
			for k in original.contracts:assert(original.contracts[k]==current.contracts[k],"Changed saved contract "+k)
			continue
		if key=="market":
			var prev:Dictionary=original.market
			for k in prev.goods:assert(prev.goods[k]==current.market.goods[k])
			for k in ["coins","budget","left","xp"]:assert(prev[k]==current.market[k])
			continue
		if key in ["version","areas"] or (key in ["position","visit"] and original.visit):continue
		assert(original[key]==current[key],"Changed "+key)
	for area in original.areas:assert(area in current.areas)
	if original.visit:
		assert(not game.visit and game.position.is_equal_approx(game.town.Land.CITY+game.town.point()))
		assert(is_equal_approx(original.visit.progress,game.town.walk.progress) and original.visit.floor==game.town.walk.level)
	if game.identity.style.sex=="f":
		game.identity.style.bust = float(needs)/2
	var replica := Save.new("user://test17-%d-%d-%d-%d.json"%[original.version,needs,wildlife,slot.path.hash()])
	assert(DirAccess.copy_absolute(slot.path,replica.path)==OK)
	var err := replica.write(game)
	# The current format rotates .bak without creating a fictitious migration.
	assert(err==OK and FileAccess.get_file_as_string(replica.path+".bak")==source)
	if original.version<Save.VERSION:
		assert(FileAccess.get_file_as_string(replica.path+(".pre%d"%(int(original.version)+1)))==source)
	else:
		assert(original.version==Save.VERSION and not FileAccess.file_exists(replica.path+".pre%d"%(Save.VERSION+1)))
	var copy := replica.read_game()
	assert(err==OK and copy and copy.identity.encode()==game.identity.encode() and not replica.recovered)
	assert(FileAccess.get_file_as_string(slot.path)==source)
	checked+=1
