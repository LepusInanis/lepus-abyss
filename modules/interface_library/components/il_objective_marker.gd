class_name ILObjectiveMarker
extends Control
## Screen-space marker of a world objective (quest target, camp, ore vein, lost item).
##
##   var m := ILObjectiveMarker.new()
##   hud_layer.add_child(m)                       # a full-screen Control/CanvasLayer of the HUD
##   m.track(chest_node)                          # or m.world_position = Vector3(...)
##   m.text = "Сундук"; m.icon_id = &"piece_chest"
##
## On screen it floats above the point with the distance; off screen (or behind the camera)
## it sticks to the screen edge and points towards the target. Within `hide_closer_than`
## metres it fades out, so it never covers the object the player already stands at.

@export var text := ""
@export var icon_id: StringName = &"action_quest"
@export var color := ILStyle.GOLD
@export var world_position := Vector3.ZERO
@export var height_offset := 1.6       ## metres above the point
@export var hide_closer_than := 2.5
@export var edge_margin := 36.0

var target: Node3D
var from: Node3D                       ## the hero: distance is measured on the ground from it
var _icon: Texture2D
var _screen := Vector2.ZERO
var _on_screen := true
var _dir := Vector2.UP
var _dist := 0.0
var _alpha := 1.0
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icon = ILIcons.get_icon(icon_id)


func track(node: Node3D) -> void:
	target = node


func set_icon(id: StringName) -> void:
	icon_id = id
	_icon = ILIcons.get_icon(id)


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var wp := (target.global_position if is_instance_valid(target) else world_position) + Vector3.UP * height_offset
	var from_p := from.global_position if is_instance_valid(from) else cam.global_position
	_dist = Vector2(wp.x - from_p.x, wp.z - from_p.z).length() if is_instance_valid(from) else from_p.distance_to(wp)
	var vr := get_viewport_rect().size
	var m := ILStyle.px(edge_margin)
	var behind := cam.is_position_behind(wp)
	var p := cam.unproject_position(wp)
	if behind:
		p = vr - p
	var inside := not behind and p.x >= m and p.y >= m and p.x <= vr.x - m and p.y <= vr.y - m
	_on_screen = inside
	if inside:
		_screen = p
	else:
		var c := vr * 0.5
		var d := (p - c)
		if d.length() < 0.001:
			d = Vector2.DOWN
		_dir = d.normalized()
		var sx := (c.x - m) / maxf(absf(_dir.x), 0.0001)
		var sy := (c.y - m) / maxf(absf(_dir.y), 0.0001)
		_screen = c + _dir * minf(sx, sy)
	var want := 0.0 if _dist < hide_closer_than else 1.0
	_alpha = move_toward(_alpha, want, delta * 3.0)
	queue_redraw()


func _draw() -> void:
	if _alpha <= 0.01:
		return
	var a := _alpha
	var p := _screen - global_position
	var s := ILStyle.px(18)
	if _on_screen:
		p.y += sin(_t * 3.0) * ILStyle.px(3)
		# stem + diamond
		draw_line(p + Vector2(0, s * 1.1), p + Vector2(0, s * 1.9), Color(color, 0.6 * a), ILStyle.px(2), true)
	else:
		# arrow on the edge
		var tip := p + _dir * s * 1.6
		var side := Vector2(-_dir.y, _dir.x) * s * 0.55
		var base := p + _dir * s * 0.9
		draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), Color(color, a))
	var d := PackedVector2Array([p + Vector2(0, -s * 1.15), p + Vector2(s * 1.15, 0), p + Vector2(0, s * 1.15), p + Vector2(-s * 1.15, 0)])
	draw_colored_polygon(d, Color(ILStyle.INK, 0.9 * a))
	var d2 := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)])
	draw_colored_polygon(d2, Color(ILStyle.BG, 0.95 * a))
	draw_polyline(PackedVector2Array([d2[0], d2[1], d2[2], d2[3], d2[0]]), Color(color, a), ILStyle.px(2), true)
	if _icon:
		var isz := s * 1.25
		draw_texture_rect(_icon, Rect2(p - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false, Color(1, 1, 1, a))
	var font := get_theme_default_font()
	var fs := ILStyle.ipx(ILStyle.FONT_SMALL)
	var lines: Array[String] = []
	if text != "":
		lines.append(text)
	lines.append("%d м" % roundi(_dist))
	# labels above the marker on screen, towards the screen centre on the edge
	var anchor := p + Vector2(0, -s * 1.4) if _on_screen else p - _dir * s * 2.0
	var up := _on_screen or _dir.y > 0.0
	var y := anchor.y if up else anchor.y + fs
	for i in lines.size():
		var t: String = lines[lines.size() - 1 - i] if up else lines[i]
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := Vector2(clampf(anchor.x - tw * 0.5, 4.0, size.x - tw - 4.0), y)
		var is_dist := t.ends_with(" м") and t == lines[lines.size() - 1]
		draw_string_outline(font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.ipx(4), Color(ILStyle.INK, a))
		draw_string(font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ILStyle.TEXT_DIM if is_dist else ILStyle.TEXT, a))
		y += -(fs + ILStyle.px(2)) if up else (fs + ILStyle.px(2))
