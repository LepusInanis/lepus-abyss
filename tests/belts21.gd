extends SceneTree
## Run on the intact dev.10 checkout too. Each belt has a clean approach.
## Distances in metres. Compare visible actor IDs using their actual rendered
## pixel contribution, not only the population count or a projected origin.
const Field:=preload("res://modules/world/expedition.gd")
const J:=Field.Journey
const Save:=preload("res://modules/core/save_slot.gd")
const ROUTES:={
	"port":[Vector2(-41,-83),Vector2(-51,-83)],
	"coast":[Vector2(-63,0),Vector2(-82,0)],
	"wood":[Vector2(-124,-5),Vector2(-144,-5)],
	"water":[Vector2(-91,21),Vector2(-112,21)],
	"ridge":[Vector2(-117,-46),Vector2(-142,-48)],
	"night":[Vector2(-145,-10),Vector2(-161,-15)]}
var folder:String
var seen:={}
var fs:FileAccess
var frames:=0

func _initialize() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func measure(scene:Field,route:String,seed_id:int,t:int) -> void:
	var g:=scene.game
	var wild:=scene.wildlife
	var cam:=scene.camera
	var stamps:=PackedFloat32Array()
	for frame in 2:
		var begin:=Time.get_ticks_usec()
		scene.update_view(0.,true)
		await RenderingServer.frame_post_draw
		stamps.append((Time.get_ticks_usec()-begin)*.001)
	var draws:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var img:=root.get_texture().get_image()
	if seed_id==0 and t==2:
		img.save_jpg(folder.path_join(route+".jpg"),.92)
	var count:=0
	var danger:=0
	var active:=0
	var lit:=0
	var entered:=0
	var visible:=0
	var materials:={}
	for id:String in scene.models:
		var holder:=scene.models[id]
		if holder.visible:
			for m:MeshInstance3D in holder.find_children("*","MeshInstance3D",true,false):
				if not m.mesh:continue
				for i in m.mesh.get_surface_count():materials[m.get_active_material(i)]=true
	var seen_count:=0
	for a in g.ecology.animals:
		if a.pos.distance_squared_to(g.position)<324. and not a.retired and not a.absent:active+=1
		if a.id not in wild.actors:continue
		var actor:=wild.actors[a.id]
		if not actor.is_visible_in_tree():continue
		var at:=actor.global_position+Vector3.UP*.37
		if not cam.is_position_in_frustum(at):continue
		visible+=1
		# Freeze animation/physics and compare a paired render in a 19x19
		# region around the torso. Ignore individual noisy pixels.
		var px:=Vector2i(cam.unproject_position(at)*Vector2(img.get_size())/root.get_visible_rect().size)
		actor.hide()
		await RenderingServer.frame_post_draw
		var without:=root.get_texture().get_image()
		actor.show()
		var changed:=0
		for x in range(maxi(0,px.x-9),mini(img.get_width(),px.x+10)):
			for y in range(maxi(0,px.y-9),mini(img.get_height(),px.y+10)):
				var diff:=img.get_pixel(x,y)-without.get_pixel(x,y)
				changed+=int(absf(diff.r)+absf(diff.g)+absf(diff.b)>.27)
		if changed<5:continue
		count+=1
		if seen.has(a.id):continue
		seen[a.id]=true
		seen_count+=1
		if g.ecology.hostile(a,a.pos+Vector2.RIGHT,2):danger+=1
	for cell:Vector2i in scene.chunks:
		var centre:Vector2=(Vector2(cell)+Vector2.ONE*.5)*12
		if cam.is_position_in_frustum(g.island.point(centre)):lit+=1
	for obj:String in scene.models:
		if g.island.objects.has(obj) and obj not in seen and not g.island.Land.protected(g.island.objects[obj].at) and g.island.objects[obj].at.distance_to(g.position)<10:
			seen[obj]=true
			entered+=1
	fs.store_csv_line([str(seed_id),route,str(t),str(g.ecology.animals.size()),str(wild.actors.size()),str(active),str(visible),str(count),str(seen_count),str(danger),str(entered),str(scene.chunks.size()),str(lit),str(scene.pending.size()),str(materials.size()),str(draws),str(OS.get_static_memory_usage()/1048576.),str(stamps[0]),str(stamps[1])])
	frames+=2

func run() -> void:
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	fs=FileAccess.open(folder.path_join("belts.csv"),FileAccess.WRITE)
	fs.store_line("seed,route,t,generated,loaded,active,in_view,visible,encounters,territorial,resources,chunks,centres,queue,materials,draws,MiB,arrival_ms,steady_ms")
	VDQuality.simulate_mobile=true
	var index:=0
	for phrase:String in ["Ива","Маяк","Лес"]:
		var g:=J.new(phrase,J.Island.VERSION,true)
		g.position=Vector2(-41,-83)
		g.guide.configure(false)
		g.ecology.open_frontier()
		g.ecology.aggression=2
		var scene:=Field.new()
		root.add_child(scene)
		scene.provider=CLFieldProvider.new()
		scene.weather_mode=1
		scene.setup(g,2,2)
		scene.set_process(false)
		for route:String in ROUTES:
			seen={}
			g.clock=.02 if route=="night" else .5
			for i in 6:
				g.position=ROUTES[route][0].lerp(ROUTES[route][1],i*.2)
				g.island.stream_around(g.position)
				g.ecology.advance(.21,g.clock,g.position,g.site)
				await measure(scene,route,index,i)
			fs.flush()
			print("BELT ",index," ",route," ",frames)
		scene.free()
		await process_frame
		index+=1
	fs.close()
	print("BELTS OK ",frames)
	quit()
