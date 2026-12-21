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
var last := Vector3.INF

static func appearance(look: Array) -> CLAppearance:
	var result := CLAppearance.preset(OUTFITS[look[0]])
	var colors: Array = CLAppearance.FURS[FUR[look[1]]]
	result.fur = colors[0]
	result.fur_light = colors[1]
	result.ears = EARS[look[2]]
	return result

func bind(node: CLHeroRoot) -> void:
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

func stop() -> void:
	remaining = 0
	fishing = false
	if actor:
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
