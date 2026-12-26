extends SceneTree
# Diagnostic only. Teleport between matched, physically accessible room samples.
# Frame timings include live game scene updates and rendering, not travel to the door.
const Main:=preload("res://main.gd")
const Places:={"guild":Vector2(.84,-.25),"forge":Vector2(.62,1.96),"townhouse":Vector2(0,.26),
	"cottage":Vector2(0,1.75),"fishery":Vector2(0,1.65),"tavern":Vector2(0,2.3),
	"warehouse":Vector2(0,1.94),"workshop":Vector2(-.46,.12)}
var app:=Main.new()
var g:=Main.Journey.new("Парус",6,true)
var dir:=""
var measured:=0

func _initialize()->void:run.call_deferred()

func rss()->int:
	var f:=FileAccess.open("/proc/self/status",FileAccess.READ)
	if f:
		while not f.eof_reached():
			var s:=f.get_line()
			if s.begins_with("VmRSS:"):return s.to_int()
	return 0

func position_at(room:String,local:Vector2,level:=0)->void:
	var v:Vector3=g.town.transforms[room]*Vector3(local.x,0,local.y)
	g.position=g.town.center+Vector2(v.x,v.z)
	g.town.align(g.position)
	g.town.walk.level=level
	if level:g.town.walk.progress=1.
	g.town.walk.locate()
	g.island.stream_around(g.position)

func frame(step:=.033)->void:
	app.scene.update_view(step,false)
	app.refresh_hud()
	await process_frame
	await RenderingServer.frame_post_draw

func metric()->Array:
	return [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)]

func series(room:String,level:int,profile:int)->void:
	var scene:=app.scene
	var walk:=g.town.walk
	position_at(room,Vector2(0,walk.plans[room].depth*.5+1.3))
	await frame(0)
	var began:=Time.get_ticks_usec()
	position_at(room,Places[room],level)
	assert(walk.room==room)
	if level:
		var plan:Dictionary=walk.plans[room]
		position_at(room,Vector2(plan.stairs.x,plan.stairs.back-.78),1)
	assert(walk.level==level,room)
	await frame(0)
	var entry:=(Time.get_ticks_usec()-began)*.001
	for k in 6:await frame()
	var inside:Node3D=scene.port.kits[room].inside
	var meshes:=0
	var parts:=0
	for child:MeshInstance3D in inside.find_children("*","MeshInstance3D",true,false):
		if child.is_visible_in_tree():
			meshes+=1
			parts+=child.mesh.get_surface_count()
	var samples:=[]
	var cpu:=[]
	for i in 12:
		var start:=Time.get_ticks_usec()
		scene.update_view(.033,false)
		app.refresh_hud()
		cpu.append((Time.get_ticks_usec()-start)*.001)
		await process_frame
		await RenderingServer.frame_post_draw
		samples.append((Time.get_ticks_usec()-start)*.001)
	cpu.sort()
	samples.sort()
	var normal:=metric()
	if dir:root.get_texture().get_image().save_jpg(dir.path_join(room+str(level)+".jpg"),.95)
	var staff:Array=scene.residents.actors.values()+scene.residents.neighbours.values()
	for a:Node3D in staff:a.hide()
	for i in 2:await frame()
	var bare:=metric()
	inside.hide()
	for i in 2:await frame()
	var outside:=metric()
	inside.show()
	for a:Node3D in staff:a.show()
	print("ROOM ",JSON.stringify([room,level,profile,meshes,parts,normal,bare,outside,staff.size(),scene.local_lights.size(),scene.chunks.size(),rss(),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),Performance.get_monitor(Performance.MEMORY_STATIC),entry,cpu[6],samples[6],samples[11],scene.covered_quay,scene.port.change_us]))
	measured+=1

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args and args[0]!="-":dir=args[0]
	var profile:=int(args[1]) if args.size()>1 else 3
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://room.json")
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(profile)
	g.guide.configure(false)
	g.clock=.05 if "night" in args else .49
	assert(g.origin.begin(g,"haven"))
	app.start(g)
	for i in 8:await frame()
	for place:String in Places:
		for floor_index in g.town.views[place].floors.size():
			await series(place,floor_index,profile)
	position_at("tavern",Vector2(0,8))
	await frame(0)
	assert(not app.scene.indoor and measured>=8)
	print("ROOMS OK ",measured)
	app.free()
	await create_timer(.2).timeout
	quit()
