class_name VDHero
extends CLCharacter
## A playable hero of one of the three races (TASK-ART-010) with the character library's
## actor behaviour: LODs, animation events ("hit", "step", "cast" ...), tools in the right hand,
## auto locomotion. Appearance is a TASK-013 appearance draft dictionary (VDRaces).
##
##   var h := VDHero.new()
##   h.look = VDRaces.default_appearance(&"draconid")
##   add_child(h)
##   h.do_action(&"chop")
##   h.attach(&"back", backpack_node)   # sockets: VDRaces.SOCKETS
##
## Racial bonuses are not part of this (not approved).

const HERO_LOD_RANGES := [9.0, 24.0, 0.0]

var look: Dictionary = {}:
	set(v):
		look = v
		if is_inside_tree() or skeleton:
			rebuild()
var _sockets := {}


func rebuild() -> void:
	if look.is_empty():
		look = VDRaces.default_appearance(&"lepus")
		return
	var race := StringName(look.get("race", "lepus"))
	var meshes := []
	for lod in 3:
		meshes.append(VDHeroBuilder.build(look, lod))
	var top := VDRaces.top_height(race)
	setup_actor(VDRaces.rig(race), meshes, VDHeroAnims.library(race), HERO_LOD_RANGES, 2,
		AABB(Vector3(-0.6, 0, -0.6 - (1.0 if race == &"draconid" else 0.0)), Vector3(1.2, top + 0.2, 1.2 + (1.0 if race == &"draconid" else 0.0))))
	scale = Vector3.ONE * float(look.get("height", 1.0))
	_sockets.clear()
	_tool_node = null
	if tool != &"":
		var t := tool
		tool = &""
		equip(t, tool_tier)
	play(&"idle", 0.0)


func race() -> StringName:
	return StringName(look.get("race", "lepus"))


func get_height() -> float:
	return VDRaces.top_height(race()) * scale.y


## Node under a socket bone with the socket offset; created on first use.
func socket(id: StringName) -> Node3D:
	if _sockets.has(id) and is_instance_valid(_sockets[id]):
		return _sockets[id]
	var s: Array = VDRaces.SOCKETS.get(id, [&"chest", Vector3.ZERO])
	var ba := BoneAttachment3D.new()
	ba.name = "Socket_%s" % id
	ba.bone_name = String(s[0])
	skeleton.add_child(ba)
	var holder := Node3D.new()
	holder.position = s[1]
	ba.add_child(holder)
	_sockets[id] = holder
	return holder


func attach(id: StringName, node: Node3D) -> void:
	socket(id).add_child(node)


func set_locomotion(speed: float) -> void:
	if action != &"":
		if speed < WALK_MIN:
			return
		stop_action()
	var r := race()
	if speed < WALK_MIN:
		play(&"idle", 0.25)
	elif speed < RUN_MIN * VDRaces.hips_height(r) / VDHeroAnims.SOURCE_HIPS * 0.6:
		play(&"walk", 0.2, clampf(speed / VDHeroAnims.speed(r, &"walk"), 0.6, 1.5))
	else:
		play(&"run", 0.2, clampf(speed / VDHeroAnims.speed(r, &"run"), 0.7, 1.5))
