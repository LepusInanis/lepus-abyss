extends SceneTree
## Talent tree screenshots and draw timing (TASK-ART-009D), at the Pixel 10 Pro XL aspect.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_talent_shot.gd -- --out=<dir>
## Saves talents_<name>.png and prints draw time of the graph (CPU side of _draw only; on the
## software renderer of the sandbox, not a device measurement).

var menu: VDTalents
var out := "user://shots"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var bg := ColorRect.new()
	bg.color = Color("1a1720")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	menu = VDTalents.new()
	root.add_child(menu)
	await _frames(4)
	var v := menu.view
	# 1. overview of a tree
	menu.set_track("adventurer")
	await _shot("overview")
	# 2. a filter: locked keystones and actives are highlighted as well as available ones
	menu.set_track("smith")
	menu._pick("type", "active")
	await _shot("filter_active")
	menu.reset_filters()
	menu._pick("state", VDTalentView.ST_LOCKED)
	menu._pick("topic", 1)
	await _shot("filter_locked_topic")
	menu.reset_filters()
	# 3. zoomed in: names, costs, selected keystone with the gold missing path
	menu.set_track("fisher")
	var deep := -1
	for i in v.count:
		if v.kind[i] == 2 and v.state[i] == VDTalentView.ST_LOCKED:
			deep = i
			break
	v.focus(deep)
	v.zoom_at(0.85, v.size * 0.5)
	menu._show()
	await _shot("path")
	# 4. search on a zoomed view
	menu.set_track("mage")
	var word := v.titles[12].substr(0, 4)
	menu._search.text = word
	v.set_search(word)
	v.next_match()
	await _shot("search")
	menu.reset_filters()
	# 5. other structures
	for id in ["farmer", "builder", "alchemist", "engineer", "miner", "trader"]:
		menu.set_track(id)
		await _shot("tree_" + id)
	# 6. synthetic 3000: overview and zoomed in, with draw timing
	menu.set_track("synthetic")
	await _shot("synthetic")
	var ms_over := await _draw_ms()
	var n_over: int = v.stats.nodes_drawn
	v.focus(1500)
	await _frames(2)
	var ms_zoom := await _draw_ms()
	print("synthetic 3000: overview draw %.2f ms (%d nodes), zoomed draw %.2f ms (%d nodes, %d edges)" %
		[ms_over, n_over, ms_zoom, v.stats.nodes_drawn, v.stats.edges_drawn])
	var pan := await _pan_cost()
	print("synthetic 3000: 120 frames of panning at zoom %.2f: %d full redraws, %.2f ms graph draw per frame on average, worst %.2f ms" %
		[v.zoom, pan.redraws, pan.avg, pan.worst])
	v.fit_all()
	await _frames(2)
	pan = await _pan_cost()
	print("synthetic 3000: 120 frames of panning in overview: %d full redraws, %.2f ms per frame on average, worst %.2f ms" %
		[pan.redraws, pan.avg, pan.worst])
	menu.set_track("mage")
	await _frames(2)
	var ms_mage := await _draw_ms()
	print("mage (136): overview draw %.2f ms" % ms_mage)
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _draw_ms() -> float:
	var s := 0.0
	for i in 20:
		menu.view.redraw()
		await process_frame
		s += menu.view.stats.draw_ms
	return s / 20.0


## Simulated drag (6 px per frame): counts full redraws and their CPU cost per frame.
func _pan_cost() -> Dictionary:
	var v := menu.view
	var last: float = v.stats.draw_ms
	var total := 0.0
	var worst := 0.0
	var n := 0
	v.stats.draw_ms = -1.0
	for f in 120:
		v.offset += Vector2(6, 2) if f < 60 else Vector2(-6, -2)
		v._view_changed()
		await process_frame
		if v.stats.draw_ms >= 0.0:
			n += 1
			total += v.stats.draw_ms
			worst = maxf(worst, v.stats.draw_ms)
			v.stats.draw_ms = -1.0
	v.stats.draw_ms = last
	return {"redraws": n, "avg": total / 120.0, "worst": worst}


func _shot(name: String) -> void:
	await _frames(6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/talents_%s.png" % [out, name])
	print("shot talents_", name)
