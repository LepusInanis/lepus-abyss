extends SceneTree
## The actual mobile editor. Exercise touch routing, a full turn at zero
## build, all three extra sliders, profile persistence, and the face camera.
## --fixed-fps 12 --resolution 1152x648 --script tests/portrait24.gd -- OUTPUT
const Main:=preload("res://main.gd")
const Creator:=preload("res://modules/ui/creator.gd")
var c:=Creator.new()
var destination:=""
var frame:=0
var axes:=0

func _initialize()->void:
	run.call_deferred()

func show_frame()->void:
	await process_frame
	if destination:
		await RenderingServer.frame_post_draw
		var path:=destination.path_join("p%04d.jpg"%frame)
		assert(root.get_texture().get_image().save_jpg(path,.938)==OK)
	frame+=1

func touch(point:Vector2,down:bool)->void:
	var event:=InputEventScreenTouch.new()
	event.index=1
	event.position=point
	event.pressed=down
	root.push_input(event,true)

func vertices()->PackedVector3Array:
	var body:=c.portrait.model.find_child("Body",true,false) as MeshInstance3D
	return body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func tap(button:Button)->void:
	var p:=button.get_global_rect().get_center()
	touch(p,true)
	touch(p,false)
	await process_frame

func exercise()->void:
	var scroller:ScrollContainer=c._opts.get_parent().get_parent()
	var box:=c._opts.get_node("Proportions")
	var button:=c._opts.get_child(box.get_index()-1) as Button
	scroller.ensure_control_visible(button)
	await process_frame
	await tap(button)
	assert(box.visible)
	await process_frame
	var index:=0
	var reference:=c.portrait.model
	for key:String in Creator.Identity.PROPORTIONS:
		var s:=box.get_child(index).get_child(1) as HSlider
		scroller.ensure_control_visible(s)
		await process_frame
		var at:=s.get_global_rect().get_center()
		var end:=at+Vector2.RIGHT*(s.size.x+16.)*(.46 if index!=1 else -.35)
		var before:=vertices()
		touch(at,true)
		var drag:=InputEventScreenDrag.new()
		drag.index=1
		drag.position=end
		drag.relative=end-at
		root.push_input(drag,true)
		touch(end,false)
		await show_frame()
		await show_frame()
		assert(absf(s.value-.5)>.18 and is_equal_approx(c.details[key],s.value),key)
		assert(vertices()!=before and c.portrait.model==reference)
		index+=1
		axes+=1
	var game:=Main.Journey.new("Фигура",3,true)
	assert(game.identity.restore({"race":String(c._race()),"name":"Рин","look":c.look,"style":c.details}))
	var loaded:=Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(game))
	assert(loaded and loaded.identity.encode()==game.identity.encode())
	for key:String in Creator.Identity.PROPORTIONS:
		for val:Variant in [true,null,INF,-.1,1.1,NAN]:
			var bad:=game.identity.encode().duplicate(true)
			bad.style[key]=val
			assert(not loaded.identity.restore(bad))
	scroller.scroll_vertical=0

func run()->void:
	if DisplayServer.get_name()!="headless":
		destination=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(destination)
	root.content_scale_size=root.size
	c.nickname.text="Рин"
	c.details.layers=true
	root.add_child(c)
	await process_frame
	for race:StringName in VDRaces.IDS:
		for sex:String in ["m","f"]:
			c.close_up=false
			c._face_button.button_pressed=false
			c.details={"sex":sex,"mood":"neutral","layers":true,"tail":1.}
			c.set_look(VDRaces.default_appearance(race))
			c.play_anim(&"idle")
			c._yaw_target=-15.
			c._process(.15)
			await process_frame
			assert(c._race()==race and c.look.build==0. and not c.hero.visible)
			for k in 49:
				c._yaw_target=-15.+360.*k/48.
				await show_frame()
			await exercise()
			await tap(c._face_button)
			assert(c.close_up)
			for k in 10:await show_frame()
			print("Portrait24 · ",race," ",sex," frame ",frame," · ",c.details)
	c.free()
	print("Portrait24 OK · ",frame," frames, ",axes," touch morphs, six round trips")
	quit()
