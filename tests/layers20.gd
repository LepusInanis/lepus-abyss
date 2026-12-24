extends SceneTree
## Change the same sliders used in the creator, including undo. The layer
## remap must keep valid skin indices and UVs after repeated gear changes.
const Rig := preload("res://modules/art/studio_rig.gd")
var count:=0

func _initialize()->void:
	check.call_deferred()

func check()->void:
	var parent:=Node3D.new()
	root.add_child(parent)
	for race:StringName in VDRaces.IDS:
		for sex:String in ["m","f"]:
			for level in 4:
				for worn:Dictionary in [{},{"outfit":"shirt","chest":"armor.cuirass_iron","feet":"boots"},{"chest":"armor.cuirass_leather","feet":"boots"}]:
					var rig:=Rig.new()
					var look:=VDRaces.default_appearance(race)
					rig.configure(look,{"layers":true,"sex":sex,"bust":.5},worn,"creator")
					assert(rig.build(parent,level,"fists","walk"))
					var body := rig.model.find_child("Body",true,false) as MeshInstance3D
					var original:=body.mesh.surface_get_arrays(0)
					for pair:Vector2 in [Vector2(0,0),Vector2(.5,.5),Vector2.ONE,Vector2(0,1),Vector2(0,.5)]:
						rig.reshape(pair.x,1.,pair.y)
						rig.player.advance(.12)
						var a:=body.mesh.surface_get_arrays(0)
						var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
						for ch in [Mesh.ARRAY_COLOR,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
							assert(a[ch].size()==v.size())
						assert(a[Mesh.ARRAY_BONES].size()==v.size()*4 and a[Mesh.ARRAY_WEIGHTS].size()==v.size()*4)
						for k in range(0,v.size(),17):
							assert(v[k].is_finite() and a[Mesh.ARRAY_TEX_UV][k].is_finite())
						assert(a[Mesh.ARRAY_INDEX].size()>0)
						count+=1
					var last:=body.mesh.surface_get_arrays(0)
					assert(last[Mesh.ARRAY_VERTEX]==original[Mesh.ARRAY_VERTEX] and last[Mesh.ARRAY_INDEX]==original[Mesh.ARRAY_INDEX])
					rig.model.free()
					await process_frame
	print("LAYERS20 OK · ",count," changes, reversible at 4 LOD, 3 races, 2 sexes, bare / leather / iron")
	parent.free()
	quit()
