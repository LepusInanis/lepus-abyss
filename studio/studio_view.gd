extends RefCounted
## Visual adapter only. Caller owns equipment state, movement, damage and timing.
const IDS := ["human", "lepus", "draconid", "deer", "sentinel"]
const LOOP := [&"idle", &"stance_spear", &"walk", &"run", &"eat"]

static func instance(id: String, lod: int, height_scale := 1.0) -> Node3D:
	if not id in IDS or lod < 0 or lod > 2:
		return null
	var path := "res://studio/glb/%s_%d.glb" % [id, lod]
	var packed := load(path) as PackedScene
	if not packed:
		return null
	var model := packed.instantiate() as Node3D
	model.scale = Vector3.ONE * clampf(height_scale, 0.94, 1.06)
	var player := model.find_child("*AnimationPlayer*", true, false) as AnimationPlayer
	for clip in LOOP:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.play(&"idle")
	return model

static func mount_spear(model: Node3D, weapon: Node3D) -> BoneAttachment3D:
	# WeaponLibrary.create returns a weapon pointing along local +Y.
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var right := skeleton.find_bone("grip_r")
	var left := skeleton.find_bone("grip_l")
	if right < 0 or left < 0 or weapon.get_parent() != null:
		return null
	var attachment := BoneAttachment3D.new()
	skeleton.add_child(attachment)
	attachment.bone_idx = right
	var offset := skeleton.get_bone_global_rest(right).affine_inverse() * skeleton.get_bone_global_rest(left).origin
	attachment.add_child(weapon)
	weapon.transform = Transform3D(Basis(Quaternion(Vector3.UP, offset.normalized())), Vector3.ZERO)
	model.find_child("Spear", true, false).hide()
	return attachment
