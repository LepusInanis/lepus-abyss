extends SceneTree
## Compare G01 and G01.2 with the same desktop Compatibility context and mobile caps.
## No warm-up cover here. The panel / cold boot are measured separately.
const CASES := {
	"preset": {}, "no_shadows": {"sun_shadow": false}, "no_msaa": {"msaa": 0},
	"glow": {"glow": true}, "grade": {}, "moon_zero": {"sun": false}
}
const PATH := [1.0, 0.75, 0.5, 0.75, 1.0, 0.75, 1.0]
var file: FileAccess
var loc: VDLocation
var sun: DirectionalLight3D
var count := 0

func _initialize() -> void:
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if out == "" or DisplayServer.get_name() == "headless" or OS.has_feature("mobile"):
		quit(2)
		return
	file = FileAccess.open(out, FileAccess.WRITE)
	file.store_line("quality,style,time,case,step,scale,width,height,estimated_w,estimated_h,msaa_enum,shadows,glow,grade,energy,before_MiB,first_MiB,last_MiB,texture_MiB,buffer_MiB,transition_ms,median_ms,draw")
	await process_frame
	VDQuality.simulate_mobile = true
	loc = VDLocation.new()
	loc.style = &"B"
	loc.quality = VDQuality.LOW
	root.add_child(loc)
	sun = loc.sun
	var camera := VDCamera.new()
	root.add_child(camera)
	for q in 4:
		VDQuality.overrides = {}
		loc.configure(&"B", true, q, &"night")
		camera.target = loc.hero
		camera.distance = 21.0
		camera.snap()
		for i in 5:
			await process_frame
		for style in [&"B", &"C"]:
			for tod in [&"day", &"evening", &"night"]:
				for key: String in CASES:
					if tod != &"night" and key != "preset":
						continue
					for i in PATH.size():
						await _sample(style, tod, key, i)
			file.flush()
			print("rows ", count)
	file.close()
	quit(0 if count == 448 else 1)

func _sample(style: StringName, tod: StringName, key: String, i: int) -> void:
	var scale: float = PATH[i]
	var before := _video()
	var start := Time.get_ticks_usec()
	loc.env.adjustment_enabled = key == "grade"
	VDQuality.overrides = CASES[key].merged({"scale": scale})
	loc.configure(style, tod == &"night", loc.quality, tod)
	await process_frame
	var first := _video()
	var elapsed := (Time.get_ticks_usec() - start) / 1000.0
	var frames := []
	for j in 5:
		var tick := Time.get_ticks_usec()
		await process_frame
		frames.append((Time.get_ticks_usec() - tick) / 1000.0)
	frames.sort()
	assert(sun == loc.sun and sun.visible and is_equal_approx(scale, root.scaling_3d_scale))
	var size := root.size
	var row := [VDQuality.NAMES[loc.quality], style, tod, key, i, scale, size.x, size.y,
		int(size.x * scale), int(size.y * scale), root.msaa_3d, int(sun.shadow_enabled),
		int(loc.env.glow_enabled), int(loc.env.adjustment_enabled), sun.light_energy,
		before, first, _video(), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, elapsed, frames[2],
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
	file.store_csv_line(PackedStringArray(row))
	count += 1

func _video() -> float:
	return Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
