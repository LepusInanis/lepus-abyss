extends RefCounted

const LEVELS := ["Low", "Medium", "High", "Ultra"]
const CAPS := [30, 45, 60, 90, 120]
const PATH := "user://graphics.cfg"
var detailed := true
var weather := 0
var quality: int = 1
var cap: int = 30

func read(path: String = PATH) -> void:
	var file := ConfigFile.new()
	if file.load(path) == OK:
		var library: Variant = file.get_value("video", "library", true)
		detailed = library if library is bool else true
		var sky: Variant = file.get_value("video", "weather", 0)
		weather = clampi(sky,0,4) if sky is int else 0
		var preset: Variant = file.get_value("video", "level", 1)
		var fps: Variant = file.get_value("video", "fps", 30)
		quality = clampi(preset, 0, LEVELS.size() - 1) if preset is int else 1
		cap = fps if fps is int and fps in CAPS else 30

func apply(view: Viewport) -> void:
	Engine.max_fps = cap
	view.scaling_3d_scale = [0.65, 0.83, 1.0, 1.0][quality]
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED,
		Viewport.MSAA_2X, Viewport.MSAA_4X][quality]

func write(path: String = PATH) -> Error:
	var file := ConfigFile.new()
	file.set_value("video","library",detailed)
	file.set_value("video","weather",weather)
	file.set_value("video", "level", quality)
	file.set_value("video", "fps", cap)
	return file.save(path)
