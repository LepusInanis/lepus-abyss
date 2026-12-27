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
# Legacy cold-start request, consumed once by RenderGuard. UI edits below
# stay in memory until Apply, including when a mixer or HUD edit is saved.
var restart_quality := -1
var staged_quality := -1
var staged_models := -1
var staged_weather := -1
var safe_target := false
var safe_reason := ""
var cap: int = 30
# The temporary safe scene must not silently become a permanent preference.
var preferred_quality := -1
var restore_detail := true
var restore_weather := 0
var restore_cap := 30
const SCALES := [0.62,0.76,0.90,1.0]
const DESKTOP_SCALES := [0.65,0.8,1.0,1.0]

static func mobile_target() -> bool:
	return OS.has_feature("android") or VDQuality.simulate_mobile

func selected_quality() -> int:
	if staged_quality>=0:
		return staged_quality
	if restart_quality>=0:
		return restart_quality
	return preferred_quality if safe_target and preferred_quality>=0 else quality

func protect(reason: String) -> void:
	if not safe_target:
		preferred_quality = selected_quality()
		restore_detail = detailed
		restore_weather = weather
		restore_cap = cap
	safe_target = true
	safe_reason = reason
	restart_quality = -1
	quality = 0
	detailed = false
	weather = 1
	cap = 30

func activate(level: int) -> void:
	if safe_target:
		detailed = restore_detail
		weather = restore_weather
		if cap==30:
			cap = restore_cap
	quality = level
	safe_target = false
	safe_reason = ""
	preferred_quality = -1
	restart_quality = -1

func choose_quality(mobile: bool = mobile_target()) -> void:
	if not mobile:
		activate((quality+1)%LEVELS.size())
		return
	restart_quality = ((quality if restart_quality<0 else restart_quality)+1)%LEVELS.size()
	if restart_quality==quality and not safe_target:
		restart_quality = -1

func staged() -> bool:
	return staged_quality>=0 or staged_models>=0 or staged_weather>=0

func stage_profile(restore: bool=false) -> void:
	# A named profile includes its full scene. Old protected profiles could
	# retain library=false even after selecting Ultra. Simple models remain
	# available as an explicit override after choosing a preset.
	if restore:
		staged_quality = maxi(0,preferred_quality)
	else:
		staged_quality = ((quality if staged_quality<0 else staged_quality)+1)%LEVELS.size()
	staged_models = 1

func preview_models() -> bool:
	return bool(staged_models) if staged_models>=0 else detailed

func preview_weather() -> int:
	if staged_weather>=0:
		return staged_weather
	return restore_weather if safe_target and staged_quality>=0 else weather

func commit_profile() -> void:
	if staged_quality>=0:
		activate(staged_quality)
	if staged_models>=0:
		detailed = bool(staged_models)
	if staged_weather>=0:
		weather = staged_weather
	clear_stage()

func clear_stage() -> void:
	staged_quality = -1
	staged_models = -1
	staged_weather = -1

func profile_scale(level: int, mobile: bool=mobile_target()) -> float:
	return SCALES[level] if mobile else DESKTOP_SCALES[level]

func target_scale(mobile: bool=mobile_target()) -> float:
	# Native pixels in recovery deliberately avoid the GLES intermediate target.
	return 1.0 if safe_target else profile_scale(quality,mobile)

func quality_label() -> String:
	if staged_quality>=0 or restart_quality>=0:
		return LEVELS[quality]+" → "+LEVELS[selected_quality()]
	return LEVELS[quality]

func safe_label() -> String:
	match safe_reason:
		"storage": return "Безопасный Low · ошибка записи защиты"
		"trial": return "Безопасный Low · прервана проверка графики"
		_: return "Безопасный Low · прошлый сеанс прерван"

func graphics_note() -> String:
	if staged():
		var level := staged_quality if staged_quality>=0 else quality
		var prefix := safe_label() if safe_target else "Применить без перезапуска · короткая пауза"
		return "%s\nПосле применения · %s · %d%% · %s модели"%[prefix,LEVELS[level],
			roundi(profile_scale(level)*100),"детальные" if preview_models() else "простые"]
	if safe_target:
		return safe_label()+"\n100% без масштабирования · выберите графику и нажмите «Применить»"
	if restart_quality>=0:
		return "Сейчас "+LEVELS[quality]+". Отложенный профиль · "+LEVELS[restart_quality]
	if not detailed:
		return "Включены простые модели. Выбор пресета вернёт детальные модели."
	if quality==3 and mobile_target():
		return "Ultra · детальная растительность, масштаб 100%. Свет и эффекты ограничены High."
	return "Профиль %s · масштаб 3D %d%% · изменения без перезапуска"%[LEVELS[quality],roundi(target_scale()*100)]

func read(path: String = PATH) -> void:
	clear_stage()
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
		safe_reason = ""
		preferred_quality = -1
		if safe_target:
			# dev.7 did not store the pre-crash profile. A deliberate quality
			# choice can re-enable detailed models even for a legacy recovery.
			var why: Variant = file.get_value("video","safe_reason","interrupted")
			safe_reason = why if why is String and why in ["trial","interrupted","storage"] else "interrupted"
			var requested: Variant = file.get_value("video","preferred",quality)
			preferred_quality = clampi(requested,0,3) if requested is int else 0
			restore_detail = file.get_value("video","restore_detail",true)!=false
			var previous_weather: Variant = file.get_value("video","restore_weather",0)
			restore_weather = clampi(previous_weather,0,4) if previous_weather is int else 0
			var previous_cap: Variant = file.get_value("video","restore_cap",30)
			restore_cap = previous_cap if previous_cap is int and previous_cap in CAPS else 30
			quality = 0
			detailed = false
			weather = 1

func budget(mobile: bool=mobile_target()) -> int:
	# Avoid the unverified Ultra lighting and particle budget on Android.
	return mini(quality,2) if mobile else quality

func apply_audio() -> void:
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.01,volume/4.0)))

func apply(view: Viewport, trace: Callable=Callable(), mobile: bool=mobile_target()) -> void:
	apply_audio()
	Engine.max_fps = cap
	var scale := target_scale(mobile)
	var samples: int = 0 if mobile or safe_target else [0,0,2,4][quality]
	# The camera and its environment may not exist yet. Assume a post pass.
	VDRenderTarget.apply(view,scale,samples,true,VDRenderTarget.guarded(mobile),trace)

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
	if safe_target:
		file.set_value("video","safe_reason",safe_reason)
		file.set_value("video","preferred",preferred_quality)
		file.set_value("video","restore_detail",restore_detail)
		file.set_value("video","restore_weather",restore_weather)
		file.set_value("video","restore_cap",restore_cap)
	file.set_value("video","restart",restart_quality)
	var error := file.save(path+".tmp")
	if error!=OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
