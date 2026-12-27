extends "res://tests/deep21_movie.gd"
## Connected runs. Only initial setup, no position, items or HP changed
## after threshold. Slow capture can sample one frame in every two ticks.
const ROUTES:={
	"mine":[[2,0],0,[11,0],[11,4],1,[11,0],[4,0],"shelter",[11,0],[11,8],2,[11,8],[4,8],"machine",[11,8],[11,0],[11,-6],"cache",[11,0],[11,8],[17,8],3,[17,8],[11,8],[11,0],[0,0]],
	"crypt":[[0,-2],0,[0,-12],1,[-7,-12],"cache",[-8,-12],[-8,-3],"machine",[0,-3],[0,-12],2,[10,-12],[10,-5],3,[10,-12],[0,-12],[-8,-12],[-8,-3],"bells",[0,-3],[0,0]],
	"amber":[[-3,0],0,[-10,0],1,[-10,9],"cache",[-3,9],"machine",[-10,9],[-10,0],[-10,-8],2,[-10,-12],[1,-12],3,[6,-12],[6,0],[0,0]],
	"roost":[[0,-2],0,[0,-7],[6,-7],1,[14,-7],"cache","shelter",[0,-7],[0,-11],2,[0,-17],"shelter",[5,-17],"machine",[9,-17],3,[14,-17],[14,-7],[0,-7],[0,0]],
	"tide":[[-4,0],0,[-9,0],"shelter",[-9,-7],1,[-16,-7],"cache","shelter",[-16,1],2,[-16,6],"machine","shelter",[-16,0],[-19,0],3,[-16,0],[-16,6],[-9,6],[-9,0],[0,0]]
}

func tick(count:int,axis:=Vector2.ZERO)->void:
	for i in count:
		app.controls.drive(axis.rotated(PI/4+app.scene.yaw))
		for sub in 2:app._physics_process(.05)
		if folder and frame%2==0:
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("%s%04d.jpg"%[id,frame/2]),.87)==OK)
		elif not folder and frame%20==0:await process_frame
		frame+=1
		if app.screen=="death" or frame>2000:
			printerr("route failed ",id," ",frame," ",g.position-base)
			quit(1)
			await process_frame

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args and args[0]!="-":folder=args[0]
	var keys:Array=args.slice(1) if args.size()>1 else ROUTES.keys()
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(0 if folder else 1)
	app.settings.weather=1
	app.settings.style_mode=2
	for key:String in keys:
		id=key
		frame=0
		app.slot=Main.SaveSlot.new("user://vault23"+id+".json")
		g=Main.Journey.new("Прилив",7)
		g.encounter.mode=2
		g.guide.configure(false)
		g.skills.rpg.earn("hunt",4500)
		for stat in ["strength","strength","endurance","endurance","vitality"]:g.skills.rpg.invest(stat)
		g.vitals.mode=1
		var weapon:String={"mine":"steel_warpick","crypt":"maul","amber":"steel_sword","roost":"steel_sabre","tide":"steel_maul"}[id]
		g.inventory[weapon]=1
		g.encounter.practice[weapon]=55
		g.inventory.wrap=5
		g.inventory.supper=2
		for item in ["armor.mail","armor.helm","armor.bracers","armor.greaves_iron"]:
			g.inventory[item]=1
			g.cargo.dress(item,g.inventory,g.workshop.tools)
		g.apply_stats()
		assert(g.equip(weapon))
		base=g.depths.doors[id]
		g.position=base+Vector2.DOWN*2.35
		g.island.stream_around(g.position)
		app.start(g)
		await tick(5)
		await travel(Vector2(0,1.3))
		await nearby()
		assert(g.depths.active==id)
		base=g.depths.BASE[id]
		await tick(5)
		for action in ROUTES[id]:
			print(id," ",frame," ",action," ",g.position-base," hp ",g.vitals.health," stamina ",g.vitals.stamina)
			if action is int:
				while g.vitals.stamina<g.vitals.max_stamina*.91 and not g.encounter.pending:await tick(4)
				await skirmish(action)
			elif action is String and action=="shelter":
				for step in 60:
					if g.vitals.stamina>=g.vitals.max_stamina*.92:break
					await tick(3)
			elif action is String and action=="bells":
				var hall:=g.depths.galleries[id]
				assert(hall.mouth==Vector2(-10,-3))
				await travel(hall.points[0])
				await nearby()
				assert(g.depths.runs[id].script==1)
				for idx in hall.scale_order(1):
					await travel(hall.points[idx])
					await nearby()
				await travel(hall.points[0])
				await nearby()
				assert(g.depths.runs[id].script==5)
				await collect()
				await travel(Vector2(-8,-3))
			elif action is String:
				await nearby()
				await collect()
			else:await travel(Vector2(action[0],action[1]))
		assert(g.depths.report(id).clear and g.inventory.get("seal_"+id)==1 and g.depths.runs[id].get("machine",false))
		await nearby()
		assert(not g.depths.active and app.slot.read_game().depths.report(id).clear)
		await tick(8)
		print("Vault23 complete ",id," frames ",frame," hp ",g.vitals.health)
	app.free()
	quit()

func skirmish(index:int)->void:
	if g.encounter.mode==1 or (id in ["mine","crypt"] and index==3):
		await super.skirmish(index)
		return
	var a:=g.ecology.animals[index]
	var c:=g.encounter
	for i in 550:
		if a.absent:break
		if g.vitals.health<71 and not g.vitals.treatment and g.inventory.wrap:
			app.command("break/open")
			app.command("break/wrap")
		var delta:=a.pos-g.position
		var dir:=delta.normalized()
		var zone:Dictionary=c.pending.get(a.id,{})
		if i%45==0:print("duel ",a.kind," ",a.health," at ",a.pos-base," here ",g.position-base," st ",g.vitals.stamina," ",app.screen," axis ",g.direction," hand ",g.hand)
		# A non-stop block loop bleeds out under the new pressure.
		# Back away from announced close swings when too tired to counter.
		if a.boss=="roost" and c.target<0 and g.vitals.stamina<41:
			# Chasing each dive at a sprint leaves no energy to answer.
			# Walk across the dive, stand outside the feathers and let
			# the guardian come back along the length of the room.
			if zone and c.contacts(zone,g.position) and zone.time<.92:
				await tick(1,(zone.axis.orthogonal() if zone.shape=="line" else -dir)*.5)
			else:await tick(1)
			continue
		if a.kind=="crab" and c.target<0 and g.vitals.stamina<35:
			if zone and c.contacts(zone,g.position) and zone.time<.95:
				await tick(1,-dir)
			else:await tick(1)
			continue
		if zone and c.target<0:
			if id in ["mine","crypt"]:
				if zone.shape=="line" and zone.time<.58 and g.vitals.stamina<35.:
					if c.contacts(zone,g.position):await tick(1,zone.axis.orthogonal()*.73)
					else:await tick(1)
					continue
				if zone.shape=="arc" and zone.time<.69 and g.vitals.stamina<35.:
					if c.contacts(zone,g.position):await tick(1,-dir*.73)
					else:await tick(1)
					continue
				if zone.shape=="disk" and zone.origin!=a.pos and zone.time<.83 and c.contacts(zone,g.position):
					await tick(1,dir.orthogonal())
					continue
				if zone.time<.22 and c.contacts(zone,g.position) and not c.guard and c.can_cancel():
					app.command("block")
				if zone.time<=.37:
					await tick(1)
					continue
			else:
				if not c.contacts(zone,g.position) and zone.time<.65:
					await tick(1)
					continue
				if zone.inside and delta.length()>1.1:
					await tick(1,dir)
					continue
				if zone.origin!=a.pos and zone.time<.87:
					var flee:Vector2=(g.position-zone.origin).normalized()
					await tick(1,flee if flee else dir.orthogonal())
					continue
				if zone.shape=="line" and zone.time<.62:
					await tick(1,zone.axis.orthogonal())
					continue
				if not c.guard and c.can_cancel() and zone.time<.29 and g.vitals.stamina>=9:
					app.command("block")
		if delta.length()>minf(1.7,c.Arsenal.WEAPONS[g.hand].reach-.16) or dir.dot(g.direction)<.7:
			if not c.clear_path(g.ecology,g.site,g.position,a.pos) and g.position.distance_to(a.home)>1.:
				dir=g.position.direction_to(a.home)
			await tick(1,dir*(.48 if delta.length()<2.4 else 1.))
		else:
			if not c.recovery and not c.guard and g.vitals.stamina>=((20 if c.opening else 31) if id=="tide" else 15):
				app.command("strike")
			await tick(1)
	print("Defeat ",a.kind," ",frame," HP ",g.vitals.health," attack count ",a.sequence)
	assert(a.absent and a.retired)
	await travel(a.pos-base,.95)
	await collect()
