extends Node3D

const Ecology := preload("res://modules/game/ecology.gd")
const CAPS := [9,14,20,26]
var actors: Dictionary[int,CLAnimal] = {}
var last_tick := -1
var last_focus := Vector2.INF
var level := 1
var surface := false

func sync(e: Ecology, focus: Vector2, delta: float) -> void:
	if last_tick != e.ticks or last_focus.distance_squared_to(focus)>1.0:
		last_tick = e.ticks
		last_focus = focus
		refresh(e,focus)
	for id in actors:
		var actor := actors[id]
		var a := e.animals[id]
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
	for a in e.animals:
		var d := a.pos.distance_to(focus)
		if a.absent<=0 and d < (17 if actors.has(a.id) else 15):
			distance[a.id] = d - (1.0 if actors.has(a.id) else 0.0)
			visible_ids.append(a.id)
	visible_ids.sort_custom(func(a: int,b: int) -> bool: return distance[a]<distance[b])
	if visible_ids.size()>CAPS[level]:
		visible_ids.resize(CAPS[level])
	for id in actors.keys():
		if not id in visible_ids:
			actors[id].hide()
			actors[id].queue_free()
			actors.erase(id)
	for id in visible_ids:
		var a := e.animals[id]
		if not actors.has(id):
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
		animate(actors[id],a)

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
