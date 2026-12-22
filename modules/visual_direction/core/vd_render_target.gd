class_name VDRenderTarget
extends RefCounted
## Standalone Game Core adapter. 4.7.2 GLES3 can repeatedly allocate MSAA FBOs
## on the Android EXT_multisampled_render_to_texture + intermediate target path.
## Keep this rule at the target boundary, including auxiliary/warm-up viewports.
const MSAA := {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}


static func guarded(mobile: bool) -> bool:
	return mobile and RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func needs_post(env: Environment, include_glow := true) -> bool:
	return env != null and ((include_glow and env.glow_enabled) or env.adjustment_enabled or env.ssao_enabled or
		(env.background_mode == Environment.BG_CANVAS and env.tonemap_mode != Environment.TONE_MAPPER_LINEAR))


static func samples(requested: int, scale: float, post: bool, protect: bool) -> int:
	if protect and (not is_equal_approx(scale, 1.0) or post):
		return 0
	return requested


static func snapshot(view: Viewport) -> Dictionary:
	# Preview uses canvas_items stretch. The window (not the logical HUD)
	# supplies the target pixels. SubViewports have their own physical size.
	var size := (view as Window).size if view is Window else (view as SubViewport).size
	var scale := view.scaling_3d_scale
	return {"viewport": "main" if view is Window else "sub", "target_px": [size.x, size.y],
		"internal_px_est": [maxi(1, int(size.x * scale)), maxi(1, int(size.y * scale))],
		"scale": scale, "msaa_enum": view.msaa_3d, "disable_3d": view.disable_3d,
		"video_bytes": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		"buffer_bytes": int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)),
		"texture_bytes": int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))}


static func apply(view: Viewport, scale: float, requested: int, post: bool, protect: bool,
		trace: Callable = Callable()) -> void:
	var effective := samples(requested, scale, post, protect)
	var target := {"scale": scale, "requested_samples": requested, "samples": effective,
		"post_effects": post, "intermediate": post or not is_equal_approx(scale, 1.0), "guard": protect}
	# Drop MSAA before leaving native size. Restore only after returning to it.
	if effective == 0 and view.msaa_3d != Viewport.MSAA_DISABLED:
		_set_samples(view, target, trace)
	if not is_equal_approx(view.scaling_3d_scale, scale):
		if trace.is_valid():
			trace.call("before_scale", snapshot(view), target)
		view.scaling_3d_scale = scale
		if trace.is_valid():
			trace.call("scale_set", snapshot(view), target)
	if view.msaa_3d != MSAA[effective]:
		_set_samples(view, target, trace)


static func _set_samples(view: Viewport, target: Dictionary, trace: Callable) -> void:
	if trace.is_valid():
		trace.call("before_msaa", snapshot(view), target)
	view.msaa_3d = MSAA[target.samples]
	if trace.is_valid():
		trace.call("msaa_set", snapshot(view), target)
