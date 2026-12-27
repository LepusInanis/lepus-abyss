extends SceneTree
const Traveler := preload("res://modules/art/traveler.gd")
const Rig := Traveler.Rig
const Studio := Rig.Studio
const Main := preload("res://main.gd")

func _initialize() -> void:
	run.call_deferred()

func grip(r: Rig, expected: String) -> void:
	assert(r.item==expected)
	var sockets := r.model.find_children("Mount_*","BoneAttachment3D",true,false)
	if expected=="fists":
		assert(not r.mount and sockets.is_empty())
		return
	assert(sockets.size()==1 and sockets[0]==r.mount)
	assert(r.mount.bone_name==("grip_l" if Studio.Arsenal.family(expected) in ["shield","bow"] else "grip_r"))
	var prop := r.mount.get_child(0) as Node3D
	var resource_id := "skinning_knife" if expected=="dagger" else expected
	if expected in Studio.EXTRA:
		assert(prop.get_child(0).mesh is ArrayMesh and prop.get_child(0).mesh.get_aabb().size.y>.22)
	else:assert(prop.scene_file_path.ends_with("/%s_%d.glb"%[resource_id,mini(2,r.lod)]))
	if expected in Studio.SHAFT:
		var sk := Studio.skeleton(r.model)
		for phase: float in [0.12,0.5,0.91]:
			r.player.seek(phase*r.player.current_animation_length,true)
			sk.force_update_all_bone_transforms()
			var a := sk.get_bone_global_pose(sk.find_bone("grip_r"))
			var b := sk.get_bone_global_pose(sk.find_bone("grip_l"))
			assert((a*prop.transform).basis.y.cross(b.origin-a.origin).length()<0.001,expected+" "+r.clip)

func check_race(race: StringName, sex: String) -> void:
	var t := Traveler.new()
	var slots := {"back":"bag.frame","belt_l":"bag.pouch","extra":"bag.satchel","profession":"bag.creel",
		"cloak":"armor.cloak","head":"armor.hood","arms":"armor.bracers","legs":"armor.greaves_iron",
		"chest":"armor.cuirass_leather","shoulders":"armor.pauldrons_leather","feet":"boots"}
	var node := t.field(VDRaces.default_appearance(race),slots,{"sex":sex},1,"spear")
	root.add_child(node)
	var r := t.rig
	assert(r.model.get_meta("worn_meshes").size()==slots.size())
	var start := r.model
	t.move(Vector3.ZERO,Vector2.UP,0,false)
	for id: String in Studio.WEAPONS+["axe","pick","hoe","spade","rod","fists"]:
		var grade := 1 if id in Studio.TOOLS else -1
		t.hold(id,grade)
		grip(r,id)
		t.move(node.position+Vector3.RIGHT*0.2,Vector2.RIGHT,0.05,true)
		t.hold(id,grade)
		assert(r.clip==("run_free" if id=="fists" else "run"))
		grip(r,id)
		t.move(node.position,Vector2.RIGHT,0,false)
		t.hold(id,grade)
		if grade<0:
			t.attack(id,Vector2.RIGHT,0.23)
			assert(r.clip==Traveler.STRIKE[Studio.Arsenal.family(id)])
			grip(r,id)
			t.tick(3,false)
		assert(r.model==start and r.player.speed_scale==1.0)
	for clip: String in Rig.TASK_ITEMS:
		t.act(clip,0,Vector2.UP,1.5)
		assert(r.clip==clip)
		grip(r,Rig.TASK_ITEMS[clip])
		t.tick(2,false)
	t.hold("rod",0)
	t.cast(Vector2(3,2),0)
	assert(t.thread.mesh.get_surface_count()==1 and r.clip=="fish_cast")
	r.player.advance(2)
	t.tick(0.1,false)
	assert(r.clip=="fish_wait")
	t.tick(0.1,true)
	assert(r.clip=="fish_reel")
	t.stop()
	assert(not t.thread)
	t.hold("spear",-1)
	for entry: Array in [[160,1],[150,2],[185,2],[94,2],[75,3],[96,3],[120,2],[210,1]]:
		r.player.seek(r.player.current_animation_length*0.37,true)
		r.resize(entry[0],2)
		assert(node.find_children("*","Skeleton3D",true,false).size()==1)
		assert(r.lod==entry[1] and is_equal_approx(r.player.current_animation_position/r.player.current_animation_length,0.37))
		grip(r,"spear")
	assert(Rig.detail(300,1,0)==2)
	node.free()

func run() -> void:
	for race in VDRaces.IDS:
		for sex: String in ["m","f"]:
			check_race(race,sex)
			await process_frame
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://studio-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	var g := Main.Journey.new("Порт",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.inventory.dagger = 1
	assert(g.equip("dagger"))
	g.encounter.loot.drop(g.position,{"meat":1},"corpse","deer")
	app.start(g)
	g.look.assign([4,6,2])
	for save in [false,true]:
		app.command("pause")
		app.command("settings")
		app.command("look/open")
		assert(app.creator.look.ears==2 and app.creator.look.covering==3 and app.creator.look.outfit==3)
		app.creator.set_race(&"human")
		assert(app.creator.look.race==&"lepus")
		app.creator.details.sex = "f"
		if save:
			app.creator.apply()
			var restored := app.slot.read_game()
			assert(restored and restored.identity.style.sex=="f" and restored.look==[4,6,2])
		else:
			app.back()
			assert(not g.identity.appearance and g.identity.style.sex=="m")
			app.command("resume")
		await process_frame
	app.open_loot("1")
	app.loot_action("skin","")
	assert(app.scene.traveler.rig.clip=="skin" and app.scene.traveler.rig.item=="skinning_knife")
	app._physics_process(4)
	assert(not g.encounter.loot.can_cut("1"))
	for ext in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path+ext)
	app.queue_free()
	await process_frame
	print("C03 gameplay · 6 heroes, grips, gear, work, combat, fishing line, skinning and LOD OK")
	quit()
