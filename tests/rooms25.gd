extends "res://tests/city25.gd"
# Traverse the actual flight in both directions. No room or progress setter
# after the first street position. Optional full tour probes each other floor.
var transitions:=0

func walk_stairs(clock:int,angle:float)->void:
	var plan:Dictionary=g.town.walk.plans.tavern
	var landing:=Vector2(plan.stairs.x,2.4)
	var door:=Vector2(0,plan.depth*.5+3.)
	var pose:=Vector3(angle,48.,10.4)
	var reached:=false
	g.clock=clock/1440.
	target="tavern"
	position_at(target,door)
	assert(not g.town.walk.room)
	app.scene.views.fill(pose)
	for k in 4:
		app.scene.update_view(0.,false)
		await process_frame
	var first:=app.scene.port.transitions
	var before:=serial
	for waypoint:Vector2 in [Vector2(0,landing.y),landing,Vector2(landing.x,plan.stairs.back-.65),landing,Vector2(0,landing.y),door]:
		var aim:Vector3=g.town.transforms.tavern*Vector3(waypoint.x,0,waypoint.y)
		var goal:=g.town.center+Vector2(aim.x,aim.z)
		for n in 35:
			var old:=g.position
			for i in 2:
				var to:=goal-g.position
				if to.length()>.015:g.walk(to.normalized().rotated(PI/4),minf(.05,to.length()/3.7))
			g.advance_time(.10,old!=g.position)
			g.clock=clock/1440.
			if g.town.walk.level==1 and not g.town.walk.climbing:reached=true
			var s:=app.scene
			s.update_view(.1,g.position!=old)
			app.refresh_hud()
			assert(s.profile.is_equal_approx(pose) and is_equal_approx(s.camera.size,pose.z))
			var kit:Dictionary=s.port.kits.tavern
			assert(kit.outside.visible==g.town.walk.room.is_empty())
			assert((kit.inside.get_child_count()>0)==(g.town.walk.room=="tavern"))
			assert(s.port.loaded==(g.town.walk.level if g.town.walk.room else -1))
			await process_frame
			if capture:
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_jpg(dir.path_join("p%04d.jpg"%serial),.88)==OK)
			serial+=1
			if goal.distance_to(g.position)<.02:break
		assert(goal.distance_to(g.position)<.02)
	assert(reached and not g.town.walk.room and app.scene.port.transitions==first+4)
	transitions+=4
	print("STAIRS ",clock," · ",serial-before," frames · ",angle)

func audit()->void:
	var count:=0
	var private_count:=g.town.walk.private_lots.size()
	assert(private_count)
	for tier in 4:
		app.settings.activate(tier)
		app.show_world(g)
		await process_frame
		var town:=app.scene.port
		for stall:String in ["produce","apothecary"]:
			var fixture:Transform3D=g.town.transforms[stall]
			var p:=fixture*Vector3(0,0,-1.82)
			place_at(Vector2(p.x,p.z))
			await observe(Vector3(-45.+rad_to_deg(fixture.basis.get_euler().y),31,9.),stall)
			var found:=false
			for node:Node3D in town.blockers:
				if node.get_parent().transform.is_equal_approx(fixture):
					assert(town.blockers[node][2])
					found=true
			assert(found)
		for style in 2:
			app.scene.style_mode=style
			g.clock=.49 if style==0 else .03
			for id:String in Places:
				target=id
				var plan:Dictionary=g.town.walk.plans[id]
				var outside:=Vector2(0,plan.depth*.5+1.32)
				position_at(id,outside)
				for k in 12:
					await observe(Vector3(30*k,26.+k*2.7,16.-k*.80),"round")
					assert(town.kits[id].outside.visible and not town.kits[id].inside.visible)
					assert(town.blockers.size()==town.kits.size()+private_count+3+int(not town.close_home.is_empty()))
					assert(town.fronts.size()<=2 and town.storeys.size()<=2)
					for node:Node3D in town.blockers:
						var entry:Array=town.blockers[node]
						for piece:Array in entry[1]:
							assert(piece[3]==entry[2])
							assert(piece[0].visible)
							assert(piece[0].cast_shadow==(3 if entry[2] else piece[2]))
				for floor_id in plan.floors.size():
					var at:Vector2=Places[id] if not floor_id else Vector2(plan.stairs.x,plan.stairs.back-.78)
					position_at(id,at,floor_id)
					await observe(Vector3(67.,38.,9.),"room")
					assert(town.active==id and town.loaded==floor_id)
					assert(town.kits[id].inside.get_child_count()==floor_id+1 and not town.close_home)
					count+=1
				position_at(id,outside)
				await observe(Vector3(67.,38.,9.),"exit")
				assert(not town.active and town.kits[id].inside.get_child_count()==0)
				for node:Node3D in town.blockers:
					assert(node.find_children("*","Light3D",true,false).is_empty())
					assert(node.find_children("*","GPUParticles3D",true,false).is_empty())
					assert(node.find_children("*","CPUParticles3D",true,false).is_empty())
	print("AUDIT ",count," floor visits, ",private_count," private homes, ",checks," checked pieces")

func run()->void:
	VDQuality.simulate_mobile=true
	root.add_child(app)
	capture=DisplayServer.get_name()!="headless"
	if capture:
		dir=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(dir)
	app.slot=Main.SaveSlot.new("user://rooms25.json")
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.weather=1
	app.settings.style_mode=0
	setup_scene("Парус")
	for i in 4:await walk_stairs(ANGLES[i][1],[6.,-41.,32.,-19.][i])
	assert(transitions==16)
	if not capture:await audit()
	app.free()
	await process_frame
	await process_frame
	quit()
