extends "res://tests/interiors23b.gd"
# Main client, one fixed route per sightline. Starting points are camera
# fixtures in district metres, reconstructed from landmarks (no device pose).
const ANGLES:=[
	[7126,905,Vector2(-14.4,6.4),64.],
	[7129,992,Vector2(1.,15.2),-141.],
	[7130,1052,Vector2(15.7,1.9),-54.],
	[7132,1103,Vector2(2.1,-8.6),35.]]
var serial:=0
var trace:FileAccess
var checks:=0
var completed:=0
var switches:=0
var last_front:=""
var target:=""
var capture:=false
func setup_scene(seed_name:String)->void:
	g=Main.Journey.new(seed_name,7,true)
	g.guide.configure(false)
	g.vitals.mode=0
	g.encounter.mode=0
	assert(g.origin.begin(g,"haven"))
	g.clock=.49
	app.start(g)
func place_at(p:Vector2)->void:
	g.position=g.town.center+p
	g.town.align(g.position)
	g.island.stream_around(g.position)
	assert(not g.town.walk.room)
func observe(pose:Vector3,tag:String,move:=false)->void:
	var s:=app.scene
	s.views.fill(pose)
	var t:=Time.get_ticks_usec()
	s.update_view(0.,move)
	app.refresh_hud()
	var cpu:=Time.get_ticks_usec()-t
	if capture:
		await process_frame
		await RenderingServer.frame_post_draw
	elif serial%10==0:await process_frame
	var dt:=Time.get_ticks_usec()-t
	var port:=s.port
	assert(port and port.active==g.town.walk.room)
	assert(s.profile.is_equal_approx(pose))
	if last_front!=port.close_home:switches+=1
	last_front=port.close_home
	var behind:=[]
	for id:String in port.kits:
		var kit:Dictionary=port.kits[id]
		var open:=id==port.active
		assert(kit.outside.visible!=open)
		if open:
			assert(kit.inside.visible and not kit.distant.visible)
			continue
		assert(kit.inside.get_child_count()==0)
		if kit.distant!=kit.outside:assert(not kit.distant.visible)
		var data:Array=port.blockers[kit.outside]
		if data[2]:behind.append(id)
		for row:Array in data[1]:
			var mesh:MeshInstance3D=row[0]
			assert(mesh.is_visible_in_tree() and mesh.mesh!=null)
			if mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				assert(mesh.get_node("Sightline").is_visible_in_tree())
			checks+=1
	if trace:
		var kit:Dictionary=port.kits[target]
		var data:Array=port.blockers[kit.outside]
		var aabb:AABB=data[0]
		var rect:=Rect2()
		for n in 8:
			var corner:=s.camera.unproject_position(aabb.get_endpoint(n))
			rect=rect.expand(corner) if n else Rect2(corner,Vector2.ZERO)
		var screen:=root.get_visible_rect().intersects(rect)
		var lod:="near" if kit.distant!=kit.outside else "far"
		var state:="inside" if port.active==target else ("sight" if data[2] else ("facade" if screen else "off"))
		trace.store_csv_line(PackedStringArray([serial,tag,target,aabb.get_center(),aabb.size,g.position,g.island.chunk_at(g.position),s.camera.position,pose,rect,screen,lod,kit.outside.visible,state,behind,cpu,dt,metric()[0],rss()]))
	if capture:
		assert(root.get_texture().get_image().save_jpg(dir.path_join("p%04d.jpg"%serial),.94)==OK)
	serial+=1
func force_shader(mat:ShaderMaterial,shader:Shader)->void:
	mat.shader=shader
	var board:=app.scene.port
	board.previous_eye=Vector3.INF
	for key:String in ["grain","dusk","abyss"]:
		mat.set_shader_parameter(key,board.exterior.get_shader_parameter(key))
func run()->void:
	var args:=OS.get_cmdline_user_args()
	capture=DisplayServer.get_name()!="headless"
	VDQuality.simulate_mobile=true
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://walls25.json")
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.weather=1
	app.settings.style_mode=0
	setup_scene("Парус")
	if "probe" in args:
		var mat:=app.scene.port.curtain
		assert("depth_prepass_alpha" in mat.shader.code, "The probe requires the dev.3 control worktree")
		var shader:=Shader.new()
		shader.code=mat.shader.code.replace(", depth_prepass_alpha","")
		force_shader(mat, shader)
	if capture:
		dir=args[0]
		DirAccess.make_dir_recursive_absolute(dir)
		trace=FileAccess.open(dir+"/walls.csv",FileAccess.WRITE)
		trace.store_line("frame,route,building,centre,bounds,hero,chunk,camera,pose,projected,screen,lod,visible,state,veils,cpu_us,frame_us,calls,rss_kib")
	for i in 4:
		var a:Array=ANGLES[i]
		var id:String=["cottage","townhouse","warehouse","forge"][i]
		g.clock=a[1]/1440.
		place_at(a[2])
		target=id
		app.scene.views.fill(Vector3(a[3],36,16.))
		if capture:
			for k in 4:await frame(0)
		for n in (1 if "fast" in args else 35):
			var t:=n/34.
			await observe(Vector3(a[3]+360.*t,36.-6.*sin(t*TAU),13.+3.*cos(t*TAU)),str(a[0]))
		if "fast" in args:continue
		target="tavern"
		var plan:Dictionary=g.town.walk.plans.tavern
		for point:Vector2 in [Vector2(0,plan.depth*.5+1.4),Places.tavern,Vector2(plan.stairs.x,plan.stairs.back-.78),Vector2(0,plan.depth*.5+1.4)]:
			var upper:=point.x>2.
			position_at("tavern",point,1 if upper else 0)
			assert(g.town.walk.level==int(upper))
			for n in (3 if capture else 1):
				await observe(Vector3(a[3],39.,12.),str(a[0])+"_floor")
	if not "fast" in args:
		for seed_name:String in ["Парус"] if capture else ["Парус","Феникс","Бархан"]:
			if seed_name!="Парус":setup_scene(seed_name)
			target="guild"
			g.clock=905./1440.
			for cycle in (1 if capture else 10):
				place_at(Vector2(-.8,-3.6) if capture else Vector2(-2.95,-1.2))
				# Extend the test walk well beyond both hysteresis thresholds.
				var leg:=31 if capture or cycle%2 else 43
				var heading:=Vector2(.095 if capture else .279,-1.).normalized()
				for step in leg*2:
					var v:=heading*(1. if step<leg else -1.)
					var pace:=.89 if cycle%2 else .63
					for sub in 2:g.walk(v.rotated(PI/4)*pace,.05)
					var t:=float(step)/(leg*2-1)
					await observe(Vector3(-37.+360.*t,39.+8.*sin(t*TAU),12.+4.*cos(t*TAU)),"guild"+str(cycle),true)
					if step==leg-1:
						assert(g.town.point().y< -9.)
						assert(app.scene.port.close_home=="guild")
				assert(g.town.point().y> -4.)
				if not capture:
					assert(app.scene.port.close_home!="guild")
					completed+=1
			print("TRAVEL ",seed_name," checks ",checks," near swaps ",switches)
	print("WALLS ",serial," laps ",completed," checks ",checks," near swaps ",switches)
	app.free()
	await process_frame
	await process_frame
	quit()
