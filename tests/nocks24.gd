extends SceneTree
## A bow on the ground keeps its baked string. A mounted bow needs only
## the single elastic string, ending at its own nocks even between clips.
const Rig:=preload("res://modules/art/studio_rig.gd")

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	var actor:=Rig.new()
	actor.configure(VDRaces.default_appearance(&"human"),{"sex":"f","layers":true},{},"world")
	for lod in 4:
		assert(actor.build(holder,lod,"fists","idle"))
		for id:String in ["barbed_bow","longbow","bow"]:
			assert(actor.select(id,"bow_draw"))
			var held:=actor.mount as Rig.Studio.Grip
			var size:=.514 if id=="barbed_bow" else .679
			assert(is_equal_approx(held.nock,size))
			if id!="bow":
				var dropped:=Rig.Studio.create_weapon(id,lod)
				var full:=dropped.get_child(0) as MeshInstance3D
				var bow:=held.item.get_child(0) as MeshInstance3D
				assert(full.mesh.surface_get_array_len(0)>bow.mesh.surface_get_array_len(0))
				dropped.free()
			for clip:String in ["bow_draw","bow_hold","bow_release"]:
				assert(actor.select(id,clip))
				for k in 13:
					actor.player.seek(k/12.*actor.player.current_animation_length,true)
					held.align_grip()
					assert(held.cord.get_surface_count()==1 and held.last_center.is_finite())
			assert(held.last_center==Vector3(-.047,0,0))
	holder.free()
	print("Nocks24 OK · three bows at four LOD from draw to release")
	quit()
