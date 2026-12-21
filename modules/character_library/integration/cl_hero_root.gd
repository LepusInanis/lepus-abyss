class_name CLHeroRoot
extends Node3D
## Root node returned by CLProvider for the "traveler" kind. The game moves / turns / scales this
## node; the animated CLCharacter is its child, normalised to the contract height.
##
##   hero.character               -> the CLCharacter (do_action, equip, anim_event ...)
##   hero.do_action(&"chop")      -> shortcut; hero.stop_action()
##
## The character derives idle / walk / run from its own movement (auto_locomotion). With
## cancel_host_motion the child cancels the root's roll (rotation.z), which a game may add while
## walking, so the library's gait is not doubled. A vertical bob added by the game cannot be told
## apart from terrain height reliably, so the game should skip its own bob for this node:
##     if not hero is CLHeroRoot: hero.position.y += bob

var character: CLCharacter
var cancel_host_motion := true


func setup(c: CLCharacter, height: float, cancel_motion := true) -> void:
	name = "Traveler"
	character = c
	cancel_host_motion = cancel_motion
	var k := height / maxf(c.get_height(), 0.01)
	c.scale *= k
	c.auto_locomotion = true
	add_child(c)


func do_action(clip: StringName) -> bool:
	return character.do_action(clip)


func stop_action() -> void:
	character.stop_action()


func _process(_delta: float) -> void:
	if cancel_host_motion and character != null:
		character.rotation.z = -rotation.z
