extends SceneTree
## Six passers at one distance, like the city path. For paired measurements
## pass the path to a separate copy of the previous Studio script directory.
## Keep imports, renderer and GLBs identical. Explicitly warm both scenes.
const Current:=preload("res://studio/runtime/studio.gd")
const SAMPLES:=8
var groups:Array[Node3D]=[]
var rows:Array=[]

func _initialize()->void:
	run.call_deferred()

func group(source:Script,rev:String)->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	groups.append(holder)
	var tri:=0
	var weights:=0
	var skin:=0
	var surfaces:=0
	var mats:={}
	var setup:=[]
	for race:StringName in VDRaces.IDS:
		for sex:String in ["m","f"]:
			var n:=holder.get_child_count()
			var shape:=VDRaces.default_appearance(race)
			var view:={"schema":1,"type":"creation.view","context_id":"passer","state_rev":0,
				"data":{"look":shape,"race":race,"clip":"walk_free","phase":n/6.}}
			var began:=Time.get_ticks_usec()
			var avatar:Node3D=source.from_view(view,2,{"sex":sex,"preview":["traveler","light","medium"][n%3]})
			setup.append(Time.get_ticks_usec()-began)
			assert(avatar)
			holder.add_child(avatar)
			avatar.position.x=(n-2.5)*.85
			var player:=avatar.find_child("AnimationPlayer",true,false) as AnimationPlayer
			player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			for ob:MeshInstance3D in avatar.find_children("*","MeshInstance3D",true,false):
				if not ob.visible:continue
				surfaces+=ob.mesh.get_surface_count()
				for j in ob.mesh.get_surface_count():
					mats[ob.get_active_material(j)]=true
					tri+=ob.mesh.surface_get_array_index_len(j)/3
					var a:=ob.mesh.surface_get_arrays(j)
					if a[Mesh.ARRAY_WEIGHTS]==null:continue
					skin+=a[Mesh.ARRAY_VERTEX].size()
					for w:float in a[Mesh.ARRAY_WEIGHTS]:
						if w>.001:weights+=1
	holder.visible=false
	rows.append({"materials":mats.size(),"setup":setup,"revision":rev,"tri":tri,"surfaces":surfaces,"skinned":skin,"weights":weights,"times":[],"mixer":[]})

func median(sorted:Array)->float:
	var q:=sorted.size()/2
	return .5*(sorted[q]+sorted[q-1])

func sample(index:int,warm:=false)->void:
	var group_node:=groups[index]
	group_node.visible=true
	var players:Array[AnimationPlayer]=[]
	for p:AnimationPlayer in group_node.find_children("*","AnimationPlayer",true,false):players.append(p)
	for frame in SAMPLES+2:
		var start:=Time.get_ticks_usec()
		for p in players:p.advance(1./30.)
		var blend:=Time.get_ticks_usec()-start
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
		else:
			await process_frame
		if frame<2 or warm:continue
		rows[index].times.append(Time.get_ticks_usec()-start)
		rows[index].mixer.append(blend)
		rows[index].calls=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	group_node.visible=false

func run()->void:
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=3.2
	root.add_child(cam)
	cam.position=Vector3(0.,2.8,7.)
	cam.look_at(Vector3(0.,1.1,0.))
	var sun:=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation=Vector3(-.6,.64,0.)
	if OS.get_cmdline_user_args():
		var previous:=load(OS.get_cmdline_user_args()[0].path_join("studio.gd")) as Script
		assert(previous)
		group(previous,"dev.2")
	group(Current,"dev.3")
	for i in groups.size():await sample(i,true)
	for pass_id in 3:
		for i in groups.size():
			await sample(i if pass_id%2==0 else groups.size()-i-1)
	for row:Dictionary in rows:
		row.times.sort()
		row.mixer.sort()
		print("Cost24 · ",JSON.stringify(row)," · frame median us ",median(row.times)," · mixer median us ",median(row.mixer))
	for node in groups:node.free()
	cam.free()
	sun.free()
	quit()
