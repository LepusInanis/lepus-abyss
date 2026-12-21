extends RefCounted

const OUTFITS := [&"traveler",&"farmer",&"miner",&"fisher",&"abyss"]
const FUR := [&"snow",&"cream",&"ash",&"hazel",&"cocoa",&"ink",&"dusk"]
const EARS := [&"up",&"lop",&"split"]
const TIERS := [0,1,2]
var actor: CLCharacter
var root: CLHeroRoot
var remaining := 0.0
var fishing := false
var facing := Vector2.ZERO
var visible_item := ""
var last := Vector3.INF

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
	actor = node.character
	actor.auto_locomotion = false
	actor.auto_tools = false
	actor.pause_offscreen = false
	remaining = 0
	fishing = false
	last = Vector3.INF

func move(pos: Vector3, direction: Vector2, delta: float, moving: bool) -> void:
	var speed := 0.0
	if moving and delta > 0 and last.is_finite():
		speed = Vector2(pos.x-last.x,pos.z-last.z).length()/delta
		if remaining > 0:
			stop()
	last = pos
	root.position = pos
	if remaining <= 0 and not fishing:
		root.rotation.y = atan2(direction.x,direction.y)
		if not moving and is_instance_valid(attachment):
			armed("stance_"+str(POSE.get(held_weapon,"1h")))
		else:
			actor.set_locomotion(speed)

func act(clip: StringName, grade: int = 0, direction: Vector2 = Vector2.ZERO, duration: float = 0) -> void:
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
	actor.line_target = Vector3(point.x,0.075,point.y)

func tick(delta: float, reel: bool) -> void:
	if fishing:
		if actor.action != &"fish_cast":
			var clip := &"fish_reel" if reel else &"fish_wait"
			if actor.action != clip:
				actor.do_action(clip,0.12)
	elif remaining > 0:
		remaining -= delta
		if remaining <= 0:
			stop()

const POSE := {"spear":"spear","bow":"bow","maul":"2h","battleaxe":"2h"}
const STRIKE := {"spear":"thrust_spear","bow":"bow_release","maul":"smash_2h","battleaxe":"swing_2h",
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
	var skin := StringName(WEAPON_SKINS[id])
	var spec: Array = VDGear.WEAPONS[skin]
	var anchor := "forearm_l" if id=="shield" else ("hand_l" if id=="bow" else "hand_r")
	var socket: Array = WLCombat.SOCKETS[anchor]
	attachment = BoneAttachment3D.new()
	attachment.bone_name = socket[0]
	actor.skeleton.add_child(attachment)
	var holder := Node3D.new()
	holder.transform = socket[1]
	attachment.add_child(holder)
	var prop: Node3D
	if id=="spear":
		prop = preload("res://studio/studio_view.gd").create_weapon(&"spear")
	if not prop:
		prop = WeaponLibrary.create(spec[0],spec[1],spec[2])
	holder.add_child(prop)

func hold(item: String, grade: int) -> void:
	if fishing or remaining>0 or not actor:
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
	stop()
	if not aim.is_zero_approx():
		root.rotation.y = atan2(aim.x,aim.y)
	if id!="fists":
		attach_weapon(id)
	remaining = duration
	if Arms.provider and Arms.provider.has_method("play_weapon"):
		if Arms.provider.call("play_weapon",actor,StringName(id),StringName(motion),duration)==true:
			return
	armed("block" if motion=="block" else STRIKE[id],duration)

func attack(id: String, aim: Vector2, delay: float) -> void:
	combat_clip(id,"strike",aim,delay*2.0)

func defend(id: String) -> void:
	combat_clip(id,"block",Vector2.ZERO,0.45)
