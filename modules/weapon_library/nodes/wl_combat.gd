class_name WLCombat
extends Node
## Combat adapter for a CLCharacter (character library hero). It does not change the
## character library: it adds the "combat" AnimationLibrary to the hero's AnimationPlayer,
## creates sockets (BoneAttachment3D) for weapons and plays combat clips.
## There is no damage, hit detection or balance here: the game listens to the signals.
##
##   var combat := WLCombat.attach(hero)              # child node of the hero
##   combat.equip(&"sword", &"iron", 1)                # weapon on the belt (sheathed)
##   combat.equip_shield(&"wood", 0)                   # shield on the back (sheathed)
##   combat.draw()                                     # reach, grab -> hand; stance
##   combat.attack()                                   # slash / chop combo by weapon class
##   combat.hit_frame.connect(func(clip): deal_damage())
##   combat.set_locomotion(speed)                      # call instead of hero.set_locomotion
##
## Sockets: hand_r (weapon), hand_l (bow), forearm_l (shield), belt (hips, left side),
## back (chest, diagonal). Positions are in CLHumanoid bone space; see SOCKETS.

signal attack_started(clip: StringName)   ## damage window opens (event attack_start)
signal hit_frame(clip: StringName)        ## impact frame (event hit): apply damage here
signal attack_ended(clip: StringName)     ## damage window closes (event attack_end)
signal arrow_released(origin: Transform3D) ## bow: the arrow leaves the string (-Z... +Z of origin is the flight direction)
signal block_changed(active: bool)
signal dodge_window(active: bool)         ## invulnerability window of a dodge
signal recovered                          ## hit reaction over
signal weapon_drawn
signal weapon_sheathed
signal action_done(clip: StringName)      ## any one-shot combat clip finished

const LIB := &"combat"

## Socket -> [bone, local transform of the socket in bone space].
## Weapon space: grip at the origin, the weapon along +Y, edge to -Z (like CLTools).
static var SOCKETS := {
	&"hand_r": [&"hand_r", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(160.0)), Vector3(0, -0.05, 0))],
	&"hand_l": [&"hand_l", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0, -0.05, 0.0))],
	&"forearm_l": [&"lower_arm_l", Transform3D(Basis.from_euler(Vector3(deg_to_rad(-90.0), 0, deg_to_rad(90.0))), Vector3(0.06, -0.1, 0))],
	&"belt": [&"hips", Transform3D(Basis.from_euler(Vector3(deg_to_rad(155.0), 0, deg_to_rad(-12.0))), Vector3(0.15, 0.05, 0.03))],
	&"back": [&"chest", Transform3D(Basis.from_euler(Vector3(deg_to_rad(10.0), deg_to_rad(90.0), deg_to_rad(-140.0))), Vector3(0.0, 0.1, -0.15))],
	&"back_shield": [&"chest", Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(90.0), 0)), Vector3(0.0, 0.05, -0.17))],
}

var hero: CLCharacter
var weapon: WLWeapon         ## main weapon (or bow), null = unarmed
var shield: WLWeapon
var arrow: WLWeapon          ## nocked arrow while drawing a bow
var drawn := false           ## weapon in hand (combat stance) or on the belt / back
var in_combat := false       ## true while drawn: idle uses the class stance
var busy: StringName = &""   ## current one-shot combat clip ("combat/slash_1h"), empty when free
var blocking := false
var combo := 0
var arrow_material: StringName = &"wood"
var _sockets := {}
var _queued_attack := false


static func attach(p_hero: CLCharacter) -> WLCombat:
	var c := WLCombat.new()
	c.name = "WLCombat"
	p_hero.add_child(c)
	c.setup(p_hero)
	return c


func setup(p_hero: CLCharacter) -> void:
	hero = p_hero
	if hero.skeleton == null:
		hero.rebuild()
	if not hero.player.has_animation_library(LIB):
		hero.player.add_animation_library(LIB, WLCombatAnims.library())
	if not hero.anim_event.is_connected(_on_event):
		hero.anim_event.connect(_on_event)
		hero.action_finished.connect(_on_finished)
	_sockets.clear()


## Weapon class of the drawn weapon: unarmed, 1h, dagger, 2h, spear, bow.
func weapon_class() -> StringName:
	if weapon == null or not drawn:
		return &"unarmed"
	return WeaponLibrary.INFO[weapon.kind]["class"]


func stance_clip() -> StringName:
	var c := weapon_class()
	return StringName("%s/stance_%s" % [LIB, c])


# --------------------------------------------------------------- equipment

func socket(id: StringName) -> Node3D:
	if _sockets.has(id) and is_instance_valid(_sockets[id]):
		return _sockets[id]
	var def: Array = SOCKETS[id]
	var ba := BoneAttachment3D.new()
	ba.name = "Socket_%s" % id
	ba.bone_name = def[0]
	hero.skeleton.add_child(ba)
	var holder := Node3D.new()
	holder.name = "Holder"
	holder.transform = def[1]
	ba.add_child(holder)
	_sockets[id] = holder
	return holder


## Sets the main weapon (kind from WeaponLibrary.KINDS, not arrow / shield). It starts sheathed
## (belt for short weapons, back for long ones) unless `in_hand`.
func equip(kind: StringName, material: StringName = &"iron", variant := 0, in_hand := false) -> WLWeapon:
	unequip_weapon()
	if not WeaponLibrary.has_weapon(kind, material) or kind in [&"arrow", &"shield"]:
		push_warning("WLCombat: cannot equip %s/%s" % [kind, material])
		return null
	weapon = WeaponLibrary.create(kind, material, variant)
	WLWeapon.lod_camera_offset = hero.lod_camera_offset
	if in_hand:
		_to_hand()
		drawn = true
		in_combat = true
	else:
		socket(_holster_of(kind)).add_child(weapon)
	return weapon


func equip_shield(material: StringName = &"wood", variant := 0) -> WLWeapon:
	if shield:
		shield.queue_free()
	shield = WeaponLibrary.create(&"shield", material, variant)
	socket(&"forearm_l" if drawn and _shield_usable() else &"back_shield").add_child(shield)
	return shield


func unequip_weapon() -> void:
	if weapon:
		weapon.queue_free()
	weapon = null
	_drop_arrow()
	if drawn:
		drawn = false
	_place_shield()


func unequip_all() -> void:
	unequip_weapon()
	if shield:
		shield.queue_free()
	shield = null
	in_combat = false


func _holster_of(kind: StringName) -> StringName:
	return &"belt" if kind in [&"dagger", &"sword", &"club"] else &"back"


func _shield_usable() -> bool:
	return weapon == null or int(WeaponLibrary.INFO[weapon.kind]["hands"]) == 1


func _to_hand() -> void:
	if weapon == null:
		return
	hero.unequip()  # tools leave the right hand
	var target := socket(&"hand_l" if weapon.kind == &"bow" else &"hand_r")
	_reparent(weapon, target)
	if weapon.kind == &"bow":
		weapon.nock_target = socket(&"hand_r")
	_place_shield()


func _to_holster() -> void:
	if weapon == null:
		return
	weapon.nock_target = null
	_reparent(weapon, socket(_holster_of(weapon.kind)))
	_place_shield()


func _place_shield() -> void:
	if shield == null:
		return
	var on_arm := drawn and _shield_usable()
	_reparent(shield, socket(&"forearm_l" if on_arm else &"back_shield"))


static func _reparent(n: Node3D, parent: Node3D) -> void:
	if n.get_parent() == parent:
		return
	if n.get_parent():
		n.get_parent().remove_child(n)
	parent.add_child(n)
	n.transform = Transform3D.IDENTITY


# --------------------------------------------------------------- actions

## Draws the weapon (or raises the fists when unarmed): plays draw_belt / draw_back,
## the weapon moves to the hand on the "grab" event. Returns false while busy.
func draw() -> bool:
	if busy != &"" and not _interruptible():
		return false
	in_combat = true
	if weapon == null or drawn:
		drawn = weapon != null
		_place_shield()
		_play_stance()
		weapon_drawn.emit()
		return true
	return _play(&"draw_belt" if _holster_of(weapon.kind) == &"belt" else &"draw_back")


## Puts the weapon away (stow event) and leaves combat.
func sheathe() -> bool:
	if busy != &"" and not _interruptible():
		return false
	_drop_arrow()
	blocking = false
	if weapon == null or not drawn:
		in_combat = false
		drawn = false
		_place_shield()
		hero.stop_action()
		weapon_sheathed.emit()
		return true
	return _play(&"sheathe_belt" if _holster_of(weapon.kind) == &"belt" else &"sheathe_back")


## Attacks with the drawn weapon. Alternates the two clips of the class (combo); input during
## the late part of an attack (after attack_end) is queued. Bows: draws (call release()).
func attack() -> bool:
	if not in_combat:
		draw()
		return false
	if busy != &"":
		if busy.begins_with(LIB + "/") and _can_queue():
			_queued_attack = true
		return false
	var c := weapon_class()
	var clips: Array = {
		&"unarmed": [&"punch_1", &"punch_2"], &"1h": [&"slash_1h", &"chop_1h"], &"dagger": [&"stab", &"slash_1h"],
		&"2h": [&"swing_2h", &"smash_2h"], &"spear": [&"thrust_spear", &"thrust_spear"], &"bow": [&"bow_draw", &"bow_draw"],
	}[c]
	var clip: StringName = clips[combo % 2]
	combo += 1
	blocking = false
	return _play(clip)


## Bow: releases the arrow (after bow_draw / bow_hold).
func release() -> bool:
	if weapon_class() != &"bow" or busy not in [StringName(LIB + "/bow_draw"), StringName(LIB + "/bow_hold")]:
		return false
	return _play(&"bow_release")


func block(on: bool) -> void:
	if on == blocking or not in_combat:
		return
	if on and busy != &"" and not _interruptible():
		return
	blocking = on
	block_changed.emit(on)
	if on:
		_play(&"block")
	else:
		busy = &""
		hero.action = &""
		_play_stance()


## The game reports a blocked hit: short push-back, guard stays up.
func block_impact() -> void:
	if blocking:
		_play(&"block_hit")


## Dodge clip: dir = &"back", &"left" or &"right". Moving the character is up to the game
## (dodge_window gives the invulnerability frames).
func dodge(dir: StringName = &"back") -> bool:
	if not in_combat:
		in_combat = true
	blocking = false
	_drop_arrow()
	return _play(StringName("dodge_" + String(dir)), 0.08)


## Hit reaction (interrupts attacks).
func take_hit(heavy := false) -> void:
	blocking = false
	_drop_arrow()
	_play(&"hit_heavy" if heavy else &"hit_light", 0.06)


## Call instead of hero.set_locomotion while combat is attached: moving plays walk / run,
## standing still plays the stance in combat; one-shot combat clips are not cancelled.
func set_locomotion(speed: float) -> void:
	if busy != &"":
		return
	if not in_combat or speed >= CLCharacter.WALK_MIN:
		if hero.action == LIB:
			hero.action = &""
		hero.set_locomotion(speed)
		return
	_play_stance()


# --------------------------------------------------------------- internals

func _play(clip: StringName, blend := 0.12) -> bool:
	var full := StringName("%s/%s" % [LIB, clip])
	if not hero.player.has_animation(full):
		push_warning("WLCombat: no clip %s" % full)
		return false
	var info: Dictionary = WLCombatAnims.CLIPS[clip]
	hero.action = LIB  # keeps CLCharacter from switching to idle
	busy = full if not info.loop else &""
	if clip == &"bow_draw":
		_nock()
	var again := hero.player.current_animation == String(full)
	var ok := hero.play(full, blend)
	if again:
		hero.player.seek(0.0, true)  # restart the same clip (combo with one clip, block_hit)
	return ok


func _play_stance() -> void:
	busy = &""
	hero.action = LIB
	var s := stance_clip()
	if hero.current != s:
		hero.play(s, 0.2)


func _interruptible() -> bool:
	return busy.ends_with("_hold") or busy.ends_with("/block")


func _can_queue() -> bool:
	return hero.player.current_animation_position > hero.player.current_animation_length * 0.55


func _nock() -> void:
	_drop_arrow()
	arrow = WeaponLibrary.create(&"arrow", arrow_material, 0)
	var holder := Node3D.new()
	holder.name = "ArrowHold"
	# arrow along the bow's +Z (flight direction) with the nock at the drawing hand
	holder.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(0, -0.06, 0.02))
	socket(&"hand_r").add_child(holder)
	holder.add_child(arrow)


func _drop_arrow() -> void:
	if arrow:
		arrow.get_parent().queue_free()
	arrow = null


func _on_event(e: StringName) -> void:
	var clip := hero.current
	match e:
		&"attack_start":
			attack_started.emit(clip)
		&"hit":
			hit_frame.emit(clip)
		&"attack_end":
			attack_ended.emit(clip)
		&"grab":
			drawn = true
			_to_hand()
			weapon_drawn.emit()
		&"stow":
			drawn = false
			_to_holster()
			weapon_sheathed.emit()
		&"release":
			if arrow and weapon:
				var t := arrow.global_transform
				# flight direction: along the bow's arrow axis
				var dir := weapon.global_transform.basis.z.normalized()
				t.basis = Basis.looking_at(-dir, Vector3.UP)
				arrow_released.emit(t)
			_drop_arrow()
		&"dodge_start":
			dodge_window.emit(true)
		&"dodge_end":
			dodge_window.emit(false)
		&"block_up":
			pass
		&"recover":
			recovered.emit()


func _on_finished(clip: StringName) -> void:
	if not String(clip).begins_with(LIB + "/"):
		return
	var short := StringName(String(clip).trim_prefix(LIB + "/"))
	var info: Dictionary = WLCombatAnims.CLIPS.get(short, {})
	if info.get("loop", false):
		return
	busy = &""
	action_done.emit(short)
	if info.has("next") and (short != &"block_hit" or blocking):
		if short == &"block" and not blocking:
			_play_stance()
			return
		_play(info.next, 0.08)
		return
	if short in [&"sheathe_belt", &"sheathe_back"]:
		in_combat = false
		hero.stop_action()
		return
	if _queued_attack:
		_queued_attack = false
		attack()
		return
	combo = 0 if not short in [&"punch_1", &"slash_1h", &"swing_2h", &"stab"] else combo
	_play_stance()
