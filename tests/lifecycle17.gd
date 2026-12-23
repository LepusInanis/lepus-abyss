extends SceneTree
## Stress last-frame unloads, focus loss and swapping rigged skins mid-cycle.
## Separate --headless process in a disposable XDG_DATA_HOME. No phone assumed.
const Main := preload("res://main.gd")
var app := Main.new()
var swaps := 0
var pauses := 0
var initial := -1
var baseline := -1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.set_physics_process(false)
	app.guard.tracking = true
	app.slot = Main.SaveSlot.new("user://lifecycle17.json")
	await process_frame
	for i in 6:
		var race: StringName = VDRaces.IDS[i%3]
		var g := Main.Journey.new("Посвящение",3,true)
		g.guide.configure(false)
		g.encounter.mode = 2
		var profile := VDRaces.default_appearance(race)
		profile.build = 0.0 if i<3 else 1.0
		var style := {"sex":"f" if i<3 else "m","mood":"serious","tail":1.0,"bust":1.0}
		var valid := g.identity.restore({"name":"Лира","race":String(race),"look":profile,"style":style})
		assert(valid)
		g.inventory.sword=1
		g.encounter.durability.sword=10
		var ready := g.equip("sword")
		assert(ready)
		var menu: WeakRef = weakref(app.scene)
		app.start(g)
		await process_frame
		await process_frame
		assert(not menu.get_ref() and app.screen=="play" and app.scene.traveler.rig)
		var rig := app.scene.traveler.rig
		var world: WeakRef = weakref(app.scene)
		for j in 12:
			var ok := rig.select("sword" if j%2==0 else "fists","walk")
			assert(ok)
			rig.player.advance(.11)
			var before: WeakRef = weakref(rig.model)
			var old_lod := rig.lod
			rig.resize([235.0,127.0,55.0][j%3],2)
			await process_frame
			await process_frame
			if old_lod!=rig.lod:
				assert(not before.get_ref())
				swaps+=1
			assert(rig.item==("sword" if j%2==0 else "fists") and rig.player.is_playing())
			if j%4==0:
				app.scene.update_view(.02,true)
				app.notification(Main.NOTIFICATION_APPLICATION_FOCUS_OUT)
				app.propagate_notification(Main.NOTIFICATION_APPLICATION_PAUSED)
				assert(app.screen=="pause" and app.sound.snooze)
				assert(app.history.last_save.state=="ok" and not FileAccess.file_exists(app.guard.path+".active"))
				var restored := app.slot.read_game()
				assert(restored and restored.identity.encode()==g.identity.encode() and restored.hand=="sword")
				app.propagate_notification(Main.NOTIFICATION_APPLICATION_RESUMED)
				assert(not app.sound.snooze and FileAccess.file_exists(app.guard.path+".active"))
				app.back()
				assert(app.screen=="play")
				pauses+=1
		app.show_home()
		await process_frame
		await process_frame
		assert(not world.get_ref() and app.ui.command.get_connections().size()==1)
		assert(app.sound.get_child_count()==10 and app.sound.game==null)
		var nodes:=get_node_count()
		var orphans:=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		if i==0:
			initial=nodes
			baseline=orphans
		assert(orphans<=baseline and nodes<=initial+2)
		print("HOME ",i," nodes=",nodes," orphans=",orphans," audio=",app.sound.get_child_count()," static=",OS.get_static_memory_usage())
	assert(swaps>=60 and pauses==18)
	print("Lifecycle17 · swapped=",swaps," paused=",pauses," saves=",app.history.writes)
	app.free()
	await create_timer(.35).timeout
	quit()
