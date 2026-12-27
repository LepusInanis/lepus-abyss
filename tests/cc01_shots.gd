extends SceneTree
## Render the actual game creator under Compatibility, using deterministic idle.
const Creator := preload("res://modules/ui/creator.gd")
var c := Creator.new()
var out: String

func _initialize() -> void:
	run.call_deferred()

func shot(key: String, angle: int, ui := false) -> void:
	c.portrait.player.pause()
	c.portrait.player.seek(0,true)
	c._yaw = angle
	c._yaw_target = angle
	c._process(1.0)
	await process_frame
	await RenderingServer.frame_post_draw
	var path := "%s/%s.png"%[out,key]
	if ui:
		assert(root.get_texture().get_image().save_png(path+".ui.png")==OK)
	assert(c._view.get_texture().get_image().save_png(path)==OK)

func run() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	c.nickname.text = "Лира"
	root.add_child(c)
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	for race in VDRaces.IDS:
		for sex: String in ["m","f"]:
			c.details.sex = sex
			c.set_look(VDRaces.default_appearance(race))
			for angle: int in [-22,65,165]:
				await shot("%s_%s_%d"%[race,sex,angle],angle,angle==-22)
	if "--base" in OS.get_cmdline_user_args():
		c.free()
		quit()
		return
	for race in [&"lepus",&"human"]:
		c.set_race(race)
		c.close_up = true
		for n in 4:
			c.look.hair = n
			c._rebuild_hero()
			await shot("%s_hair_%d"%[race,n],-32)
	c.close_up = false
	c.set_race(&"lepus")
	var scroll := c._opts.get_parent().get_parent() as ScrollContainer
	await process_frame
	scroll.scroll_vertical = 9999
	for n in 4:
		for row in c._opts.get_children():
			if row.get_meta("appearance","")=="outfit":
				row.get_child(n).pressed.emit()
		c._rebuild_hero()
		await shot("outfit_%d"%n,-22,true)
	c.free()
	quit()
