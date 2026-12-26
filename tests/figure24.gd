extends SceneTree
## Inspect the actual private surfaces on both sides of each wrist,
## reversibility of the editor and unchanged attack contact clocks.
const Rig:=preload("res://modules/art/studio_rig.gd")
const Traveler:=preload("res://modules/art/traveler.gd")
const Arm:=preload("res://studio/runtime/armature.gd")
const Wardrobe:=preload("res://tests/tailor23.gd").SETS
var actors:=0
var contacts:=0
var seams:=0
var deltas:=0

func _initialize()->void:
	run.call_deferred()

func points(actor:Rig,id:String)->PackedVector3Array:
	var surface:=actor.model.find_child(id,true,false) as MeshInstance3D
	return surface.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func wrists(actor:Rig)->void:
	var body:=actor.model.find_child("Body",true,false) as MeshInstance3D
	var morph:Dictionary=body.get_meta("morph")
	var arm:=points(actor,"Body")
	var last:int=morph.arm_start
	var count:int=morph.arms.size()/2
	var ring:int=Arm.SEGMENTS[actor.lod]
	assert(count>0)
	var palm:={}
	for p:Vector3 in points(actor,"Hands"):
		palm[Vector3i((p*10000.).round())]=true
	for i in 2:
		last+=count
		for j in ring:
			var spot:=arm[last-1-j]
			assert(palm.has(Vector3i((spot*10000.).round())),str([actor.look.race,actor.details.sex,actor.lod,i,j]))
			seams+=1

func motion(actor:Rig)->void:
	var traveler:=Traveler.new()
	traveler.rig=actor
	traveler.root=actor.model.get_parent()
	var player:=actor.player
	for id:String in ["sword","spear","iron_maul","bow"]:
		var light:Animation
		for heavy:bool in [false,true,false]:
			var delay:=.446 if heavy else .24
			traveler.attack(id,Vector2.DOWN,delay,heavy)
			assert(actor.item==id)
			var clip:=player.get_animation(player.current_animation)
			var phase:=.29 if id=="bow" else .50
			assert(is_equal_approx(clip.length*phase/player.speed_scale,delay))
			if not heavy or id=="bow":
				assert(not light or light==clip)
				light=clip
			else:
				assert(light!=clip)
				var turned:=false
				for i in clip.get_track_count():
					if clip.track_get_type(i)!=Animation.TYPE_ROTATION_3D:continue
					var t:=clip.length*phase
					assert(clip.rotation_track_interpolate(i,t).is_equal_approx(light.rotation_track_interpolate(i,t)))
					if not clip.rotation_track_interpolate(i,.5*t).is_equal_approx(light.rotation_track_interpolate(i,.5*t)):
						turned=true
				assert(turned)
			contacts+=1

func run()->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	for lod in 4:
		for set_id in [0,1]:
			var tri:=0
			var vertices:=0
			var draws:=0
			var elapsed:=0
			for race:StringName in VDRaces.IDS:
				for sex:String in ["m","f"]:
					var actor:=Rig.new()
					actor.configure(VDRaces.default_appearance(race),{"sex":sex,"layers":true},Wardrobe[set_id],"creator")
					var timer:=Time.get_ticks_usec()
					assert(actor.build(holder,lod,"fists","idle"))
					elapsed+=Time.get_ticks_usec()-timer
					for m:MeshInstance3D in actor.model.find_children("*","MeshInstance3D",true,false):
						if m.visible:
							tri+=m.mesh.surface_get_array_index_len(0)/3
							vertices+=m.mesh.surface_get_array_len(0)
							draws+=m.mesh.get_surface_count()
					var initial:=points(actor,"Body")
					for key:String in ["muscle","waist","hips"]:
						for v:float in [1.,0.]:
							var params:={"muscle":.5,"waist":.5,"hips":.5}
							params[key]=v
							actor.reshape(0.,1.,.5,params)
							assert(points(actor,"Body")!=initial)
							deltas+=1
					actor.reshape(0.,1.,.5,{"muscle":.5,"waist":.5,"hips":.5})
					assert(initial==points(actor,"Body"))
					for extreme:float in [0.,1.]:
						actor.reshape(extreme,1.,extreme,{"muscle":extreme,"waist":extreme,"hips":extreme})
						wrists(actor)
					if set_id==0:motion(actor)
					actor.model.free()
					actors+=1
					await process_frame
			print("LOD ",lod," kit ",set_id," vertices ",vertices/6," tris ",tri/6," surfaces ",draws/6.," build_us ",elapsed/6)
	holder.free()
	print("Figure24 OK · ",actors," actors · ",seams," wrist pairs · ",deltas," morph checks · ",contacts," contacts")
	quit()
