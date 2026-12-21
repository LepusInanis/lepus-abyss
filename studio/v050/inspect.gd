extends SceneTree
const Studio=preload("res://studio/runtime/studio.gd")
func _initialize() -> void:
	call_deferred("run")

func snapshot(type: String,data: Dictionary) -> Dictionary:
	return {"type":type+".view","schema":1,"context_id":"probe","state_rev":2,"data":data}

func run() -> void:
	for race in ["lepus","human","draconid"]:
		for i in 5:
			var look:={"race":race,"eyes":i,"covering":i,"hair_color":i,"hair":i%4,"face":i%3,"ears":i%4,"horns":i%4,"crest":i%3}
			var art:={"sex":"f" if i<2 else "m","mood":Studio.Look.MOODS.keys()[i]}
			var h:=Studio.from_view(snapshot("creation",{"look":look}),0,art)
			var a: Array=h.find_child("Body",true,false).mesh.surface_get_arrays(0)
			var file:=FileAccess.open("/tmp/c03_%s%d.bin"%[race,i],FileAccess.WRITE)
			for attr in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX]:
				var bytes: PackedByteArray=a[attr].to_byte_array()
				file.store_32(bytes.size())
				file.store_buffer(bytes)
			file.close()
			h.free()
		for id in Studio.WEAPONS+Studio.TOOLS:
			var gear:={"race":race,"active":id,"rig_id":"CLHumanoid","offhand":"","worn":{"back":"bag.frame"},"clip":"idle","phase":0.0}
			var h:=Studio.from_view(snapshot("gear",gear),1)
			assert(h,id)
			root.add_child(h)
			var mount:=Studio.skeleton(h).get_node("Mount_"+id) as BoneAttachment3D
			assert(mount.get_child_count()==1)
			if id=="bow":
				assert(Studio.play(h,"bow_hold",.5))
				assert(mount.get_child(0).get_node("String").mesh.get_surface_count()==1)
			if id in ["sword","spear"]:
				var back: bool=id=="spear"
				var clip: String="draw_back" if back else "draw_belt"
				assert(Studio.play(h,clip,.2))
				assert(mount.bone_name==("back" if back else "sheath"),mount.bone_name)
				assert(Studio.play(h,clip,.9))
				assert(mount.bone_name=="grip_r")
			h.free()
	print("C03 LOOK PASS")
	quit()
