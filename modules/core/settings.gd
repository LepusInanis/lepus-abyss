extends RefCounted

const LEVELS := ["Low", "Medium", "High", "Ultra"]
const CAPS := [30, 45, 60, 90, 120]
const PATH := "user://graphics.cfg"
var style_mode := 0
var views := [Vector3(0,39.5212,10.5),Vector3(0,39.5212,9)]
var sensitivity := 1
var volume := 4
var mix := {"music":3,"world":3,"fx":4,"ui":3}
var hud_size := 1
var lefty := false
var layout := VDHudLayout.defaults()
var contrast := false
var detailed := true
var weather := 0
var quality: int = 1
var restart_quality := -1
var safe_target := false

func choose_quality(mobile: bool = OS.has_feature("android")) -> void:
	if not mobile:
		quality = (quality+1)%LEVELS.size()
		safe_target = false
		return
	restart_quality = ((quality if restart_quality<0 else restart_quality)+1)%LEVELS.size()
	if restart_quality==quality and not safe_target:
		restart_quality = -1

func quality_label() -> String:
	if restart_quality>=0:
		return LEVELS[restart_quality]+" · после перезапуска"
	return LEVELS[quality]
var cap: int = 30

func read(path: String = PATH) -> void:
	var file := ConfigFile.new()
	if file.load(path) == OK:
		var art: Variant = file.get_value("video","style",0)
		style_mode = clampi(art,0,2) if art is int else 0
		for index in 2:
			var view: Variant = file.get_value("camera",str(index),views[index])
			if view is Vector3 and view.is_finite() and absf(view.x)<=180 and view.y>=26 and view.y<=58 and view.z>=7 and view.z<=16:
				views[index] = view
		var gain: Variant = file.get_value("input","stick",1)
		sensitivity = clampi(gain,0,2) if gain is int else 1
		var audio: Variant = file.get_value("audio","volume",4)
		volume = clampi(audio,0,4) if audio is int else 4
		for channel: String in mix:
			var amount: Variant = file.get_value("audio",channel,mix[channel])
			if amount is int:
				mix[channel] = clampi(amount,0,4)
		var scale: Variant = file.get_value("ui","size",1)
		hud_size = clampi(scale,0,2) if scale is int else 1
		layout = VDHudLayout.normalize(file.get_value("ui","layout",{}))
		lefty = file.get_value("ui","left",false)==true
		contrast = file.get_value("ui","contrast",false)==true
		var library: Variant = file.get_value("video", "library", true)
		detailed = library if library is bool else true
		var sky: Variant = file.get_value("video", "weather", 0)
		weather = clampi(sky,0,4) if sky is int else 0
		var request: Variant = file.get_value("video","restart",-1)
		restart_quality = request if request is int and request>=0 and request<4 else -1
		safe_target = file.get_value("video","safe",false)==true
		var preset: Variant = file.get_value("video", "level", 1)
		var fps: Variant = file.get_value("video", "fps", 30)
		quality = clampi(preset, 0, LEVELS.size() - 1) if preset is int else 1
		cap = fps if fps is int and fps in CAPS else 30

func budget(mobile: bool=OS.has_feature("android")) -> int:
	# Avoid the unverified Ultra lighting and particle budget on Android.
	return mini(quality,2) if mobile else quality

func apply_audio() -> void:
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.01,volume/4.0)))

func apply(view: Viewport, trace: Callable=Callable(), mobile: bool=OS.has_feature("android")) -> void:
	apply_audio()
	Engine.max_fps = cap
	var scale: float = [0.62,0.76,0.90,1.0][quality] if mobile else [0.65,0.8,1.0,1.0][quality]
	var samples: int = 0 if mobile or safe_target else [0,0,2,4][quality]
	# The camera and its environment may not exist yet. Assume a post pass.
	VDRenderTarget.apply(view,1.0 if safe_target else scale,samples,true,VDRenderTarget.guarded(mobile),trace)

func write(path: String = PATH) -> Error:
	var file := ConfigFile.new()
	file.set_value("video","style",style_mode)
	for index in 2:
		file.set_value("camera",str(index),views[index])
	file.set_value("input","stick",sensitivity)
	file.set_value("audio","volume",volume)
	for channel: String in mix:
		file.set_value("audio",channel,mix[channel])
	file.set_value("ui","size",hud_size)
	file.set_value("ui","left",lefty)
	file.set_value("ui","layout",VDHudLayout.normalize(layout))
	file.set_value("ui","contrast",contrast)
	file.set_value("video","library",detailed)
	file.set_value("video","weather",weather)
	file.set_value("video", "level", quality)
	file.set_value("video", "fps", cap)
	file.set_value("video","safe",safe_target)
	file.set_value("video","restart",restart_quality)
	var error := file.save(path+".tmp")
	if error!=OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
