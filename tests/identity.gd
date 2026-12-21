extends SceneTree
const Main := preload("res://main.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g := Main.Journey.new("Студия",3,true)
	for race in VDRaces.IDS:
		var profile := VDRaces.default_appearance(race)
		assert(g.identity.restore({"race":String(race),"name":"Лира","look":profile}))
		var copy := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(g))
		assert(copy and copy.identity.race==String(race) and copy.identity.appearance==profile)
		var model := VDHero.new()
		model.look = copy.identity.appearance
		root.add_child(model)
		model.wear(["bag.field"])
		assert(model.skeleton and model.gear_meshes.size()>0)
		var adapter := preload("res://modules/art/traveler.gd").new()
		adapter.actor = model
		adapter.hold("spear",-1)
		assert(adapter.attachment.get_bone_idx()>=0)
		var old := adapter.attachment
		adapter.hold("axe",0)
		assert(not old.visible and not adapter.attachment and adapter.visible_item=="axe0")
		adapter.hold("fists",-1)
		assert(not adapter.attachment)
		model.queue_free()
		profile.height = 8
		assert(not g.identity.restore({"race":String(race),"name":"Лира","look":profile}))
	await process_frame
	print("Three races, save, attachment and equipment switching OK")
	quit()
