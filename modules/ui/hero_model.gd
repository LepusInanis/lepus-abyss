extends TextureRect
## One cropped, private render target. Idle pose is sampled once. Orbit and
## pinch never share an input surface with stat allocation or the item list.
const Rig := preload("res://modules/art/studio_rig.gd")
const Journey := preload("res://modules/game/journey.gd")
var rig := Rig.new()
var view := SubViewport.new()
var camera := Camera3D.new()
var pointers := {}
var yaw := -0.28
var zoom := 1.0
var stature := 2.0
var base_height := 1.0

func dress(game: Journey) -> void:
	name = "DressedHero"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = MOUSE_FILTER_STOP
	var look := game.identity.appearance if game.identity.appearance else Rig.Studio.legacy(game.look)
	rig.configure(look,game.identity.style,game.cargo.worn,"hero")
	add_child(view)
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(size*1.5)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	texture = view.get_texture()
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sun := DirectionalLight3D.new()
	view.add_child(sun)
	sun.rotation_degrees = Vector3(-32,32,0)
	sun.light_energy = 1.4
	var holder := Node3D.new()
	view.add_child(holder)
	stature = (2.12 if look.race=="draconid" else VDRaces.top_height(StringName(look.race)))*float(look.get("height",1.0))
	base_height = stature*0.51
	if not rig.build(holder,1,game.hand,Rig.pose(game.hand,"idle")):
		return
	rig.tier(game.workshop.grade(game.hand))
	rig.player.pause()
	refresh()

func refresh() -> void:
	if not is_instance_valid(rig.model):
		return
	rig.model.rotation.y = yaw
	camera.size = stature*1.12/zoom
	var focus := Vector3.UP*(base_height+maxf(0,zoom-1)*stature*0.22)
	camera.look_at_from_position(focus+Vector3(0,0.36,4.0),focus,Vector3.UP)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			pointers[e.index] = e.position
		else:
			pointers.erase(e.index)
	elif e is InputEventScreenDrag and pointers.has(e.index):
		var before := pointers.values()
		pointers[e.index] = e.position
		if before.size()==1:
			yaw += e.relative.x*0.016
		else:
			var after := pointers.values()
			var gap: float = before[0].distance_to(before[1])
			if gap>8:
				zoom = clampf(zoom*after[0].distance_to(after[1])/gap,0.72,2.1)
		refresh()
	elif e is InputEventMouseMotion and e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		yaw += e.relative.x*0.016
		refresh()
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom = clampf(zoom*(1.12 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 0.89),0.72,2.1)
		refresh()
	accept_event()
