class_name CLAnimal
extends CLActor
## An animated animal (quadruped, bird or fish). Visual only: no AI, no collision, no physics.
## The game moves the node and tells it what to look like:
##
##   var fox := CharacterLibrary.create_animal(&"fox", 3)
##   add_child(fox)
##   fox.set_locomotion(speed_mps)   # idle / walk / run, playback rate matched to the speed
##   fox.play_state(&"eat")          # idle, walk, run, eat, sleep + species extras
##
## Or fox.auto_locomotion = true to derive the gait from the node's own horizontal movement.
## Every family uses the same state names, so one AI script can drive any species.

const STATES := [&"idle", &"walk", &"run", &"eat", &"sleep"]

@export var species: StringName = &"rabbit"
@export var variant := 0
@export var auto_locomotion := false

var family: StringName = &""
var info: Dictionary = {}
var locomotion_speed := 0.0
var state: StringName = &""
var _last_pos := Vector3.INF
var _built_key := ""


func _ready() -> void:
	if rig == null:
		rebuild()


## (Re)builds the meshes / skeleton for species + variant. Cheap after the first instance.
func rebuild() -> void:
	var key := "%s|%d" % [species, variant]
	if key == _built_key:
		return
	_built_key = key
	info = CharacterLibrary.species_info(species)
	family = info.family
	var meshes := []
	for lod in 3:
		meshes.append(CharacterLibrary.animal_mesh(species, variant, lod))
	var size: float = info.size
	var bounds := AABB(Vector3(-size * 0.6, -0.1, -size * 0.8), Vector3(size * 1.2, size * 1.2 + 0.2, size * 1.6))
	if family == &"fish":
		bounds = AABB(Vector3(-size * 0.4, -size * 0.4, -size * 0.7), Vector3(size * 0.8, size * 0.8, size * 1.4))
	var ranges: Array = info.lod_ranges
	setup_actor(CharacterLibrary.animal_rig(species), meshes, CharacterLibrary.animal_library(species), ranges, 1, bounds)
	scale = Vector3.ONE * CharacterLibrary.animal_scale(species, variant)
	state = &""
	play_state(&"idle", 0.0)


## Plays a named state (see animation_names()). Locomotion states are matched to locomotion_speed.
func play_state(s: StringName, blend := 0.25) -> bool:
	var speed := 1.0
	if s == &"walk" or s == &"run":
		speed = _rate_for(s, locomotion_speed)
	state = s
	return play(s, blend, speed)


## Chooses idle / walk / run from a ground speed in m/s (world units, node scale included).
## Does nothing while a non-locomotion state (eat, sleep, ...) is playing and speed is ~0.
func set_locomotion(speed: float) -> void:
	locomotion_speed = speed
	var walk: float = info.get("walk", 1.0) * scale.x
	var run: float = info.get("run", 4.0) * scale.x
	var target := &"idle"
	if speed > walk * 0.15:
		target = &"walk" if speed < (walk + run) * 0.45 else &"run"
	if target == &"idle" and not (state in [&"walk", &"run", &""]):
		return
	if target != state:
		play_state(target)
	elif target != &"idle":
		player.speed_scale = _rate_for(target, speed)


func _rate_for(s: StringName, speed: float) -> float:
	var ref: float = info.get(String(s), 1.0) * scale.x
	if speed <= 0.0 or ref <= 0.0:
		return 1.0
	return clampf(speed / ref, 0.5, 1.8)


func _process(delta: float) -> void:
	if auto_locomotion and delta > 0.0 and is_inside_tree():
		var p := global_position
		if _last_pos != Vector3.INF:
			var v := Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length() / delta
			set_locomotion(lerpf(locomotion_speed, v, clampf(delta * 8.0, 0.0, 1.0)))
		_last_pos = p
	super._process(delta)
