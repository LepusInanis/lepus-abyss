extends BoneAttachment3D
## One live attachment per item. Follow phase changes without instantiating another mesh.
var sk: Skeleton3D
var item: Node3D
var player: AnimationPlayer
var held: int
var other: int
var shaft:=false
var pack:=false
var bow:=false
var held_basis: Basis
var cord: ImmediateMesh
var cord_material: StandardMaterial3D

func bind(skeleton: Skeleton3D,prop: Node3D,mixer: AnimationPlayer,two: bool,packed: bool,is_bow: bool) -> void:
	sk=skeleton
	item=prop
	player=mixer
	held=bone_idx
	other=sk.find_bone("grip_l")
	shaft=two
	pack=packed
	bow=is_bow
	held_basis=prop.basis
	if bow:
		var line:=MeshInstance3D.new()
		line.name="String"
		cord=ImmediateMesh.new()
		cord_material=StandardMaterial3D.new()
		cord_material.albedo_color=Color("f6d496")
		cord_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		line.mesh=cord
		item.add_child(line)
	sk.skeleton_updated.connect(align_grip)
	player.mixer_applied.connect(align_grip)
	align_grip()

func align_grip() -> void:
	var name_now:=str(player.current_animation)
	var phase:=player.current_animation_position/player.current_animation_length if name_now!="" and player.current_animation_length>0 else 0.0
	var parked:=(phase<.5 and name_now.begins_with("draw_")) or (phase>=.5 and name_now.begins_with("sheathe_"))
	var target:=held
	var basis_now:=held_basis
	var origin:=Vector3.ZERO
	if parked:
		var back:=name_now.ends_with("back")
		target=sk.find_bone("back" if back else "sheath")
		var axis:=Vector3(.46,.89,0) if back else Vector3(.29,-.87,-.41)
		basis_now=Basis(Quaternion(Vector3.UP,axis.normalized()))
		if back:origin.z=-.31 if pack else -.092
	elif shaft:
		var local:=sk.get_bone_global_pose(held).affine_inverse()*sk.get_bone_global_pose(other).origin
		if local.length_squared()>.0001:
			basis_now=Basis(Quaternion(held_basis.y,local.normalized()))*held_basis
	if bone_idx!=target:bone_idx=target
	item.transform=Transform3D(basis_now,origin)
	if bow:
		var center:=Vector3(-.047,0,0)
		if name_now in ["bow_draw","bow_hold","bow_release"]:
			var pull:=(sk.get_bone_global_pose(held)*item.transform).affine_inverse()*sk.get_bone_global_pose(sk.find_bone("grip_r")).origin
			var weight:=smoothstep(0,.2,phase) if name_now=="bow_draw" else 1.0-smoothstep(.04,.29,phase) if name_now=="bow_release" else 1.0
			center=center.lerp(pull,weight)
		cord.clear_surfaces()
		cord.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,cord_material)
		cord.surface_add_vertex(Vector3(-.046,-.679,0))
		cord.surface_add_vertex(center)
		cord.surface_add_vertex(Vector3(-.046,.679,0))
		cord.surface_end()
