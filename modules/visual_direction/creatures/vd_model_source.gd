class_name VDModelSource
extends RefCounted
## Where the interface gets character and creature models from (TASK-ART-011). The screens never
## name a model library: Character Studio's models are plugged in here, the old procedural ones
## stay as the fallback for everything the studio has not made yet.
##
##   VDModelSource.use_studio(preload("res://studio/studio_view.gd"))        Codex Character Studio
##   VDModelSource.provider = my_object     any object with creature(ref, lod) and / or hero(view, lod)
##                                          returning a Node3D, or null for "use the fallback"
##
## ref: {id: "deer.old", variant | species, base}.  view: {race, look, gear: [ids], weapons: [ids]}.
## Clips are found by name in the model's AnimationPlayer; the studio's naming (idle, walk, run,
## eat, alert, death ...) and the old library's play_state() both work.

static var provider: Object


static func creature(ref: Dictionary, lod := 0) -> Node3D:
	var n: Node3D = null
	if provider and provider.has_method(&"creature"):
		n = provider.creature(ref, lod)
	if n == null:
		n = VDCreatureVariants.create(ref.variant) if ref.has("variant") else CharacterLibrary.create_animal(ref.species, int(ref.get("base", 0)))
	return n


static func hero(view: Dictionary, lod := 0) -> Node3D:
	var n: Node3D = null
	if provider and provider.has_method(&"hero"):
		n = provider.hero(view, lod)
	if n == null:
		var h := VDHero.new()
		h.auto_tools = false
		h.look = view.get("look", {}) if not (view.get("look", {}) as Dictionary).is_empty() else VDRaces.default_appearance(StringName(view.get("race", "lepus")))
		h.ready.connect(func() -> void:
			h.wear(view.get("gear", []))
			h.set_weapons(view.get("weapons", []), false), CONNECT_ONE_SHOT)
		n = h
	return n


static func use_studio(script: Script) -> void:
	provider = Studio.new(script)


static func _player(n: Node3D) -> AnimationPlayer:
	if n == null:
		return null
	var found := n.find_children("*", "AnimationPlayer", true, false)
	return found[0] if not found.is_empty() else null


static func has_clip(n: Node3D, clip: StringName) -> bool:
	if n is CLAnimal or n is CLCharacter:
		return true
	var p := _player(n)
	return p != null and p.has_animation(clip)


static func play(n: Node3D, clip: StringName) -> void:
	if n is CLAnimal:
		(n as CLAnimal).play_state(clip)
	elif n is VDHero:
		(n as VDHero).play(clip, 0.2)
	else:
		var p := _player(n)
		if p and p.has_animation(clip):
			p.play(clip, 0.2)


## Adapter for studio/studio_view.gd (Codex, TASK-ART-C03). Only an approved, matching model is
## used: a variant the studio has not made (albino, old, magic ...) keeps the old one, it is not
## silently shown as an ordinary deer.
class Studio extends RefCounted:
	const CREATURES := {&"deer.common": "deer", &"sentinel": "sentinel"}
	const RACES := [&"lepus", &"human", &"draconid"]
	var source: Script
	var use_heroes := false   ## the studio's hero has one fixed outfit: on only when the host's gear matches it

	func _init(p_script: Script) -> void:
		source = p_script

	func creature(ref: Dictionary, lod: int) -> Node3D:
		var id: String = CREATURES.get(StringName(ref.get("id", ref.get("variant", ""))), "")
		return source.instance(id, clampi(lod, 0, 2)) if id != "" else null

	func hero(view: Dictionary, lod: int) -> Node3D:
		var race := StringName(view.get("race", ""))
		return source.instance(String(race), clampi(lod, 0, 2), float(view.get("look", {}).get("height", 1.0))) if use_heroes and race in RACES else null
