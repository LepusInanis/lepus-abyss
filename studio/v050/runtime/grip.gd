extends BoneAttachment3D
## Correct resampling and clip blending after the skeleton evaluates.
var sk: Skeleton3D
var other: int
var item: Node3D
var rest_axis: Vector3
var rest_basis: Basis

func bind(skeleton: Skeleton3D,prop: Node3D,player: AnimationPlayer) -> void:
	sk=skeleton
	item=prop
	other=sk.find_bone("grip_l")
	rest_basis=prop.basis
	rest_axis=rest_basis.y
	sk.skeleton_updated.connect(align_grip)
	if player:player.mixer_applied.connect(align_grip)
	align_grip()

func align_grip() -> void:
	var local:=sk.get_bone_global_pose(bone_idx).affine_inverse()*sk.get_bone_global_pose(other).origin
	if local.length_squared()>.0001:
		item.basis=Basis(Quaternion(rest_axis,local.normalized()))*rest_basis
