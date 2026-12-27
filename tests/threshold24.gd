extends "res://tests/interiors23b.gd"
# Staged thresholds isolate lens state from pathfinding. The walking passage
# and touch controllers have separate runs (lens24, orbit23 and belt23b).
func snapshot(expected:Vector3)->void:
	var s:=app.scene
	s.update_view(0.,false)
	assert(s.profile.is_equal_approx(expected) and is_equal_approx(s.camera.size,expected.z))
	var forward:Vector3=s.camera.global_basis.z
	assert(is_equal_approx(atan2(forward.x,forward.z),wrapf(deg_to_rad(expected.x+45.),-PI,PI)))
	assert(is_equal_approx(asin(forward.y),deg_to_rad(expected.y)))
func run()->void:
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://angles24.json")
	app.set_physics_process(false)
	g=Main.Journey.new("Якорь",7,true)
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	app.start(g)
	var w:=g.town.walk
	var plan:Dictionary=w.plans.tavern
	var gate:=Vector2(0,plan.depth*.5+1.35)
	for angle:Vector3 in [Vector3(-130,27,15.4),Vector3(-22,47,10),Vector3(76,53,8.2)]:
		position_at("tavern",gate)
		app.scene.update_view(0.,false)
		app.settings.views.fill(angle)
		snapshot(angle)
		position_at("tavern",Places.tavern)
		snapshot(angle)
		assert(app.scene.indoor and w.room=="tavern")
		position_at("tavern",Vector2(2.99,-2.43),1)
		snapshot(angle)
		assert(w.level==1 and not w.blocked(w.position))
		app.orbit.dirty=true
		assert(app.write_game()==OK)
		var loaded:=app.slot.read_game()
		assert(loaded and loaded.town.walk.level==1)
		var cfg:=Main.Settings.new()
		cfg.read()
		assert(cfg.views[0].is_equal_approx(angle) and cfg.views[1].is_equal_approx(angle))
		position_at("tavern",gate)
		snapshot(angle)
		assert(not app.scene.indoor)
		await process_frame
	g.position=g.island.land.doors.mine+Vector2.RIGHT
	g.town.align(g.position)
	g.island.stream_around(g.position)
	var last:=app.scene.profile
	snapshot(last)
	assert(g.depths.interact_now(g,"mine"))
	snapshot(last)
	assert(app.write_game()==OK and app.slot.read_game().depths.active=="mine")
	assert(g.depths.interact_now(g,"exit"))
	snapshot(last)
	app.free()
	print("Threshold24 · three orbits, two floors, pose after save and mine round trip")
	quit()
