class_name CLCharacter
extends CLActor
## Animated lepus traveller with appearance, tools and actions.
##
##   var hero := CharacterLibrary.create_character(CLAppearance.from_seed(7))
##   add_child(hero)
##   hero.set_locomotion(velocity.length())   # idle / walk / run, speed-matched
##   hero.do_action(&"chop")                  # equips the axe automatically
##   hero.anim_event.connect(func(e): if e == &"hit": tree.damage())
##
## Or let it animate itself from its own movement: hero.auto_locomotion = true.

const WALK_MIN := 0.12   ## m/s below which the character idles
const RUN_MIN := 2.4     ## m/s from which it runs
const LOD_RANGES := [14.0, 32.0, 0.0]

@export var appearance: CLAppearance:
	set(v):
		appearance = v
		if is_inside_tree() or skeleton:
			rebuild()
## Derive idle / walk / run from the node's horizontal movement every frame.
@export var auto_locomotion := false
## Equip the matching tool when an action starts (chop -> axe ...).
@export var auto_tools := true
@export_range(0, 4) var tool_tier := 1
## Draw the line + bobber during fish_wait / fish_reel (off when the game draws its own line).
@export var draw_fishing_line := true

var tool: StringName = &""
var action: StringName = &""   ## current non-locomotion action, empty while moving / idle
var _tool_node: BoneAttachment3D
var _tool_mesh: MeshInstance3D
var _line: MeshInstance3D
var _last_pos := Vector3.INF
var _speed := 0.0
## World point the fishing line hangs to while fishing (default: 3 m in front, at y = 0).
var line_target := Vector3.INF


func _ready() -> void:
	if skeleton == null:
		rebuild()


func rebuild() -> void:
	if appearance == null:
		appearance = CLAppearance.preset(&"traveler")
		return
	var meshes := []
	for lod in 3:
		meshes.append(CharacterLibrary.humanoid_mesh(appearance, lod))
	setup_actor(CLHumanoid.rig(), meshes, CLHumanoidAnims.library(), LOD_RANGES, 2, AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.8, 1)))
	scale = Vector3.ONE * appearance.height_scale
	_tool_node = null
	if tool != &"":
		var t := tool
		tool = &""
		equip(t, tool_tier)
	play(&"idle", 0.0)


## Height of the model at its current scale (top of the ears / hat, from the LOD0 mesh).
func get_height() -> float:
	if lod_meshes.is_empty() or lod_meshes[0].mesh == null:
		return CLHumanoid.HEIGHT * scale.y
	return lod_meshes[0].mesh.get_aabb().end.y * scale.y


# ---------------------------------------------------------------- tools

func equip(tool_id: StringName, tier := -1) -> void:
	if tier >= 0:
		tool_tier = tier
	if tool_id == tool and _tool_mesh and _tool_mesh.mesh == CLTools.get_mesh(tool_id, tool_tier, 0):
		return
	unequip()
	if tool_id == &"" or not CLTools.TOOLS.has(tool_id):
		return
	tool = tool_id
	_tool_node = BoneAttachment3D.new()
	_tool_node.name = "Tool"
	_tool_node.bone_name = "hand_r"
	skeleton.add_child(_tool_node)
	var holder := Node3D.new()
	holder.transform = CLTools.hold(tool_id)
	_tool_node.add_child(holder)
	_tool_mesh = MeshInstance3D.new()
	_tool_mesh.mesh = CLTools.get_mesh(tool_id, tool_tier, 0)
	_tool_mesh.visibility_range_end = LOD_RANGES[1] + lod_camera_offset
	holder.add_child(_tool_mesh)


func unequip() -> void:
	if _tool_node:
		_tool_node.queue_free()
	_tool_node = null
	_tool_mesh = null
	tool = &""
	_set_line(false)


# ---------------------------------------------------------------- actions

## Starts an action clip (see CLHumanoidAnims.CLIPS): chop, mine, dig, hoe, build, plant, water,
## fish_cast, fish_wait, fish_reel, sit, rest, sleep, interact, wave.
func do_action(clip: StringName, blend := 0.25) -> bool:
	if not CLHumanoidAnims.CLIPS.has(clip):
		push_warning("CLCharacter: unknown action %s" % clip)
		return false
	var info: Dictionary = CLHumanoidAnims.CLIPS[clip]
	if auto_tools:
		var t: StringName = info.get("tool", &"")
		if t != &"":
			equip(t)
		elif clip in [&"sit", &"rest", &"sleep", &"wave"]:
			unequip()
	action = clip if clip not in [&"idle", &"walk", &"run"] else &""
	_set_line(clip in [&"fish_wait", &"fish_reel"])
	return play(clip, blend)


func stop_action(blend := 0.25) -> void:
	action = &""
	_set_line(false)
	play(&"idle", blend)


## Chooses idle / walk / run for a ground speed in m/s and matches the cadence to it.
## Ignored while an action is playing (call stop_action() first, or move to cancel it).
func set_locomotion(speed: float) -> void:
	if action != &"":
		if speed < WALK_MIN:
			return
		stop_action()
	if speed < WALK_MIN:
		play(&"idle", 0.25)
	elif speed < RUN_MIN:
		play(&"walk", 0.2, clampf(speed / float(CLHumanoidAnims.CLIPS[&"walk"].speed), 0.6, 1.5))
	else:
		play(&"run", 0.2, clampf(speed / float(CLHumanoidAnims.CLIPS[&"run"].speed), 0.7, 1.5))


func _on_finished(clip: StringName) -> void:
	super._on_finished(clip)
	var info: Dictionary = CLHumanoidAnims.CLIPS.get(clip, {})
	if info.has("next"):
		do_action(info.next)


func _process(delta: float) -> void:
	if auto_locomotion and delta > 0.0:
		var p := global_position
		if _last_pos != Vector3.INF:
			var v := Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length() / delta
			_speed = lerpf(_speed, v, clampf(delta * 10.0, 0.0, 1.0))
			set_locomotion(_speed)
		_last_pos = p
	super._process(delta)
	if _line and _line.visible:
		_update_line()


# ---------------------------------------------------------------- fishing line

func _set_line(on: bool) -> void:
	if on and draw_fishing_line and tool == &"fishing_rod":
		if _line == null:
			_line = MeshInstance3D.new()
			_line.name = "FishingLine"
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.004
			cyl.bottom_radius = 0.004
			cyl.height = 1.0
			cyl.radial_segments = 4
			cyl.rings = 1
			cyl.material = CLMaterials.tinted(Color(0.95, 0.95, 0.95))
			_line.mesh = cyl
			_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_line)
			var bob := MeshInstance3D.new()
			bob.name = "Bobber"
			var sph := SphereMesh.new()
			sph.radius = 0.05
			sph.height = 0.1
			sph.radial_segments = 8
			sph.rings = 4
			sph.material = CLMaterials.tinted(Color(1.0, 0.35, 0.3))
			bob.mesh = sph
			_line.add_child(bob)
		_line.visible = true
		_update_line()
	elif _line:
		_line.visible = false


func _update_line() -> void:
	if _tool_mesh == null or not _tool_mesh.is_inside_tree():
		return
	var tip := _tool_mesh.global_transform * CLTools.ROD_TIP
	var target := line_target
	if target == Vector3.INF:
		target = global_position + global_basis.z.normalized() * 3.0 * scale.x
	var d := target - tip
	var len := maxf(d.length(), 0.01)
	var up := -d / len
	var side := up.cross(Vector3.FORWARD)
	if side.length_squared() < 1e-4:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	var fwd := side.cross(up).normalized()
	_line.global_transform = Transform3D(Basis(side, up * len, fwd), (tip + target) * 0.5)
	var bob := _line.get_node("Bobber") as Node3D
	bob.global_transform = Transform3D(Basis.IDENTITY, target + Vector3(0, 0.03 + 0.015 * sin(Time.get_ticks_msec() * 0.004), 0))
