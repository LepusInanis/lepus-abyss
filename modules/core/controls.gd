extends RefCounted

const MOVE := [&"west", &"east", &"north", &"south"]
var finger: int = -1
var pointer: bool = false
var radius := 67.0
var stick := Vector2.ZERO

func bind(action: StringName, key: Key, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.16)
	var keyboard := InputEventKey.new()
	keyboard.physical_keycode = key
	InputMap.action_add_event(action, keyboard)
	var gamepad := InputEventJoypadButton.new()
	gamepad.button_index = button
	InputMap.action_add_event(action, gamepad)

func setup() -> void:
	var keys := [KEY_A, KEY_D, KEY_W, KEY_S]
	var arrows := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
	var pad := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]
	for i in 4:
		bind(MOVE[i], keys[i], pad[i])
		var arrow := InputEventKey.new()
		arrow.physical_keycode = arrows[i]
		InputMap.action_add_event(MOVE[i], arrow)
		var axis := InputEventJoypadMotion.new()
		axis.axis = JOY_AXIS_LEFT_X if i < 2 else JOY_AXIS_LEFT_Y
		axis.axis_value = -1 if i % 2 == 0 else 1
		InputMap.action_add_event(MOVE[i], axis)
	bind(&"block",KEY_K,JOY_BUTTON_RIGHT_STICK)
	bind(&"strike",KEY_J,JOY_BUTTON_A)
	bind(&"evade",KEY_SHIFT,JOY_BUTTON_B)
	bind(&"rest_menu", KEY_H, JOY_BUTTON_BACK)
	bind(&"build", KEY_B, JOY_BUTTON_LEFT_STICK)
	bind(&"rotate_piece", KEY_R, JOY_BUTTON_X)
	bind(&"toggle_grid", KEY_G, JOY_BUTTON_Y)
	bind(&"place_piece", KEY_ENTER, JOY_BUTTON_A)
	bind(&"reel", KEY_SPACE, JOY_BUTTON_LEFT_SHOULDER)
	bind(&"nearby", KEY_F, JOY_BUTTON_MISC1)
	bind(&"collect", KEY_E, JOY_BUTTON_X)
	bind(&"camp", KEY_C, JOY_BUTTON_Y)
	bind(&"pack", KEY_I, JOY_BUTTON_RIGHT_SHOULDER)
	bind(&"pause", KEY_ESCAPE, JOY_BUTTON_START)
	bind(&"approach", KEY_SPACE, JOY_BUTTON_LEFT_SHOULDER)
	for i in 2:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT if i == 0 else MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("approach" if i == 0 else "collect", mouse)

func reset() -> void:
	finger = -1
	pointer = false
	stick = Vector2.ZERO
	for action: StringName in MOVE:
		Input.action_release(action)

func steer(pos: Vector2, center: Vector2) -> void:
	stick = ((pos - center) / radius).limit_length()
	drive(stick)

func drive(v: Vector2) -> void:
	var strengths := [-v.x, v.x, -v.y, v.y]
	for i in 4:
		if strengths[i] > 0.05:
			Input.action_press(MOVE[i], strengths[i])
		else:
			Input.action_release(MOVE[i])

func touch(event: InputEvent, center: Vector2) -> bool:
	if event is InputEventScreenTouch:
		if event.pressed and finger < 0 and event.position.distance_to(center) < 118:
			finger = event.index
			steer(event.position, center)
			return true
		if not event.pressed and finger == event.index:
			reset()
			return true
	if event is InputEventScreenDrag and event.index == finger:
		steer(event.position, center)
		return true
	return false

func movement(offset: Vector2) -> Vector2:
	if pointer and finger < 0:
		drive((offset / 74.0).limit_length())
	return Input.get_vector("west", "east", "north", "south")
