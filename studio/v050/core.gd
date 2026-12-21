extends SceneTree
const S=preload("res://studio/runtime/studio.gd")
const Cargo=preload("res://modules/game/cargo.gd")
const Catalog=preload("res://modules/game/catalog.gd")
const Arsenal=preload("res://modules/game/arsenal.gd")
const Identity=preload("res://modules/game/identity.gd")
const Arms=preload("res://modules/art/arms.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for items in [Cargo.ARMOR,Cargo.BAGS]:
		for id in items:
			assert(id in S.SLOTS[items[id][0]],id)
	Arms.provider=S.new()
	for id in Arsenal.WEAPONS:
		if id=="fists":continue
		var item:=Arms.prop(id)
		assert(item.scene_file_path=="res://studio/runtime/%s_0.glb"%id,id)
		item.free()
	Arms.provider=null
	for id in Catalog.TOOLS:
		var tool:=S.create_weapon(id)
		assert(tool)
		tool.free()
	for race in VDRaces.IDS:
		var who:=Identity.new()
		assert(who.restore({"name":"Test","race":str(race),"look":VDRaces.default_appearance(race)}))
		for sex in ["m","f"]:
			var gear:={"rig_id":"CLHumanoid","race":str(race),"worn":Cargo.new().worn,"active":"spear","offhand":"","clip":"thrust_spear","phase":.5}
			var packet:={"schema":1,"context_id":"test","state_rev":1,"type":"gear.view","data":gear}
			var h:=S.from_view(packet,1,{"look":who.appearance,"sex":sex})
			assert(h)
			root.add_child(h)
			var p:=h.find_child("AnimationPlayer",true,false) as AnimationPlayer
			for lib in [CLHumanoidAnims.CLIPS,WLCombatAnims.CLIPS]:
				for clip in lib:
					assert(p.has_animation(clip),clip)
			for slot in VDRaces.SOCKETS:
				assert(S.skeleton(h).find_bone(slot)>=0,slot)
			h.free()
	print("C03 CORE PASS")
	quit()
