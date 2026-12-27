extends RefCounted
const Settings := preload("res://modules/core/settings.gd")
var path: String
var remaining := 0.0
var recovered := false
var previous := {}
var pending := false
var next_sample := 0.0
var changes: Array = []
var previous_targets: Array = []
var last_crash: Array = []
var tracking := false
var foreground_active := true
var rebuilding := false
var transition := 0
var frames := 0

func read_events(suffix: String) -> Array:
	if FileAccess.file_exists(path+suffix):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path+suffix))
		if data is Array:
			return data
	return []

func trace(phase: String, current: Dictionary, target: Dictionary={}) -> void:
	changes.append({"id":transition,"ms":Time.get_ticks_msec(),"phase":phase,"current":current,"target":target})
	if changes.size()>16:
		changes.pop_front()
	save_note(path+".targets",changes)

func frame(view: Viewport, world: Node) -> void:
	if rebuilding or frames>=120 or not world:
		return
	frames += 1
	if frames not in [1,2,30,120]:
		return
	var current := VDRenderTarget.snapshot(view)
	current.merge(lighting(world))
	current.frame = frames
	trace("before_world_draw" if frames==1 else "trial_frame",current)
	if frames==1 and DisplayServer.get_name()!="headless":
		if RenderingServer.frame_post_draw.is_connected(drawn):
			RenderingServer.frame_post_draw.disconnect(drawn)
		RenderingServer.frame_post_draw.connect(drawn.bind(view,transition),CONNECT_ONE_SHOT)

func drawn(view: Viewport, id: int) -> void:
	if id==transition and is_instance_valid(view):
		trace("world_drawn",VDRenderTarget.snapshot(view))

func lighting(world: Node) -> Dictionary:
	return {"sun_visible":world.sun.is_visible_in_tree(),"energy":world.sun.light_energy,
		"glow":world.sky.glow_enabled,"adjustment":world.sky.adjustment_enabled,
		"post":VDRenderTarget.needs_post(world.sky),"shadows":world.sun.shadow_enabled}

func report(settings: Settings, world: Node) -> Dictionary:
	return {"current":snapshot(settings,"menu",world),"previous_failure":previous,
		"target_changes":changes,"previous_targets":previous_targets,"last_crash_session":last_crash}

func foreground(active: bool, settings: Settings) -> void:
	if active and not tracking:
		return
	foreground_active = active
	if active:
		save_note(path+".active",snapshot(settings,"foreground"))
		if pending:
			save_note(path+".pending",snapshot(settings,"resumed"))
	else:
		for suffix in [".active",".pending"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	trace("resume" if active else "pause",{"remaining":remaining})

func _init(prefix: String="user://render") -> void:
	path = prefix

func snapshot(settings: Settings, phase: String, world: Node=null) -> Dictionary:
	var info := {"phase":phase,"version":ProjectSettings.get_setting("application/config/version"),
		"os":OS.get_name(),"renderer":RenderingServer.get_current_rendering_method(),
		"driver":RenderingServer.get_current_rendering_driver_name(),"gpu":RenderingServer.get_video_adapter_name(),
		"gpu_vendor":RenderingServer.get_video_adapter_vendor(),"api":RenderingServer.get_video_adapter_api_version(),
		"preset":settings.LEVELS[settings.quality],"budget":settings.LEVELS[settings.budget()],
		"selected_preset":settings.LEVELS[settings.selected_quality()],
		"applied_preset":"unloaded","safe_reason":settings.safe_reason,
		"pending_restart":settings.restart_quality>=0,"pending_apply":settings.staged(),"rebuilding":rebuilding,
		"selected_scale":settings.profile_scale(settings.selected_quality()),
		"target_scale":settings.target_scale(),"scale_mode":"recovery_native" if settings.safe_target else "preset",
		"selected_models":settings.preview_models() if settings.staged() else (settings.restore_detail if settings.safe_target else settings.detailed),
		"trial":pending,
		"models":settings.detailed,"weather":settings.weather,"fps":Engine.get_frames_per_second(),
		"godot_bytes":OS.get_static_memory_usage(),"peak_bytes":OS.get_static_memory_peak_usage(),
		"vram_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"textures_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		"buffers_bytes":Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED),
		"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"triangles":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
	info.merge({"ms":Time.get_ticks_msec(),"id":transition,"safe":settings.safe_target,"restart":settings.restart_quality})
	if world:
		info.merge(lighting(world))
		info.target = VDRenderTarget.snapshot(world.get_viewport())
		info.applied_preset = settings.LEVELS[world.detail_tier]
		info.budget = settings.LEVELS[world.preset]
		info.actual_models = world.terrain.detailed
		info.models_mode = "detailed" if info.actual_models else ("recovery" if world.safe_day else "simple")
		info.scale_matches = is_equal_approx(info.target.scale,info.target_scale)
		info.budget_capped = world.detail_tier>world.preset
		info.plant_instances = 0
		info.shadow_distance = world.sun.directional_shadow_max_distance
		info.camera_far = world.camera.far
		info.faded_trees = world.masked.size()
		if world.climate:
			var policy: Dictionary = world.climate.atmosphere.preset
			info.mesh_lod = policy.lod
			info.shadow_atlas = policy.shadow
			info.grass_fade = world.terrain.grass_distance()
			info.water_detail = policy.water
			info.terrain_detail = world.climate.texture_strength
			info.grass_density = world.terrain.TUFTS[world.detail_tier]
			for cell: Node in world.chunks.values():
				if cell.has_meta("plants"):
					var plants := cell.get_meta("plants") as VLScatter
					if is_instance_valid(plants):
						info.plant_instances += plants.instance_count()
			info.fog_enabled = world.sky.fog_enabled
		info.merge({"style":world.active_style(),"light_budget":world.light_budget(),"indoor":world.indoor,
			"active_lights":world.local_lights.filter(func(lamp: Variant) -> bool: return is_instance_valid(lamp) and lamp.visible).size(),
			"chunks":world.chunks.size(),"models_loaded":world.models.size(),"lights":world.local_lights.size(),
			"actors":world.wildlife.actors.size(),"viewport":str(world.get_viewport().get_visible_rect().size),
			"msaa":world.get_viewport().msaa_3d,"scale":world.get_viewport().scaling_3d_scale,
			"shadows":world.sun.shadow_enabled,"materials_cached":VLMaterials._cache.size()})
	return info

func save_note(file_name: String, data: Variant) -> bool:
	var f := FileAccess.open(file_name+".tmp",FileAccess.WRITE)
	if not f:
		return false
	var ok := f.store_string(JSON.stringify(data))
	f.flush()
	ok = ok and f.get_error()==OK
	f.close()
	return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(file_name+".tmp"),ProjectSettings.globalize_path(file_name))==OK

func boot(settings: Settings, config: String=Settings.PATH) -> void:
	if FileAccess.file_exists(path+".failed"):
		var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(path+".failed"))
		if report is Dictionary:
			previous = report
	previous_targets = read_events(".targets")
	last_crash = read_events(".crash")
	var marker := path+".pending" if FileAccess.file_exists(path+".pending") else path+".active"
	if not FileAccess.file_exists(marker):
		if settings.restart_quality>=0:
			var level := settings.restart_quality
			settings.restart_quality = -1
			# Consume exactly once, even if the process dies before the first frame.
			if settings.write(config)==OK:
				settings.activate(level)
				# Consume an explicit preset selection queued by dev.8.
				settings.detailed = true
				if begin(settings) and settings.write(config)==OK:
					return
				settings.read(config)
		return
	var last: Variant = JSON.parse_string(FileAccess.get_file_as_string(marker))
	last_crash = previous_targets
	save_note(path+".crash",last_crash)
	previous = last if last is Dictionary else {}
	save_note(path+".failed",previous)
	recovered = true
	settings.protect("trial" if marker.ends_with(".pending") else "interrupted")
	if settings.write(config)==OK:
		finish()
		if FileAccess.file_exists(path+".active"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".active"))

func signature(settings: Settings) -> String:
	return "%s|%d|%s|%d"%[ProjectSettings.get_setting("application/config/version"),settings.quality,settings.detailed,settings.weather]

func validated(settings: Settings) -> bool:
	return FileAccess.file_exists(path+".ok") and FileAccess.get_file_as_string(path+".ok")==signature(settings)

func begin(settings: Settings) -> bool:
	transition += 1
	frames = 0
	pending = save_note(path+".pending",snapshot(settings,"applying"))
	remaining = 15
	next_sample = 2
	return pending

func tick(dt: float, settings: Settings, world: Node) -> void:
	if not pending or not foreground_active:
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
