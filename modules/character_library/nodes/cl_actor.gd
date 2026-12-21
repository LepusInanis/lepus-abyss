class_name CLActor
extends Node3D
## Base node of every animated character / animal:
##   CLActor (this node, owned by the game: position / rotation / scale)
##     Skeleton3D
##       LOD0 / LOD1 / LOD2  (MeshInstance3D, shared skinned meshes, visibility ranges)
##     AnimationPlayer      (shared AnimationLibrary, manual update = animation LOD)
##
## Animation LOD: within anim_full_distance the skeleton updates every frame, farther every
## 2nd / 4th frame, off screen not at all. All of it is engine work; GDScript only counts frames.

signal anim_event(name: StringName)        ## "hit", "step", "plant", "cast", "use"... from clips
signal action_finished(action: StringName) ## one-shot clip ended

## Added to LOD / animation distances (set it to the camera-to-focus distance of an orthographic
## or isometric camera, as the game does with its camera rig).
static var lod_camera_offset := 0.0

@export var anim_full_distance := 25.0
@export var anim_half_distance := 60.0
@export var pause_offscreen := true

var rig: CLRig
var skeleton: Skeleton3D
var player: AnimationPlayer
var lod_meshes: Array[MeshInstance3D] = []
var current: StringName = &""
var _acc := 0.0
var _frame := 0
var _on_screen := true
var _notifier: VisibleOnScreenNotifier3D
var _lod_ranges: Array = []


## Builds the node tree. meshes = one ArrayMesh per LOD, lod_ranges = end distance per LOD.
func setup_actor(p_rig: CLRig, meshes: Array, library: AnimationLibrary, lod_ranges: Array, shadow_lods := 2, bounds := AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.8, 1))) -> void:
	rig = p_rig
	_lod_ranges = lod_ranges
	if skeleton:
		skeleton.queue_free()
	if player:
		player.queue_free()
	skeleton = rig.create_skeleton()
	add_child(skeleton)
	lod_meshes.clear()
	for i in meshes.size():
		var mi := MeshInstance3D.new()
		mi.name = "LOD%d" % i
		mi.mesh = meshes[i]
		mi.skin = rig.skin()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i < shadow_lods else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skeleton.add_child(mi)
		mi.skeleton = NodePath("..")
		lod_meshes.append(mi)
	_apply_lod_ranges()
	player = AnimationPlayer.new()
	player.name = "AnimationPlayer"
	add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library(&"", library)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# events ("hit", "step" ...) reach the game in the same frame as the pose
	player.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	player.animation_finished.connect(_on_finished)
	if _notifier == null:
		_notifier = VisibleOnScreenNotifier3D.new()
		_notifier.name = "OnScreen"
		add_child(_notifier)
		_notifier.screen_entered.connect(func() -> void: _on_screen = true)
		_notifier.screen_exited.connect(func() -> void: _on_screen = false)
	_notifier.aabb = bounds
	current = &""


func _apply_lod_ranges() -> void:
	var begin := 0.0
	for i in lod_meshes.size():
		var mi := lod_meshes[i]
		if i < _lod_ranges.size() and lod_meshes.size() > 1:
			mi.visibility_range_begin = begin
			mi.visibility_range_end = float(_lod_ranges[i]) + lod_camera_offset if i < lod_meshes.size() - 1 else 0.0
			# No margins: with fade disabled a margin is hysteresis, and an instance that spawns
			# inside [range - margin, range + margin] would show no LOD at all.
			mi.visibility_range_begin_margin = 0.0
			mi.visibility_range_end_margin = 0.0
			begin = float(_lod_ranges[i]) + lod_camera_offset
		else:
			mi.visibility_range_begin = begin
			mi.visibility_range_end = 0.0


## Plays a clip by name (cross-fade `blend` seconds). Returns false for unknown clips.
func play(clip: StringName, blend := 0.2, speed := 1.0) -> bool:
	if player == null or not player.has_animation(clip):
		push_warning("%s: no animation '%s'" % [name, clip])
		return false
	player.speed_scale = speed
	if current == clip and player.is_playing():
		return true
	current = clip
	player.play(clip, blend)
	player.advance(0.0)
	return true


func animation_names() -> PackedStringArray:
	return player.get_animation_list() if player else PackedStringArray()


func _anim_event(event_name: StringName) -> void:
	anim_event.emit(event_name)


func _on_finished(clip: StringName) -> void:
	action_finished.emit(clip)


func _process(delta: float) -> void:
	if player == null:
		return
	_acc += delta
	_frame += 1
	if pause_offscreen and not _on_screen:
		_acc = minf(_acc, 0.5)
		return
	var step := 1
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		var d := cam.global_position.distance_to(global_position) - lod_camera_offset
		if d > anim_half_distance:
			step = 4
		elif d > anim_full_distance:
			step = 2
	if _frame % step == 0:
		player.advance(_acc)
		_acc = 0.0
