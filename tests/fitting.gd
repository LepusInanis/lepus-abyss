extends SceneTree
## Repeatable fit and pose checks on the production skinned meshes.
const Rig := preload("res://modules/art/studio_rig.gd")
const Studio := Rig.Studio

func _initialize() -> void:
	run.call_deferred()

func vertices(r: Rig, part: String) -> PackedVector3Array:
	var node := r.model.find_child(part,true,false) as MeshInstance3D
	return node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func hair_visible(r: Rig) -> bool:
	var body := r.model.find_child("Body",true,false) as MeshInstance3D
	var a := body.mesh.surface_get_arrays(0)
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in a[Mesh.ARRAY_INDEX]:
		if roundi(tags[i].x*16)==3:
			return true
	return false

func poses(r: Rig) -> void:
	var sk := Studio.skeleton(r.model)
	for name in ["lower_arm","hand","lower_leg","foot"]:
		var left := sk.find_bone(name+"_l")
		var right := sk.find_bone(name+"_r")
		assert(left>=0 and right>=0,name)
		var length := sk.get_bone_rest(left).origin.length()
		assert(length>0.01 and absf(length-sk.get_bone_rest(right).origin.length())<0.0001,name)
	var shapes := {}
	for grip: Array in [["fists","idle"],["axe","chop"],["sword","slash_1h"],["bow","bow_draw"],["fists","punch_1"]]:
		assert(r.select(grip[0],grip[1]))
		var finger_mesh := vertices(r,"Hands")
		var key := hash(finger_mesh)
		assert(not shapes.has(key))
		shapes[key] = true
		for point in finger_mesh:
			assert(point.is_finite())
	assert(r.select("fists","idle"))
	var clips := r.player.get_animation_list()
	assert(clips.size()>=57)
	for clip in clips:
		for phase in [0.12,0.5,0.88]:
			assert(Studio.play(r.model,clip,phase))
			sk.force_update_all_bone_transforms()
			for i in sk.get_bone_count():
				var pose := sk.get_bone_global_pose(i)
				assert(pose.is_finite() and pose.basis.determinant()>0.001,clip)

func run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for race in VDRaces.IDS:
		var profile: Dictionary = VDRaces.RACES[race]
		for sex in ["m","f"]:
			var r := Rig.new()
			var shape := VDRaces.default_appearance(race)
			if race==&"human":
				shape.hair = 1
			for kit in 2:
				var slots := {"chest":["armor.cuirass_leather","armor.cuirass_iron"][kit],
					"back":["bag.field","bag.frame"][kit],"belt_l":"bag.pouch","profession":"bag.creel",
					"extra":"bag.satchel","cloak":"armor.cloak","head":"armor.hood",
					"shoulders":"armor.pauldrons_leather","feet":"boots","arms":"armor.bracers","legs":"armor.greaves_iron"}
				for h in 2:
					shape.height = profile.height[h]
					shape.build = profile.build[0]
					r.configure(shape,{"sex":sex,"tail":0.75},slots,"creator")
					assert(r.build(holder,0,"fists","idle"))
					assert(r.model.get_meta("worn_meshes").size()==slots.size())
					if race==&"human":
						assert(not hair_visible(r) and r.look.hair==1)
					var body := vertices(r,"Body")
					var gear := vertices(r,"Worn")
					r.reshape(profile.build[1],1.26)
					assert(gear!=vertices(r,"Worn") and body!=vertices(r,"Body"))
					r.reshape(profile.build[0],0.75)
					assert(gear==vertices(r,"Worn") and body==vertices(r,"Body"))
					if h==0 and kit==0:
						poses(r)
					await process_frame
			if race==&"human":
				r.worn.erase("head")
				assert(r.build(holder,0,"fists","idle") and hair_visible(r))
			r.model.free()
	holder.free()
	print("C03A · 6 heroes, 57 clips, 3 phases, 48 kit/shape combinations, reversible hood and morphs OK")
	quit()
