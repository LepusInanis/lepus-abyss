extends SceneTree
const S=preload("res://studio/runtime/studio.gd")
var worst:=0.0
var total:=0
func _initialize() -> void:
	call_deferred("run")

func packet(kind: String,data: Dictionary) -> Dictionary:
	return {"schema":1,"type":kind+".view","context_id":"isolated","state_rev":3,"data":data}

func run() -> void:
	for o in 5:
		for f in 7:
			for e in 3:
				var original:=[o,f,e]
				assert(S.legacy(original).legacy==original)
	assert(S.cues("combat/thrust_spear",0,1)==["attack_start","hit","attack_end"])
	assert(S.cues("bow_release",.29,.61)==[])
	for lod in 4:
		for id in S.WEAPONS+S.TOOLS:
			var item:=S.create_weapon(id,lod)
			assert(item)
			assert(item.find_children("*","MeshInstance3D",true,false).size()==1)
			item.free()
		for race in S.Look.HEIGHT:
			for sex in ["m","f"]:
				var opts:={"sex":sex,"mood":"grim","look":{"race":race,"eyes":3,"hair":1,"face":2,"horns":1,"ears":2,"covering":2}}
				var worn:={}
				for slot in S.SLOTS:worn[slot]=S.SLOTS[slot][0]
				var d:={"race":race,"worn":worn,"rig_id":"CLHumanoid","active":"spear","offhand":"","clip":"combat/thrust_spear","phase":.5}
				var h:=S.from_view(packet("gear",d),lod,opts)
				assert(h)
				root.add_child(h)
				var sk:=S.skeleton(h)
				assert(sk.find_children("*","MeshInstance3D",false,false).size()==2)
				var mount:=sk.get_node("Mount_spear")
				for id in worn.values():
					assert(S.GEAR[id] in h.get_meta("worn_meshes"))
				for clip in S.SHAFT_CLIPS:
					assert(S.play(h,clip))
					var player:=h.find_child("AnimationPlayer",true,false) as AnimationPlayer
					var n:=roundi(player.current_animation_length*48)
					for f in n+1:
						player.seek(f/48.0,true)
						sk.force_update_all_bone_transforms()
						var p:=sk.get_bone_global_pose(sk.find_bone("grip_r"))
						var q:=sk.get_bone_global_pose(sk.find_bone("grip_l"))
						var axis: Vector3=(p*mount.get_child(0).transform).basis.y
						var diff:=axis.cross(q.origin-p.origin).length()
						worst=maxf(diff,worst)
						total+=1
						assert(diff<.001,"%s %s %d %f"%[race,clip,f,diff])
				h.free()
				d.offhand="shield"
				assert(not S.from_view(packet("gear",d),lod,opts))
				for style in S.PREVIEW:
					opts.preview=style
					var preview:=S.from_view(packet("creation",{"look":opts.look}),lod,opts)
					assert(preview)
					for name in S.PREVIEW[style]:assert(name in preview.get_meta("worn_meshes"))
					preview.free()
		for species in S.ANIMALS+S.MONSTERS:
			var animal:=S.from_view(packet("creature",{"species":species}),lod)
			assert(animal)
			assert(S.play(animal,"attack" if species in S.MONSTERS else "eat",.5))
			animal.free()
	print("C03 PASS frames=",total," max_mm=",worst*1000)
	quit()
