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
## Worn bags and armour (VDGear item ids, one per slot); merged into one skinned mesh per LOD.
var gear: Array = []
## Carried weapons (VDGear.WEAPONS ids) and whether they are in the hands.
var weapons: Array = []
var weapons_drawn := false
var gear_meshes: Array[MeshInstance3D] = []
var _weapon_nodes := {}
var bounds := AABB()


func rebuild() -> void:
	if look.is_empty():
		look = VDRaces.default_appearance(&"lepus")
		return
	var race := StringName(look.get("race", "lepus"))
	var meshes := []
	for lod in 3:
		meshes.append(VDHeroBuilder.build(look, lod))
	var top := VDRaces.top_height(race)
	bounds = AABB(Vector3(-0.6, 0, -0.6 - (1.0 if race == &"draconid" else 0.0)), Vector3(1.2, top + 0.2, 1.2 + (1.0 if race == &"draconid" else 0.0)))
	setup_actor(VDRaces.rig(race), meshes, VDHeroAnims.library(race), HERO_LOD_RANGES, 2, bounds)
	# One AABB for every LOD (and the gear): visibility ranges measure the distance to the AABB
	# centre, so LODs with different mesh bounds could both be hidden right at a range boundary.
	for mi in lod_meshes:
		mi.custom_aabb = bounds
	scale = Vector3.ONE * float(look.get("height", 1.0))
	_sockets.clear()
	_tool_node = null
	if tool != &"":
		var t := tool
		tool = &""
		equip(t, tool_tier)
	gear_meshes.clear()
	_weapon_nodes.clear()
	_apply_gear()
	_apply_weapons()
	play(&"idle", 0.0)


## Puts on bags and armour (replaces the current set). Unknown ids are ignored, one per slot.
func wear(ids: Array) -> void:
	gear = VDGear.normalize(ids)
	if skeleton:
		_apply_gear()
		_apply_weapons()   # back items move out over a backpack


func _apply_gear() -> void:
	for mi in gear_meshes:
		if is_instance_valid(mi):
			mi.queue_free()
	gear_meshes.clear()
	if gear.is_empty() or skeleton == null:
		return
	var meshes := VDGear.build_set(look, gear)
	var big := false
	for g in gear:
		big = big or g in VDGear.BIG
	for i in meshes.size():
		if meshes[i] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Gear%d" % i
		mi.mesh = meshes[i]
		mi.skin = rig.skin()
		mi.custom_aabb = bounds
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_begin = 0.0 if i == 0 else float(VDGear.LOD_RANGES[0]) + lod_camera_offset
		mi.visibility_range_end = float(VDGear.LOD_RANGES[0]) + lod_camera_offset if i == 0 else (0.0 if big else float(VDGear.LOD_RANGES[1]) + lod_camera_offset)
		skeleton.add_child(mi)
		mi.skeleton = NodePath("..")
		gear_meshes.append(mi)


## Carried weapons: stowed on belt / back, or drawn (main hand, shield / bow in the left hand).
## Drawing puts the current tool away.
func set_weapons(ids: Array, drawn := false) -> void:
	weapons = []
	for id in ids:
		if VDGear.WEAPONS.has(StringName(id)):
			weapons.append(StringName(id))
	weapons_drawn = drawn
	if skeleton:
		_apply_weapons()


func draw_weapons(on: bool) -> void:
	set_weapons(weapons, on)


func _apply_weapons() -> void:
	for n in _weapon_nodes.values():
		if is_instance_valid(n):
			n.queue_free()
	_weapon_nodes.clear()
	if skeleton == null:
		return
	if weapons_drawn and not weapons.is_empty():
		unequip()
	var pack := VDGear.pack_depth(gear)
	var hands_used := {}
	for id in weapons:
		var wd: Array = VDGear.WEAPONS[id]
		var node := WeaponLibrary.create(wd[0], wd[1], wd[2])
		var place := VDGear.hold(id) if weapons_drawn else VDGear.stow(id, pack)
		if weapons_drawn and hands_used.has(place[0]):
			place = VDGear.stow(id, pack)   # one weapon per hand; the rest stays stowed
		hands_used[place[0]] = true
		node.transform = place[1]
		attach(place[0], node)
		_weapon_nodes[id] = node


func weapon_node(id: StringName) -> Node3D:
	return _weapon_nodes.get(id)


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
