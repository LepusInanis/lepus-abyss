class_name CLFieldProvider
extends VLFieldProvider
## VLFieldProvider (visual library: trees, rocks, buildings ...) plus the character library
## (animated traveller, animals, fish schools). Drop-in replacement where the game creates a
## VLFieldProvider and checks `provider is VLFieldProvider`:
##
##     scene.provider = CLFieldProvider.new()
##
## Needs modules/visual_library/ in the project (the standalone CLProvider does not).

var hero_appearance: Variant = null
var cancel_host_motion := true
var draw_fishing_line := false


static func supports(kind: String) -> bool:
	return CLProvider.handles(kind) or VLFieldProvider.supports(kind)


func create_visual(kind: String, style: float) -> Node3D:
	if CLProvider.handles(kind):
		return CLProvider.make(kind, style, hero_appearance, cancel_host_motion, draw_fishing_line)
	return super.create_visual(kind, style)
