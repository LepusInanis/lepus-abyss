extends SceneTree
const Creator := preload("res://modules/ui/creator.gd")
var c := Creator.new()
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	root.add_child(c)
	c.set_process(false)
	c.show_gear = true
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	for race in VDRaces.IDS:
		for sex: String in ["m","f"]:
			c.details.sex = sex
			var profile: Dictionary = VDRaces.RACES[race]
			for n in 2:
				c.details.tail = [0.75,1.26][n]
				c.equipped = {"chest":["armor.cuirass_leather","armor.cuirass_iron"][n],"back":["bag.field","bag.frame"][n],"belt_l":"bag.pouch","profession":"bag.creel","extra":"bag.satchel","cloak":"armor.cloak","head":"armor.hood","shoulders":"armor.pauldrons_leather","feet":"boots","arms":"armor.bracers","legs":"armor.greaves_iron"}
				var shape := VDRaces.default_appearance(race)
				shape.build = profile.build[n]
				shape.height = profile.height[n]
				if race==&"lepus":
					shape.hair = 1
				c.set_look(shape)
				for pose in [["sword","idle",-22],["spear","run",133],["axe","chop",54]]:
					c._yaw_target = pose[2]
					c._process(1)
					assert(c.portrait.select(pose[0],pose[1]))
					var player := c.portrait.player
					player.pause()
					player.seek(player.current_animation_length*.48,true)
					await process_frame
					await RenderingServer.frame_post_draw
					var key := "%s_%s_%d_%s"%[race,sex,n,pose[1]]
					c._view.get_texture().get_image().save_png(out+"/"+key+".png")
	c.free()
	quit()
