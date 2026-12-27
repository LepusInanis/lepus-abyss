extends SceneTree
## Capture the actual creation screen and exercise the mobile drag path.
const Creator := preload("res://modules/ui/creator.gd")
var editor := Creator.new()

func _initialize() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.index = 1
	e.pressed = down
	root.push_input(e,true)

func slide(control: HSlider, part: float) -> void:
	var box := control.get_global_rect()
	var at := box.get_center()
	touch(at,true)
	var event := InputEventScreenDrag.new()
	event.position = at+Vector2.RIGHT*(box.size.x+16)*(part-.5)
	event.relative = event.position-at
	event.index = 1
	root.push_input(event,true)
	touch(event.position,false)
	await process_frame
	assert(is_equal_approx(control.value,part))

func run() -> void:
	root.content_scale_size = root.size
	var path := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(path)
	editor.nickname.text = "Лира"
	if "base" in OS.get_cmdline_user_args():
		editor.show_gear=true
		editor.details.layers=true
	root.add_child(editor)
	await process_frame
	editor.set_race(&"lepus")
	await process_frame
	var at := (editor._opts.get_child(0).get_child(1) as Button).get_global_rect().get_center()
	touch(at,true)
	touch(at,false)
	await process_frame
	assert(editor.details.sex=="f")
	editor._yaw_target = -57.
	editor._zoom = .91
	editor._process(.13)
	var size := editor._opts.get_child(3).get_child(1) as HSlider
	var bust := editor._bust_row.get_child(1) as HSlider
	for pair: Vector2 in [Vector2.ZERO,Vector2(.0,.5),Vector2(.0,1.),Vector2.ONE]:
		await slide(size,pair.x)
		await slide(bust,pair.y)
		await process_frame
		await RenderingServer.frame_post_draw
		assert(is_equal_approx(editor.portrait.look.build,pair.x))
		assert(is_equal_approx(editor.portrait.details.bust,pair.y))
		var name := "editor%d%d.jpg"%[roundi(pair.x*10),roundi(pair.y*10)]
		assert(root.get_texture().get_image().save_jpg(path.path_join(name),.96)==OK)
	print("Forms18 editor: 4 captures with touch input OK")
	quit()
