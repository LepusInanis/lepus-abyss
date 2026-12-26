extends Node3D

const Ecology := preload("res://modules/game/ecology.gd")
const PERIOD := [0.0,0.05,0.125]
const CAPS := [9,14,20,26]
const Tidelings:=preload("res://modules/art/tidelings.gd")
const Fauna := preload("res://modules/art/studio_fauna.gd")
var fauna := Fauna.new()
var log_event := Callable()
var actors: Dictionary[int,Node3D] = {}
var players: Dictionary[int,AnimationPlayer] = {}
var intervals := {}
var levels := {}
var last_tick := -1
var last_focus := Vector2.INF
var level := 1
var detail := -1
var surface := false
var pin_lod := false

func sync(e: Ecology, focus: Vector2, delta: float) -> void:
	if last_tick != e.ticks or last_focus.distance_squared_to(focus)>1.0:
		last_tick = e.ticks
		last_focus = focus
		refresh(e,focus)
	for id in actors:
		var actor := actors[id]
		var a := e.animals[id]
		if actor is Tidelings:
			actor.advance(delta,a)
		elif players.has(id):
			intervals[id] += delta
			var period: float = PERIOD[levels[id]]
			if intervals[id]>=period:
				players[id].advance(intervals[id])
				intervals[id] = 0.0
		var target := e.world.point(a.pos)
		target.y = target.y+a.flight if not a.fish else (-0.012 if surface else -0.07)
		if delta==0 or actor.position.distance_squared_to(target)>4:
			actor.position = target
		else:
			actor.position = actor.position.lerp(target,1.0-exp(-delta*13))
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(a.dir.x,a.dir.y),1.0 if delta==0 else minf(1,delta*10))

func refresh(e: Ecology, focus: Vector2) -> void:
	# Hysteresis avoids rebuilding rigs when two animals swap distance rank.
	var distance := {}
	var visible_ids: Array[int] = []
	var quality:=level if detail<0 else detail
	var range_m:float=[15.,16.,18.,19.][quality]
	for a in e.animals:
		var d := a.pos.distance_to(focus)
		if not a.retired and a.absent<=0 and d < range_m+(2. if actors.has(a.id) else 0.):
			distance[a.id] = d - (1.0 if actors.has(a.id) else 0.0)
			visible_ids.append(a.id)
	visible_ids.sort_custom(func(a: int,b: int) -> bool: return distance[a]<distance[b])
	if visible_ids.size()>CAPS[level]:
		visible_ids.resize(CAPS[level])
	for id in actors.keys():
		if not id in visible_ids or actors[id].get_meta("den",Vector2.INF)!=e.animals[id].home:
			actors[id].hide()
			actors[id].queue_free()
			actors.erase(id)
			players.erase(id)
			intervals.erase(id)
			levels.erase(id)
	var replacements := 0 if pin_lod else 1
	for id in visible_ids:
		var a := e.animals[id]
		var lod := Fauna.level(a.pos.distance_to(focus),levels.get(id,-1),quality)
		if (a.kind in Fauna.Studio.ANIMALS or a.kind in Ecology.Frontier.ROLES) and (not actors.has(id) or
				((players.has(id) or a.kind in Tidelings.LOOK) and replacements>0 and levels[id]!=lod)):
			var replacing := actors.has(id)
			if install(e,a,lod) and replacing:
				replacements -= 1
		if not actors.has(id):
			if a.kind in Ecology.Frontier.ROLES:
				continue
			var variant := int(e.world.sample(id,123,991)*3)
			var animal := CharacterLibrary.create_animal(StringName(a.kind),variant)
			actors[id] = animal
			animal.anim_full_distance = 4+level*3
			animal.anim_half_distance = 10+level*3
			animal.position = e.world.point(a.pos)
			animal.rotation.y = atan2(a.dir.x,a.dir.y)
			add_child(animal)
			if level == 0:
				for mesh in animal.lod_meshes:
					mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not actors[id].has_meta("den"):actors[id].set_meta("den",a.home)
		if players.has(id):
			var clip := motion(a)
			if players[id].current_animation!=clip:
				Fauna.Studio.play(actors[id],clip,0,.09)
			if a.kind in Ecology.Frontier.ROLES:
				players[id].speed_scale = players[id].current_animation_length/a.windup() if a.winding else 1.0
		elif not actors[id] is Tidelings:
			animate(actors[id] as CLAnimal,a)

func motion(a: Ecology.Creature) -> String:
	if a.kind=="bandit":
		return "stab" if a.winding else ("run" if a.speed>1.7 else ("walk" if a.speed>0 else "stance_1h"))
	if a.kind in Fauna.Studio.MONSTERS:
		return "attack" if a.winding else ("walk" if a.speed>0 else "idle")
	if a.winding:
		return "alert"
	if a.state in ["eat","drink"]:
		return "eat"
	if a.state in ["alert","sleep"]:
		return a.state
	if a.speed>0:
		return "run" if a.speed>1.7 else "walk"
	return "idle"

func install(e: Ecology, a: Ecology.Creature, lod: int) -> bool:
	if log_event.is_valid():
		log_event.call("fauna",a.kind+"/"+str(lod))
	var id := a.id
	var clip := motion(a)
	var phase := 0.0
	if players.has(id) and players[id].current_animation==clip:
		phase = players[id].current_animation_position/maxf(0.001,players[id].current_animation_length)
	var model: Node3D
	if a.kind in Tidelings.LOOK:
		model=Tidelings.new()
		model.build(a.kind,lod)
		if a.elite:model.scale*=1.13
	elif a.kind=="bandit":
		# Reuse playable rig, sockets, skin and animation adapter. No duplicate
		# inventory or character controller on NPCs.
		var outfit := {"head":"armor.hood","chest":"armor.cuirass_leather","cloak":"armor.cloak"}
		var look := VDRaces.default_appearance(&"human")
		look.outfit = 3
		var data := {"race":"human","rig_id":"CLHumanoid","active":"dagger","offhand":"","worn":outfit,"clip":clip,"phase":phase}
		var view := {"type":"gear.view","schema":1,"context_id":"road","state_rev":e.ticks,"data":data}
		model = Fauna.Studio.from_view(view,lod+1,{"sex":"m","look":look,"mood":"grim"})
	else:
		var data := {"species":a.kind,"variant":a.variant,"combat_rank":"elite" if a.elite else "normal","clip":clip,"phase":phase}
		model = fauna.create(data,lod,"island/"+str(id),e.ticks)
		if model and a.elite and a.kind!="deer":
			model.scale *= 1.12
	if not model:
		return false
	if actors.has(id):
		model.position = actors[id].position
		model.rotation = actors[id].rotation
		actors[id].hide()
		actors[id].queue_free()
	else:
		model.position = e.world.point(a.pos)
		model.rotation.y = atan2(a.dir.x,a.dir.y)
	actors[id] = model
	levels[id] = lod
	intervals[id] = 0.0
	var player := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if player:
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		players[id] = player
	if level==0 or (level==1 and lod==2):
		for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	if player:player.advance(0.)
	return true

func animate(actor: CLAnimal, a: Ecology.Creature) -> void:
	var clip := &"idle"
	if a.flight>0:
		clip = &"fly" if a.state=="flee" else &"glide"
	elif a.state in ["eat","drink"]:
		clip = &"eat"
	elif a.state=="alert":
		clip = &"alert"
	elif a.state=="sleep":
		clip = &"sleep"
	elif a.speed>0.0:
		actor.set_locomotion(a.speed)
		return
	if actor.state != clip:
		actor.play_state(clip)
