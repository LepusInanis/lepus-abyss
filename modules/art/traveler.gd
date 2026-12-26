extends RefCounted

const OUTFITS := [&"traveler",&"farmer",&"miner",&"fisher",&"abyss"]
const FUR := [&"snow",&"cream",&"ash",&"hazel",&"cocoa",&"ink",&"dusk"]
const EARS := [&"up",&"lop",&"split"]
const TIERS := [0,1,2]
var actor: CLCharacter
var root: Node3D
const Rig := preload("res://modules/art/studio_rig.gd")
var rig: Rig
var gait := "idle"
var selected := "fists"
var target := Vector3.ZERO
var thread: MeshInstance3D
const ROD_EYE := Vector3(0.088,1.89,0)
var keep_moving := false

func field(shape: Dictionary, slots: Dictionary, style: Dictionary, level: int, active: String) -> Node3D:
	var holder := Node3D.new()
	var candidate := Rig.new()
	candidate.configure(shape,style,slots,"world")
	if not candidate.build(holder,level,active,"idle"):
		holder.free()
		return null
	rig = candidate
	root = holder
	actor = null
	fishing = false
	remaining = 0
	thread = null
	last_direction = false
	last = Vector3.INF
	gait = "idle"
	selected = active
	sync_prop()
	return holder

func sync_prop() -> void:
	attachment = rig.mount
	held_weapon = rig.item if rig.item in Rig.Studio.WEAPONS else ""
	visible_item = rig.item

func detail(camera: Camera3D, quality: int) -> void:
	if not rig or remaining>0 or fishing:
		return
	rig.resize(Rig.pixels(camera.get_viewport(),camera.size,rig.look),quality)
	sync_prop()

func pose(item: String, clip: String, duration: float=0) -> void:
	if rig.select(item,clip,duration,true):
		sync_prop()
		remaining = duration if duration>0 else rig.player.current_animation_length

# The pinned rod includes a short parked line and float. During a cast replace
# only those triangles on a private mesh. The shared PackedScene stays intact.
func cast_rod() -> void:
	var rod := rig.mount.get_child(0).find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var arrays := rod.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for i in range(0,idx.size(),3):
		if maxf(pos[idx[i]].x,maxf(pos[idx[i+1]].x,pos[idx[i+2]].x))>0.14:
			continue
		keep.append(idx[i])
		keep.append(idx[i+1])
		keep.append(idx[i+2])
	if keep.size()>0 and keep.size()<idx.size():
		arrays[Mesh.ARRAY_INDEX] = keep
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,rod.mesh.surface_get_material(0))
		rod.mesh = mesh

func line_to_water() -> void:
	if not thread:
		cast_rod()
		thread = MeshInstance3D.new()
		thread.mesh = ImmediateMesh.new()
		thread.name = "FishingLine"
		var cord := StandardMaterial3D.new()
		cord.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cord.albedo_color = Color("ffefd1")
		thread.material_override = cord
		root.add_child(thread)
		var bob := MeshInstance3D.new()
		var float_mesh := SphereMesh.new()
		float_mesh.radius = 0.05
		float_mesh.height = 0.14
		float_mesh.radial_segments = 8
		float_mesh.rings = 4
		bob.mesh = float_mesh
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("ec552a")
		bob.material_override = paint
		thread.add_child(bob)
		bob.position = root.to_local(target)
	var prop := rig.mount.get_child(0) as Node3D
	var tip := root.to_local(prop.to_global(ROD_EYE))
	thread.get_child(0).position = root.to_local(target)
	var mesh := thread.mesh as ImmediateMesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_add_vertex(tip)
	mesh.surface_add_vertex(root.to_local(target))
	mesh.surface_end()

var remaining := 0.0
var fishing := false
var facing := Vector2.ZERO
var visible_item := ""
var last := Vector3.INF
var last_direction := false
var stride_rate := 1.0

static func appearance(look: Array) -> CLAppearance:
	var result := CLAppearance.preset(OUTFITS[look[0]])
	var colors: Array = CLAppearance.FURS[FUR[look[1]]]
	result.fur = colors[0]
	result.fur_light = colors[1]
	result.ears = EARS[look[2]]
	return result

func bind(node: CLHeroRoot) -> void:
	visible_item = ""
	attachment = null
	root = node
	rig = null
	thread = null
	actor = node.character
	actor.auto_locomotion = false
	actor.auto_tools = false
	actor.pause_offscreen = false
	remaining = 0
	fishing = false
	last_direction = false
	last = Vector3.INF

func move(pos: Vector3, direction: Vector2, delta: float, moving: bool) -> void:
	var speed := 0.0
	if moving and delta > 0 and last.is_finite():
		speed = Vector2(pos.x-last.x,pos.z-last.z).length()/delta
		if remaining > 0 and not keep_moving and not fishing:
			# Leave committed tool contacts intact until the downswing.
			if not rig or rig.clip not in Rig.Studio.Motion.HIT or rig.player.current_animation_position>=rig.player.current_animation_length*.54:
				stop()
	last = pos
	var first_move := not last_direction
	root.position = pos
	gait = ("run" if speed>2.5 else "walk") if moving else "idle"
	if remaining <= 0 and not fishing:
		var angle := atan2(direction.x,direction.y)
		root.rotation.y = angle if first_move or delta<=0 else rotate_toward(root.rotation.y,angle,delta*12.0)
		last_direction = true
		if rig:
			stride_rate = 1.0
			if moving and speed>0.01:
				var travel := Rig.Studio.Motion.stride(rig.player.get_meta("figure"),gait=="run")*rig.model.scale.y
				stride_rate = clampf(speed*rig.player.get_animation(gait).length/travel,.25,3.4)
			return
		if not moving and is_instance_valid(attachment):
			armed("stance_"+str(POSE.get(Rig.Studio.Arsenal.family(held_weapon),"1h")))
		else:
			actor.set_locomotion(speed)

func act(clip: StringName, grade: int = 0, direction: Vector2 = Vector2.ZERO, duration: float = 0, contact: Vector2 = Vector2.INF) -> void:
	if rig:
		if not direction.is_zero_approx():
			root.rotation.y = atan2(direction.x,direction.y)
		keep_moving = false
		pose(Rig.TASK_ITEMS.get(String(clip),"fists"),clip,duration)
		if rig.clip == clip:
			rig.tier(grade)
			Rig.Studio.Motion.aim(rig.player,clip,contact/rig.model.scale.y)
		return
	if not actor:
		return
	stop()
	if not direction.is_zero_approx():
		root.rotation.y = atan2(direction.x,direction.y)
	var tool: StringName = CLHumanoidAnims.CLIPS[clip].get("tool",&"")
	if grade >= 0 and tool != &"":
		actor.equip(tool,TIERS[grade])
	actor.do_action(clip,0.12)
	actor.player.seek(0,true)
	remaining = duration if duration > 0 else actor.player.current_animation_length

func cast(point: Vector2, grade: int) -> void:
	act(&"fish_cast",grade,point - Vector2(root.position.x,root.position.z))
	fishing = true
	target = Vector3(point.x,0.075,point.y)
	if rig:
		line_to_water()
	else:
		actor.line_target = target

func tick(delta: float, reel: bool) -> void:
	if fishing and rig:
		if rig.clip!="fish_cast" or not rig.player.is_playing():
			rig.select("rod","fish_reel" if reel else "fish_wait")
		line_to_water()
	elif fishing:
		if actor.action != &"fish_cast":
			var clip := &"fish_reel" if reel else &"fish_wait"
			if actor.action != clip:
				actor.do_action(clip,0.12)
	elif remaining > 0:
		remaining -= delta
		if remaining <= 0:
			if rig:
				keep_moving = false
				hold(selected,-1)
			else:
				stop()

const POSE := {"spear":"spear","bow":"bow","maul":"2h","battleaxe":"2h"}
const STRIKE := {"warpick":"chop_1h","dirk":"stab","sabre":"slash_1h","spear":"thrust_spear","bow":"bow_release","maul":"smash_2h","battleaxe":"swing_2h",
	"club":"chop_1h","dagger":"stab","sword":"slash_1h","shield":"block_hit","fists":"punch_1"}

func armed(clip: String, duration: float=0) -> void:
	if not actor.player.has_animation_library(&"combat"):
		actor.player.add_animation_library(&"combat",WLCombatAnims.library())
	var id := StringName("combat/"+clip)
	var speed := actor.player.get_animation(id).length/duration if duration>0 else 1.0
	actor.play(id,0.1,speed)

const WEAPON_SKINS := {"sword":"weapon.sword_iron","dagger":"weapon.dagger_copper","club":"weapon.club_wood",
	"battleaxe":"weapon.axe_iron","maul":"weapon.hammer_stone","spear":"weapon.spear_iron",
	"bow":"weapon.bow_wood","shield":"weapon.shield_wood"}

func fit_legacy(ids: Array) -> void:
	var shapes := VDGear.build_set(VDRaces.default_appearance(&"lepus"),VDGear.normalize(ids))
	if shapes and shapes[0]:
		var piece := MeshInstance3D.new()
		piece.mesh = shapes[0]
		piece.skin = actor.rig.skin()
		actor.skeleton.add_child(piece)
		piece.skeleton = NodePath("..")

var held_weapon := ""

func attach_weapon(id: String) -> void:
	held_weapon = id
	var family:=Rig.Studio.Arsenal.family(id)
	var skin := StringName(WEAPON_SKINS.get(family,"weapon.sword_iron"))
	var spec: Array = VDGear.WEAPONS[skin]
	var anchor := "forearm_l" if family=="shield" else ("hand_l" if family=="bow" else "hand_r")
	var socket: Array = WLCombat.SOCKETS[anchor]
	attachment = BoneAttachment3D.new()
	attachment.bone_name = socket[0]
	actor.skeleton.add_child(attachment)
	var holder := Node3D.new()
	holder.transform = socket[1]
	attachment.add_child(holder)
	var prop: Node3D
	if id in Rig.Studio.EXTRA:
		prop=Rig.Studio.create_weapon(id)
	elif id=="spear":
		prop = preload("res://studio/studio_view.gd").create_weapon(&"spear")
	if not prop:
		prop = WeaponLibrary.create(spec[0],spec[1],spec[2])
	holder.add_child(prop)

func hold(item: String, grade: int) -> void:
	selected = item
	if fishing or remaining>0:
		return
	if rig:
		if rig.select(item,gait):
			rig.tier(grade)
			rig.player.speed_scale = stride_rate if gait!="idle" else 1.0
			sync_prop()
		return
	if not actor:
		return
	var stamp := item+str(grade)
	if visible_item==stamp:
		return
	if visible_item:
		stop()
	visible_item = stamp
	if grade>=0:
		actor.equip({"axe":&"axe","pick":&"pickaxe","spade":&"shovel","hoe":&"hoe","rod":&"fishing_rod"}[item],grade)
	elif item!="fists":
		attach_weapon(item)

func stop() -> void:
	keep_moving = false
	if rig:
		if thread:
			thread.hide()
			thread.queue_free()
			thread = null
		fishing = false
		remaining = 0
		selected = "fists"
		rig.select("fists","idle")
		sync_prop()
		return
	visible_item = ""
	if is_instance_valid(attachment):
		attachment.hide()
		attachment.queue_free()
		attachment = null
	remaining = 0
	fishing = false
	if actor:
		actor.player.speed_scale = 1.0
		actor.stop_action(0.12)
		actor.unequip()

# The field model leaves a visible seam above the soles in the close-up.
# Add trim to the preview rig only, without editing shared library meshes.
func portrait_trim() -> void:
	if rig:
		return
	var welt := BoxMesh.new()
	welt.size = Vector3(0.108,0.066,0.183)
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color("533425") if actor.appearance.outfit!=&"abyss" else Color("251c31")
	welt.material = leather
	for side: String in ["l","r"]:
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = "foot_"+side
		actor.skeleton.add_child(attachment)
		var shoe := MeshInstance3D.new()
		shoe.mesh = welt
		shoe.position = Vector3(0,-0.005,0.035)
		attachment.add_child(shoe)

const Arms := preload("res://modules/art/arms.gd")
var attachment: BoneAttachment3D

func combat_clip(id: String, motion: String, aim: Vector2, duration: float) -> void:
	if rig:
		if aim:
			root.rotation.y = atan2(aim.x,aim.y)
		var clip: String = STRIKE[Rig.Studio.Arsenal.family(id)]
		if motion=="block":
			clip = Rig.pose(id,"idle") if id in Rig.Studio.SHAFT else "block"
		keep_moving = true
		pose(id,clip,duration)
		return
	stop()
	if not aim.is_zero_approx():
		root.rotation.y = atan2(aim.x,aim.y)
	if id!="fists":
		attach_weapon(id)
	remaining = duration
	if Arms.provider and Arms.provider.has_method("play_weapon"):
		if Arms.provider.call("play_weapon",actor,StringName(id),StringName(motion),duration)==true:
			return
	armed("block" if motion=="block" else STRIKE[Rig.Studio.Arsenal.family(id)],duration)

func attack(id: String, aim: Vector2, delay: float, heavy:bool=false) -> void:
	# C03 bow release occurs at phase .29. Contact of a melee strike is at .50.
	if rig:rig.player.get_meta("figure").heavy=heavy
	combat_clip(id,"strike",aim,delay/0.29 if rig and Rig.Studio.Arsenal.family(id)=="bow" else delay*2.0)
	if rig:rig.player.get_meta("figure").heavy=false

func defend(id: String, duration: float=0.45) -> void:
	combat_clip(id,"block",Vector2.ZERO,duration)

func evade(item: String, duration: float) -> void:
	if rig:
		keep_moving = true
		pose(item,"dodge_back",duration)
	else:
		stop()
