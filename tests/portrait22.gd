extends SceneTree
## Check actual referenced triangles. The original GLB also contains
## unreferenced head and hair vertices. They must not satisfy these checks.
const Rig:=preload("res://modules/art/studio_rig.gd")
const MOODS:=["cute","neutral","serious","grim","intimidating"]
var holder:=Node3D.new()
var checks:=0
var failed:=false

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		push_error(label)
		failed=true

func surface(r:Rig)->Array:
	return r.model.find_child("Body",true,false).mesh.surface_get_arrays(0)

func has_fins(r:Rig)->bool:
	var a:=surface(r)
	var tags:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	for i in a[Mesh.ARRAY_INDEX]:
		if roundi(tags[i].x*16.)==6:return true
	return false

func portrait(r:Rig,zone:int)->int:
	var a:=surface(r)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var ws:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var pose:=PackedVector3Array()
	var tone:=PackedColorArray()
	var valid:=true
	for i in a[Mesh.ARRAY_INDEX]:
		if roundi(tags[i].x*16)!=zone:continue
		var offset:int=i*4
		var w:=ws[offset]+ws[offset+1]+ws[offset+2]+ws[offset+3]
		if not v[i].is_finite() or absf(w-1.)>.001 or n[i].length()<.95:valid=false
		pose.append(v[i])
		tone.append(c[i])
	check(valid and pose.size()>0,"invalid mesh zone %d"%zone)
	return hash([pose,tone])

func build(race:StringName,sex:String,key:String,value:Variant,lod:int)->Rig:
	var r:=Rig.new()
	var shape:=VDRaces.default_appearance(race)
	var details:={"sex":sex,"mood":"neutral","layers":true}
	if key=="mood":details.mood=value
	else:shape[key]=value
	r.configure(shape,details,{},"creator")
	check(r.build(holder,lod,"fists","idle"),"build")
	return r

func run()->void:
	root.add_child(holder)
	for race:StringName in [&"human",&"draconid"]:
		for sex:String in ["f","m"]:
			if race==&"human" and sex=="m":continue
			var groups:={"mood":MOODS,"face":range(3),"markings":range(4),"eyes":range(5)}
			if race==&"draconid":
				groups.horns=range(4)
				groups.crest=range(3)
			for key:String in groups:
				var seen:={}
				for value:Variant in groups[key]:
					var r:=build(race,sex,key,value,0)
					var zone:int={"eyes":14,"horns":15,"crest":6,"mood":1}.get(key,2)
					if key=="crest" and value==2:
						check(not has_fins(r),"no cheek fins")
					else:
						var signature:=portrait(r,zone)
						check(not seen.has(signature),"%s %s %s %s"%[race,sex,key,value])
						seen[signature]=true
					if race==&"draconid" and key=="horns":
						var a:=portrait(r,5)
						r.reshape(1.,1.26,1.)
						check(portrait(r,5)!=a,"tail width")
						r.reshape(.0,1.,.5)
						check(portrait(r,5)==a,"reversible tail")
					r.model.free()
					await process_frame
			for lod in range(1,4):
				var r:=build(race,sex,"mood","cute",lod)
				for zone in [1,2,12,14]:portrait(r,zone)
				r.model.free()
				await process_frame
	holder.free()
	print("Portrait22 ",checks," checks · failed=",failed)
	quit(int(failed))
