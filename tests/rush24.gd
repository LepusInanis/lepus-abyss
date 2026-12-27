extends "res://tests/deep21_movie.gd"
## G7 · Same input before and after the patch. No fighting, no stealth,
## no bonus items or character development. Place a new hero by each door.
## Follow the shortest route to the cache. Check for the first item in hand
## after returning to the real exit. Capture only when a folder is provided.
const WALK:={
	"mine":[[11,0],[11,-6]],
	"crypt":[[0,-12],[-7,-12]],
	"amber":[[-10,0],[-10,9]],
	"roost":[[0,-7],[14,-7]],
	"tide":[[-9,0],[-9,-7],[-16,-7]]
}
var stopped:=false
var enemies_seen:=0

func tick(count:int,axis:=Vector2.ZERO)->void:
	for i in count:
		if stopped:return
		app.controls.drive(axis.rotated(PI/4+app.scene.yaw))
		for sub in 2:
			if app.screen!="death":app._physics_process(.05)
		if folder:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("%s%04d.jpg"%[id,frame]),.87)==OK)
		elif frame%20==0:await process_frame
		frame+=1
		enemies_seen=maxi(enemies_seen,g.encounter.pending.size())
		stopped=app.screen=="death"

func sprint(goal:Vector2)->void:
	for n in 110:
		var step:=goal+base-g.position
		if step.length()<.23 or stopped:break
		await tick(1,step.normalized())
	app.controls.reset()
	assert(stopped or (goal+base).distance_to(g.position)<.24)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args and args[0]!="-":folder=args[0]
	var keys:Array=args.slice(1) if args.size()>1 else WALK.keys()
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(0)
	app.settings.weather=1
	app.settings.style_mode=2
	for key:String in keys:
		id=key
		frame=0
		stopped=false
		enemies_seen=0
		app.slot=Main.SaveSlot.new("user://rush24"+id+".json")
		g=Main.Journey.new("Прилив",7,true)
		g.encounter.mode=2
		g.vitals.mode=1
		g.guide.configure(false)
		assert(g.origin.begin(g,"haven"))
		assert(not g.cargo.cells and not g.market.purse)
		g.position=g.depths.doors[id]+Vector2.DOWN*1.65
		g.town.align(g.position)
		g.island.stream_around(g.position)
		app.start(g)
		await tick(6)
		app.command("nearby")
		base=g.depths.BASE[id]
		assert(g.depths.active==id)
		await tick(4)
		for point:Array in WALK[id]:await sprint(Vector2(point[0],point[1]))
		if not stopped:
			await tick(2)
			app.command("nearby")
			await tick(3)
		var waited:=0
		while not stopped and not g.depths.report(id).found and waited<18:
			await tick(1)
			waited+=1
			if waited%6==0:app.command("nearby")
		if not stopped and g.depths.report(id).found:
			await tick(3)
			app.command("nearby")
			await tick(3)
			if app.screen=="loot":app.command("take/all")
			if app.screen!="play":app.command("resume")
			await tick(3)
		var loot_id:String=g.depths.CONTENT[id].keys()[0]
		await sprint(Vector2(WALK[id][-2][0],WALK[id][-2][1]))
		if WALK[id].size()==3:await sprint(Vector2(WALK[id][0][0],WALK[id][0][1]))
		await sprint(Vector2.ZERO)
		if not stopped:
			await tick(1)
			app.command("nearby")
			await tick(5)
		var result:=g.depths.report(id)
		assert(not result.clear and not result.boss and (stopped or not g.depths.active))
		print("RUSH ",JSON.stringify([id,frame,result.found,g.inventory.get(loot_id,0),roundi(g.vitals.health),not g.depths.active,enemies_seen]))
	app.queue_free()
	await process_frame
	quit()
