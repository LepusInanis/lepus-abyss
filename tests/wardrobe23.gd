extends SceneTree
## Inspect the actual split seam on the edited skinned body. The upper
## underlayer may use only the female rig. Lower lining is mandatory.
const Rig:=preload("res://modules/art/studio_rig.gd")
const SETS:=[
	{},
	{"back":"bag.field","head":"armor.cap","chest":"armor.gambeson","feet":"armor.sandals"},
	{"back":"bag.frame","outfit":"shirt","head":"armor.helm","chest":"armor.mail","arms":"armor.bracers","feet":"boots"},
	{"back":"bag.field","head":"armor.helm","chest":"armor.scale","arms":"armor.gauntlets","legs":"armor.greaves_iron","feet":"armor.sabatons","cloak":"armor.cloak"}]

func _initialize()->void:run.call_deferred()

func run()->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	var count:=0
	var tested:=0
	for race:StringName in VDRaces.IDS:
		for sex:String in ["m","f"]:
			for level in 4:
				for slots:Dictionary in SETS:
					var f:=Rig.new()
					var look:=VDRaces.default_appearance(race)
					look.height=VDRaces.RACES[race].height[level%2]
					f.configure(look,{"sex":sex,"layers":true,"bust":0.},slots,"creator")
					assert(f.build(holder,level,"steel_spear","walk"))
					var body:=f.model.find_child("Body",true,false) as MeshInstance3D
					var morph:Dictionary=body.get_meta("morph")
					if not slots:
						var upper:=false
						var lower:=false
						var dye:PackedVector2Array=morph.arrays[Mesh.ARRAY_TEX_UV2]
						for source:int in morph.lining:
							upper=upper or roundi(dye[source].y*16)==1
							lower=lower or roundi(dye[source].y*16)==2
						assert(lower and upper==(sex=="f"),str([race,sex,level,upper,lower]))
						tested+=1
					for t:float in [0.,1.]:
						f.reshape(t,1.,t)
						f.player.advance(.21)
						var mesh:=body.mesh.surface_get_arrays(0)
						var v:PackedVector3Array=mesh[Mesh.ARRAY_VERTEX]
						assert(mesh[Mesh.ARRAY_BONES].size()==4*v.size())
						for i in range(0,v.size(),19):assert(v[i].is_finite())
						count+=1
					assert(f.select("steel_sabre","slash_1h"))
					f.player.advance(.24)
					f.model.free()
					await process_frame
	holder.free()
	print("Wardrobe23 OK · ",tested," bare lining checks · ",count," walking morphs · 3 kits plus bare, 6 heroes and 4 LOD")
	quit()
