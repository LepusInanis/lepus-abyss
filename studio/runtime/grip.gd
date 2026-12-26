extends BoneAttachment3D
## One live attachment per item. Follow phase changes without instantiating another mesh.
const Work := preload("res://studio/runtime/work_motion.gd")
var sk: Skeleton3D
var item: Node3D
var player: AnimationPlayer
var held: int
var other: int
var shaft:=false
var pack:=false
var bow:=false
var tool: String
var palms: Array[Dictionary] = []
var held_basis: Basis
var cord: ImmediateMesh
var last_center:=Vector3.INF
var nock:=.679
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
	tool=String(name).trim_prefix("Mount_")
	if tool in ["axe","pick"]:
		# The rear hand holds the shaft closer to its butt, clear of belt pouches.
		for mesh: MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
			mesh.position.y+=Work.GRIP_OFFSET
	if shaft or tool=="hammer":
		for i in ([held,other] if shaft else [held]):
			var wrist := sk.get_bone_parent(i)
			var back := sk.get_bone_global_rest(wrist).origin-sk.get_bone_global_rest(i).origin
			var bridge:=sk.find_bone("palm"+String(sk.get_bone_name(i)).right(2))
			var bias:=1.15 if shaft and i==held else .67 if not shaft else 0.
			var fore:=(-back).normalized()
			var spoke:=held_basis.y.slide(fore).normalized().rotated(fore,bias)
			palms.append({"index":i,"wrist":wrist,"rest":palm(held_basis.y,back).transposed(),
				"bridge":bridge,"fore":fore,"spoke":spoke})
		player.mixer_applied.connect(fit_hands)
	if bow:
		nock=item.get_meta("nock",.679)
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
	if palms:
		fit_hands()
	align_grip()

# Rotate the digit skin about the actual grip sockets, without translating
# the wrist or changing either target. Never write bones from skeleton_updated.
static func palm(axis: Vector3, normal: Vector3) -> Basis:
	var back := normal.slide(axis).normalized()
	return Basis(axis,back,axis.cross(back))

func hammer(t: float) -> Vector3:
	return Work.hammer(t,player.get_meta("figure",{}).get("hammer_pitch",-.055))

func fit_hands() -> void:
	var axis := Vector3.ZERO
	if shaft:
		axis = (sk.get_bone_global_pose(other).origin-sk.get_bone_global_pose(held).origin).normalized()
	elif player.assigned_animation=="build":
		axis = hammer(player.current_animation_position/player.current_animation_length)
	for p in palms:
		var wrist := sk.get_bone_global_pose(p.wrist)
		if axis.is_zero_approx():
			sk.set_bone_pose_rotation(p.index,Quaternion.IDENTITY)
			if p.bridge>=0:sk.set_bone_pose_rotation(p.bridge,Quaternion.IDENTITY)
			continue
		var sign_x := -1.0 if p.index==held else 1.0
		var fore := (wrist.origin-sk.get_bone_global_pose(p.index).origin).normalized()
		# The thumb stays on the forward side of the shaft. Keep the back
		# of each fist outboard when the forearm lines up with the tool.
		var safe := Vector3(sign_x,-.12,-.24)
		var normal := fore.lerp(safe,smoothstep(.2,.95,absf(fore.dot(axis)))*.70)
		if normal.slide(axis).length_squared()<.0001:
			normal = Vector3.UP if absf(axis.y)<.8 else Vector3.BACK
		var target: Basis = palm(axis,normal)*p.rest
		var local := wrist.basis.inverse()*target
		sk.set_bone_pose_rotation(p.index,local.orthonormalized().get_rotation_quaternion())
		if p.bridge>=0:
			var edge:Vector3=axis.slide(wrist.basis*p.fore).normalized()
			var deviation:float=p.spoke.signed_angle_to(wrist.basis.inverse()*edge,p.fore)
			sk.set_bone_pose_rotation(p.bridge,Quaternion(p.fore,.64*deviation))

func _exit_tree() -> void:
	if is_instance_valid(sk):
		for p in palms:
			sk.set_bone_pose_rotation(p.index,Quaternion.IDENTITY)
			if p.bridge>=0:sk.set_bone_pose_rotation(p.bridge,Quaternion.IDENTITY)

func align_grip() -> void:
	var name_now:=str(player.assigned_animation)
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
	elif tool=="hammer" and name_now=="build":
		basis_now=sk.get_bone_global_pose(held).basis.inverse()*Work.frame(hammer(phase),false)
	elif shaft:
		var local:=sk.get_bone_global_pose(held).affine_inverse()*sk.get_bone_global_pose(other).origin
		if local.length_squared()>.0001:
			if tool in ["axe","pick"]:
				var frame := sk.get_bone_global_pose(held).basis
				basis_now=frame.inverse()*Work.frame((frame*local).normalized(),tool=="axe")
			else:
				basis_now=Basis(Quaternion(held_basis.y,local.normalized()))*held_basis
	if bone_idx!=target:bone_idx=target
	item.transform=Transform3D(basis_now,origin)
	if bow:
		var center:=Vector3(-.047,0,0)
		if name_now in ["bow_draw","bow_hold","bow_release"]:
			var pull:=(sk.get_bone_global_pose(held)*item.transform).affine_inverse()*sk.get_bone_global_pose(sk.find_bone("grip_r")).origin
			var weight:=smoothstep(0,.2,phase) if name_now=="bow_draw" else 1.0-smoothstep(.04,.29,phase) if name_now=="bow_release" else 1.0
			center=center.lerp(pull,weight)
		# The anchor is item-local. A parked string does not need to be
		# rebuilt by both the animation mixer and the skeleton each frame.
		if center==last_center:return
		last_center=center
		cord.clear_surfaces()
		cord.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,cord_material)
		cord.surface_add_vertex(Vector3(-.046,-nock,0))
		cord.surface_add_vertex(center)
		cord.surface_add_vertex(Vector3(-.046,nock,0))
		cord.surface_end()
