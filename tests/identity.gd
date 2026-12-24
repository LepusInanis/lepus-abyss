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
		var raw: Dictionary = JSON.parse_string(Main.SaveSlot.serialize(g))
		raw.version = 8
		# Synthesize a full-health population using the historical HP scale.
		for animal in g.ecology.animals:
			raw.wildlife.rows[animal.id][12]=animal.old_cap()
		raw.identity.erase("style")
		var prior := Main.SaveSlot.new().decode_text(JSON.stringify(raw))
		assert(prior and prior.identity.appearance==profile and prior.identity.style.sex=="m")
		for sex: String in ["m","f"]:
			g.identity.style = {"sex":sex,"mood":"grim","tail":1.26}
			var saved := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(g))
			assert(saved and saved.identity.encode()==g.identity.encode())
		g.identity.style = {"sex":"f","mood":"neutral","tail":1.0}
		g.identity.appearance.build = 0.5
		var legacy := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(g))
		assert(legacy and legacy.identity.encode()==g.identity.encode() and not legacy.identity.style.has("bust"))
		for value: float in [0.,0.25,0.5,0.8,1.]:
			g.identity.style.bust = value
			var current := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(g))
			assert(current and current.identity.encode()==g.identity.encode())
		for value: Variant in [null,"0",{},true,-.025,1.01,NAN,INF]:
			var entry := g.identity.encode().duplicate(true)
			entry.style.bust = value
			assert(not g.identity.restore(entry) and g.identity.style.bust==1.)
		for invalid: Variant in [null,{},{"sex":"n","mood":"cute","tail":1.0},{"sex":"f","mood":"grim","tail":2.0}]:
			var entry := g.identity.encode()
			entry.style = invalid
			assert(not g.identity.restore(entry))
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
