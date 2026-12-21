extends RefCounted
const Settings := preload("res://modules/core/settings.gd")
var path: String
var remaining := 0.0
var recovered := false
var previous := {}
var pending := false
var next_sample := 0.0

func _init(prefix: String="user://render") -> void:
	path = prefix

func snapshot(settings: Settings, phase: String, world: Node=null) -> Dictionary:
	var info := {"phase":phase,"version":ProjectSettings.get_setting("application/config/version"),
		"os":OS.get_name(),"renderer":RenderingServer.get_current_rendering_method(),
		"driver":RenderingServer.get_current_rendering_driver_name(),"gpu":RenderingServer.get_video_adapter_name(),
		"preset":settings.LEVELS[settings.quality],"budget":settings.LEVELS[settings.budget()],
		"models":settings.detailed,"weather":settings.weather,"fps":Engine.get_frames_per_second(),
		"godot_bytes":OS.get_static_memory_usage(),"peak_bytes":OS.get_static_memory_peak_usage(),
		"vram_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"textures_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		"buffers_bytes":Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED),
		"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"triangles":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
	if world:
		info.merge({"style":world.active_style(),"light_budget":world.light_budget(),"indoor":world.indoor,
			"active_lights":world.local_lights.filter(func(lamp: Variant) -> bool: return is_instance_valid(lamp) and lamp.visible).size(),
			"chunks":world.chunks.size(),"models_loaded":world.models.size(),"lights":world.local_lights.size(),
			"actors":world.wildlife.actors.size(),"viewport":str(world.get_viewport().get_visible_rect().size),
			"msaa":world.get_viewport().msaa_3d,"scale":world.get_viewport().scaling_3d_scale,
			"shadows":world.sun.shadow_enabled,"materials_cached":VLMaterials._cache.size()})
	return info

func save_note(file_name: String, data: Dictionary) -> bool:
	var f := FileAccess.open(file_name,FileAccess.WRITE)
	if not f:
		return false
	var ok := f.store_string(JSON.stringify(data))
	f.flush()
	return ok and f.get_error()==OK

func boot(settings: Settings, config: String=Settings.PATH) -> void:
	if FileAccess.file_exists(path+".failed"):
		var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(path+".failed"))
		if report is Dictionary:
			previous = report
	if not FileAccess.file_exists(path+".pending"):
		return
	var last: Variant = JSON.parse_string(FileAccess.get_file_as_string(path+".pending"))
	previous = last if last is Dictionary else {}
	save_note(path+".failed",previous)
	recovered = true
	settings.quality = 0
	settings.detailed = false
	settings.weather = 1
	settings.cap = 30
	if settings.write(config)==OK:
		finish()

func signature(settings: Settings) -> String:
	return "%s|%d|%s|%d"%[ProjectSettings.get_setting("application/config/version"),settings.quality,settings.detailed,settings.weather]

func validated(settings: Settings) -> bool:
	return FileAccess.file_exists(path+".ok") and FileAccess.get_file_as_string(path+".ok")==signature(settings)

func begin(settings: Settings) -> bool:
	pending = save_note(path+".pending",snapshot(settings,"applying"))
	remaining = 15
	next_sample = 2
	return pending

func tick(dt: float, settings: Settings, world: Node) -> void:
	if not pending:
		return
	remaining -= minf(dt,0.1)
	next_sample -= dt
	if remaining<=0:
		var stamp := FileAccess.open(path+".ok",FileAccess.WRITE)
		if stamp:
			stamp.store_string(signature(settings))
			stamp.close()
		finish()
	elif next_sample<=0:
		save_note(path+".pending",snapshot(settings,"trial",world))
		next_sample = 4

func finish() -> void:
	pending = false
	if FileAccess.file_exists(path+".pending"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".pending"))
