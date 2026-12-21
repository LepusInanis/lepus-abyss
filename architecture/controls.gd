extends CanvasLayer
## Landscape UI. Mouse emulation handles buttons, touch IDs own the stick and orbit.
const INK := Color("112331f2")
const GOLD := Color("f8cc84")
const PALE := Color("fff4d8")
var app
var root := Control.new()
var dialog := PanelContainer.new()
var reading := TextEdit.new()
var stick := Panel.new()
var nub := Panel.new()
var title := Label.new()
var status := Label.new()
var buttons := {}
var movement := Vector2.ZERO
var drive := -1
var orbit := -1
var previous := false
var help := Label.new()
var bar := HBoxContainer.new()
var selector := HBoxContainer.new()
var row := HBoxContainer.new()
var saved := false
var sanctuary := Label.new()
var exit_label := Label.new()
var stair_badge := Label.new()
var station_badge := Label.new()
var stripe := Line2D.new()
var chevron := Polygon2D.new()
const MINT := Color("87f3cd")
const AMBER := Color("ffd580")


func style(color: Color, radius: int = 12, line := Color("bca36c99")) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = color
	skin.set_corner_radius_all(radius)
	skin.border_color = line
	skin.set_border_width_all(1)
	skin.content_margin_left = 12
	skin.content_margin_right = 12
	return skin


func button(parent: Control, key: String, caption: String, width: float, action: Callable):
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(width, 58)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", PALE)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_stylebox_override("normal", style(INK))
	b.add_theme_stylebox_override("hover", style(Color("213a49")))
	b.add_theme_stylebox_override("pressed", style(Color("407478")))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	buttons[key] = b


func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for parent in [bar, selector, row]:
		root.add_child(parent)
		parent.add_theme_constant_override("separation", 8)
		parent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	setup_sanctuary()
	button(bar, "style", "B · Фэнтези", 162, toggle_style)
	button(bar, "time", "Вечер", 110, cycle_time)
	button(bar, "quality", "MEDIUM", 127, cycle_quality)
	button(bar, "fps", "60 FPS  ≡", 144, show_log)
	button(bar, "gallery", "Все модели", 171, change_view)
	button(row, "minus", "−", 66, func(): magnify(1.18))
	button(row, "plus", "+", 66, func(): magnify(.85))
	button(row, "door", "К входу", 115, visit)
	button(row, "roof", "Интерьер", 141, roof)
	button(row, "lod", "LOD 0", 99, lod)
	button(row, "reset", "К фонтану", 144, home)
	button(row, "exit", "К выходу", 153, leave)
	buttons.exit.add_theme_stylebox_override("normal", style(AMBER, 12, PALE))
	buttons.exit.add_theme_color_override("font_color", INK)
	buttons.exit.add_theme_stylebox_override("hover", style(Color("226353"), 12, MINT))
	button(bar, "angle", "45°", 84, cycle_angle)
	setup_exit()
	for badge in [stair_badge, station_badge]:
		root.add_child(badge)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_size_override("font_size", 17)
		badge.add_theme_color_override("font_color", GOLD)
		badge.add_theme_stylebox_override("normal", style(INK, 10, GOLD))
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.size = Vector2(153, 38)
		badge.hide()
		root.move_child(badge, 0)
	button(selector, "prev", "‹", 76, func(): browse(-1))
	selector.add_child(title)
	title.custom_minimum_size = Vector2(397, 58)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", GOLD)
	title.add_theme_stylebox_override("normal", style(INK))
	button(selector, "next", "›", 76, func(): browse(1))
	for p in [stick, nub]:
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stick)
	stick.size = Vector2(174, 174)
	stick.add_theme_stylebox_override("panel", style(Color("14232e99"), 87, Color("ffe3aab0")))
	stick.add_child(nub)
	nub.size = Vector2(70, 70)
	nub.add_theme_stylebox_override("panel", style(Color("ffce80de"), 35))
	root.add_child(help)
	help.add_theme_stylebox_override("normal", style(INK))
	help.add_theme_color_override("font_color", GOLD)
	help.add_theme_font_size_override("font_size", 18)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help.size = Vector2(496, 50)
	setup_log()
	root.resized.connect(layout)
	layout()


func layout():
	var s := root.size
	var margin := Vector2(38, 20)
	if OS.get_name() == "Android":
		var safe := DisplayServer.get_display_safe_area()
		var physical := DisplayServer.window_get_size()
		if safe.size.x > 0 and physical.x > 0:
			var edge := maxi(safe.position.x, physical.x - safe.end.x)
			margin.x = maxf(margin.x, edge * s.x / physical.x + 12)
			margin.y = maxf(margin.y, safe.position.y * s.y / physical.y + 6)
	bar.position = Vector2((s.x - bar.get_combined_minimum_size().x) / 2, margin.y)
	stick.position = Vector2(margin.x + 42, s.y - 239)
	row.size = row.get_combined_minimum_size()
	row.position = Vector2(s.x - row.size.x - margin.x, s.y - 103)
	selector.position = Vector2((s.x - selector.get_combined_minimum_size().x) / 2, s.y - 101)
	help.position = Vector2((s.x - help.size.x) / 2, s.y - 95)
	if app.page != 0:
		row.position.y = s.y - 184
	dialog.size = Vector2(minf(s.x - 116, 1070), minf(s.y - 92, 558))
	dialog.position = (s - dialog.size) / 2
	nub.position = Vector2(52, 52) + movement * 55


func setup_log():
	root.add_child(dialog)
	dialog.add_theme_stylebox_override("panel", style(Color("0c1925fc"), 18))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	dialog.add_child(stack)
	var head := HBoxContainer.new()
	stack.add_child(head)
	head.add_theme_constant_override("separation", 9)
	button(head, "prevlog", "Прошлый сеанс", 195, toggle_session)
	button(head, "snapshot", "Снимок", 143, show_snapshot)
	button(head, "save", "Сохранить", 170, save_log)
	button(head, "copy", "Копировать", 170, copy_log)
	button(head, "close", "Закрыть", 155, close_log)
	stack.add_child(reading)
	reading.editable = false
	reading.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	reading.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reading.add_theme_font_size_override("font_size", 17)
	stack.add_child(status)
	status.custom_minimum_size.y = 55
	status.add_theme_color_override("font_color", GOLD)
	status.add_theme_font_size_override("font_size", 18)
	dialog.hide()


func show_snapshot():
	saved = true
	reading.text = app.logbook.tail("user://saved.csv")
	buttons.save.disabled = true
	status.text = "Сохранённый снимок. «Копировать» переносит последние 62 записи."


func show_log():
	cancel_input()
	previous = false
	dialog.show()
	layout.call_deferred()
	load_log()


func load_log():
	saved = false
	buttons.snapshot.visible = FileAccess.file_exists("user://saved.csv")
	buttons.save.disabled = false
	buttons.prevlog.text = "Текущий сеанс" if previous else "Прошлый сеанс"
	reading.text = app.logbook.report(previous)
	reading.scroll_vertical = reading.get_line_count()
	var d = app.logbook
	status.text = (
		"Автозапись 1 с  •  P95 %.1f мс  •  Пик %.1f мс  •  Последние 62 записи" % [d.p95, d.worst]
	)
	if previous:
		status.text = "Данные прошлого запуска. Скопируйте их до следующего перезапуска."
	if d.fault != "":
		status.text = d.fault


func toggle_session():
	previous = not previous
	load_log()


func save_log():
	var log_file := "user://saved.csv"
	if previous and not FileAccess.file_exists(app.logbook.LAST):
		status.text = "Нет предыдущего сеанса"
		return
	app.logbook.record(app, "save")
	var result := DirAccess.copy_absolute(
		ProjectSettings.globalize_path(app.logbook.LAST if previous else app.logbook.CURRENT),
		ProjectSettings.globalize_path(log_file)
	)
	load_log()
	status.text = (
		"Снимок сохранён в приложении. Нажмите «Снимок», чтобы открыть."
		if result == OK
		else "Ошибка сохранения"
	)
	buttons.snapshot.visible = FileAccess.file_exists(log_file)


func copy_log():
	if not previous and not saved:
		load_log()
	DisplayServer.clipboard_set(reading.text)
	status.text = "Скопировано. Вставьте текст в сообщение для отчёта."


func close_log():
	dialog.hide()
	app.reset_timer()


func refresh():
	var city: bool = app.page == 0
	stick.visible = city
	selector.visible = not city
	help.visible = city
	buttons.prev.visible = not city
	buttons.next.visible = not city
	buttons.lod.visible = not city
	buttons.roof.visible = not city and app.kits[0].inside != null
	buttons.door.visible = buttons.roof.visible
	var inside: bool = city and not app.walk.room.is_empty()
	buttons.angle.visible = city and app.walk.approach != ""
	buttons.angle.text = "%d°" % roundi(app.pitch)
	if not city and app.open and app.walk.plans[app.kits[0].id].floors.size() > 1:
		buttons.angle.visible = true
		buttons.angle.text = "Этаж %d" % (app.gallery_level + 1)
	# refresh() also runs after guide_exit() on an FPS sample. Keep a single
	# owner of marker visibility so a late refresh cannot reveal the door upstairs.
	var show_door: bool = inside and app.walk.level == 0
	stair_badge.visible = inside and app.walk.current.plan.has("stairs")
	if stair_badge.visible:
		stair_badge.text = "↑  На этаж 2" if show_door else "↓  Вниз · выход"
	if not inside:
		station_badge.hide()
	sanctuary.visible = city
	buttons.reset.visible = city and not inside
	buttons.exit.visible = inside
	exit_label.visible = show_door
	stripe.visible = show_door
	chevron.visible = show_door
	buttons.style.text = "C · Бездна" if app.abyss else "B · Фэнтези"
	var color := Color("c9a4ff") if app.abyss else GOLD
	buttons.style.add_theme_color_override("font_color", color)
	buttons.style.add_theme_stylebox_override(
		"normal", style(Color("31214cf5") if app.abyss else INK, 12, color)
	)
	buttons.time.text = app.TIMES_RU[int(app.target)]
	buttons.quality.text = app.LEVELS[app.quality]
	buttons.fps.text = ("%.0f FPS  ≡" % app.logbook.fps) if app.logbook.fps > 0 else "FPS  ≡"
	buttons.gallery.text = "В город" if not city else "27 моделей"
	buttons.roof.text = "Закрыть" if app.open else "Интерьер"
	buttons.lod.text = "LOD 1" if app.distant and not app.open else "LOD 0"
	title.text = "%02d / 27    %s" % [app.page, app.NAMES[app.ids[app.page]]]
	help.text = "Слева — шаг  •  Справа — поворот  •  FPS — журнал"
	if app.walk.approach != "":
		help.text = ("Внутри  ·  " if app.walk.room != "" else "Вход  ·  ") + app.NAMES[app.walk.approach]
	if inside:
		help.text = (
			"%s   ·   Этаж %d / %d"
			% [app.NAMES[app.walk.room], app.walk.level + 1, app.walk.current.plan.floors.size()]
		)
	if app.guard_message != "":
		help.text = app.guard_message
		buttons.quality.text = "LOW · защита"
	layout()


func toggle_style():
	app.abyss = not app.abyss
	app.logbook.record(app, "mode")
	refresh()


func cycle_time():
	set_time((int(app.target) + 1) % 3)


func set_time(index: int):
	app.target = index
	app.logbook.record(app, "time")
	refresh()


func cycle_quality():
	app.quality = (app.quality + 1) % 4
	app.guard_message = ""
	app.apply_quality()


func home():
	app.walk.position = app.START
	app.walk.locate()
	app.last_approach = ""
	app.marker_y = 0.
	app.azimuth = 7
	app.pitch = 42
	app.zoom = 19
	cancel_input()


func visit():
	var id: String = app.ids[app.page]
	if not app.walk.plans.has(id):
		return
	app.select(0)
	for house in app.walk.homes:
		if house.id != id:
			continue
		var front: Transform3D = house.inv.affine_inverse()
		app.walk.position = front * Vector3(0, 0, house.half.y + 1.78)
		app.walk.locate()
		app.step_city(0.)
		app.azimuth = rad_to_deg(front.basis.orthonormalized().get_euler().y)
		app.zoom = 12.8
		app.pitch = 35
		app.marker_y = 0
		app.step_city(0.)
		app.update_lods()
		refresh()
		return


func change_view():
	app.select(1 if app.page == 0 else 0)


func browse(step: int):
	app.select(posmod(app.page - 1 + step, 27) + 1)


func cycle_angle():
	if app.page != 0:
		app.gallery_level = 1 - app.gallery_level
		app.update_cut()
		refresh()
		return
	app.pitch = 60 if app.pitch < 60 else (80 if app.pitch < 80 else 45)
	app.save_camera()
	refresh()


func magnify(factor: float):
	app.zoom = clampf(app.zoom * factor, 6 if app.page == 0 else .55, 25 if app.page == 0 else 64)
	app.camera.size = app.zoom
	app.save_camera()
	app.update_lods()


func roof():
	if app.page != 0 and app.kits[0].inside:
		app.gallery_level = 0
		app.open = not app.open
		app.distant = false
		app.update_lods()
		refresh()


func lod():
	if app.page != 0:
		app.gallery_level = 0
		app.distant = not app.distant
		app.open = false
		app.update_lods()
		refresh()


func axis() -> Vector2:
	if dialog.visible:
		return Vector2.ZERO
	var keys := Vector2(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	)
	return (keys + movement).limit_length(1)


func cancel_input():
	drive = -1
	orbit = -1
	movement = Vector2.ZERO
	nub.position = Vector2(52, 52)


func drag(index: int, pos: Vector2, rel: Vector2):
	if drive == index:
		movement = ((pos - stick.position - Vector2(87, 87)) / 62).limit_length()
		if movement.length() < .12:
			movement = Vector2.ZERO
		nub.position = Vector2(52, 52) + movement * 55
	elif orbit == index:
		app.azimuth -= rel.x * .31
		app.pitch = clampf(app.pitch + rel.y * .23, 30 if app.walk.approach != "" else 18, 80)
		if app.page == 0:
			buttons.angle.text = "%d°" % roundi(app.pitch)
		if app.page != 0:
			app.orient()


# Capture motion and release even if a finger crosses a button.
func _input(e):
	if e is InputEventScreenDrag and e.index in [drive, orbit]:
		drag(e.index, e.position, e.relative)
		get_viewport().set_input_as_handled()
	if e is InputEventScreenTouch and (not e.pressed or e.canceled):
		release(e.index)
	if e is InputEventMouseMotion and -2 in [drive, orbit]:
		drag(-2, e.position, e.relative)
	if e is InputEventMouseButton and not e.pressed:
		release(-2)


func release(index: int):
	if index == drive:
		drive = -1
		movement = Vector2.ZERO
		nub.position = Vector2(52, 52)
	if index == orbit:
		app.save_camera()
		orbit = -1


func handle(e):
	if dialog.visible:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1, KEY_2, KEY_3:
				set_time(e.keycode - KEY_1)
			KEY_Q:
				cycle_quality()
			KEY_B:
				toggle_style()
			KEY_R:
				roof()
			KEY_L:
				lod()
			KEY_G:
				change_view()
			KEY_F:
				show_log()
			KEY_RIGHT:
				browse(1)
			KEY_LEFT:
				browse(-1)
			KEY_HOME:
				home() if app.page == 0 else app.select(0)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			magnify(.87)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			magnify(1.15)
	if (
		(e is InputEventScreenTouch and e.pressed)
		or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT)
	):
		var index: int = e.index if e is InputEventScreenTouch else -2
		if app.page == 0 and e.position.distance_to(stick.position + Vector2(87, 87)) < 126:
			if drive == -1:
				drive = index
				drag(index, e.position, Vector2.ZERO)
		elif orbit == -1:
			orbit = index


func setup_sanctuary():
	sanctuary.text = "Безопасная зона\nДобыча запрещена"
	sanctuary.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sanctuary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sanctuary.add_theme_font_size_override("font_size", 16)
	sanctuary.add_theme_color_override("font_color", MINT)
	var skin := style(Color("0c302df5"), 12, Color("64c7a6"))
	skin.content_margin_left = 48
	sanctuary.add_theme_stylebox_override("normal", skin)
	sanctuary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(sanctuary)
	var shield := Polygon2D.new()
	shield.polygon = PackedVector2Array(
		[
			Vector2(0, -14),
			Vector2(13, -10),
			Vector2(11, 5),
			Vector2(6, 12),
			Vector2(0, 16),
			Vector2(-6, 12),
			Vector2(-11, 5),
			Vector2(-13, -10)
		]
	)
	shield.position = Vector2(25, 28)
	shield.color = MINT
	sanctuary.add_child(shield)
	var check := Line2D.new()
	check.points = PackedVector2Array([Vector2(-6, 0), Vector2(-1, 5), Vector2(7, -5)])
	check.width = 3
	check.default_color = INK
	shield.add_child(check)


func setup_exit():
	root.add_child(stripe)
	stripe.default_color = MINT
	stripe.width = 7
	stripe.begin_cap_mode = Line2D.LINE_CAP_ROUND
	stripe.end_cap_mode = Line2D.LINE_CAP_ROUND
	stripe.add_point(Vector2.ZERO)
	stripe.add_point(Vector2.ZERO)
	root.add_child(chevron)
	chevron.polygon = PackedVector2Array(
		[Vector2(12, 0), Vector2(-8, -12), Vector2(-3, 0), Vector2(-8, 12)]
	)
	chevron.color = MINT
	root.add_child(exit_label)
	exit_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exit_label.text = "ВЫХОД"
	exit_label.add_theme_font_size_override("font_size", 20)
	exit_label.add_theme_color_override("font_color", MINT)
	exit_label.add_theme_stylebox_override("normal", style(Color("0a2a29f5"), 9, MINT))
	exit_label.size = Vector2(110, 40)
	exit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for part in [stripe, chevron, exit_label]:
		part.visible = false
		root.move_child(part, 0)


const STATIONS = {
	"registration": "Приём",
	"orders": "Заказы",
	"archive": "Архив",
	"maps": "Карты",
	"service": "Бар",
	"cooking": "Кухня",
	"lodging": "Ночлег",
	"writing": "Стол",
	"smelting": "Горн",
	"smithing": "Наковальня",
	"tempering": "Закалка",
	"fabrication": "Верстак",
	"drafting": "Чертежи",
	"tackle": "Снасти",
	"rod_repair": "Ремонт",
	"inventory": "Учёт",
	"loading": "Погрузка"
}


func guide_exit():
	var walk = app.walk
	var cam: Camera3D = app.camera
	if stair_badge.visible:
		var stairs: Vector3 = walk.stair_target()
		stair_badge.position = (cam.unproject_position(stairs) - Vector2(76, 60)).clamp(
			Vector2(15, 95), root.size - Vector2(165, 160)
		)
	station_badge.hide()
	var nearest := 3.5
	for st in walk.current.plan.floors[walk.level].stations:
		var a: Array = st.anchor
		var local: Vector3 = walk.current.inv * walk.position
		var dist := Vector2(a[0] - local.x, a[2] - local.z).length_squared()
		if dist >= nearest:
			continue
		nearest = dist
		var origin: Vector3 = (
			walk.current.inv.affine_inverse() * Vector3(a[0], a[1] + walk.current.plan.base, a[2])
		)
		station_badge.position = (
			cam.unproject_position(origin + Vector3.UP * walk.elevation) - Vector2(76, 48)
		)
		station_badge.text = "◆  " + STATIONS.get(st.profession, "Рабочее место")
		station_badge.visible = (
			station_badge.position.y > 85 and station_badge.position.y < root.size.y - 155
		)
		if stair_badge.visible and stair_badge.get_rect().intersects(station_badge.get_rect()):
			station_badge.hide()
	if not exit_label.visible:
		return
	var center := cam.unproject_position(walk.doorway(0.))
	var direction: Vector2 = cam.unproject_position(walk.doorway(1.)) - center
	direction = direction.normalized()
	var span := 1.12 if walk.room in ["guild", "warehouse"] else .72
	stripe.set_point_position(0, cam.unproject_position(walk.doorway(0., -span)))
	stripe.set_point_position(1, cam.unproject_position(walk.doorway(0., span)))
	var goal := center + direction * 41.
	var limit := root.size
	var pos := goal.clamp(Vector2(82, 119), limit - Vector2(82, 159))
	if pos.x < 260 and pos.y > limit.y - 272:
		pos.y = limit.y - 272
	exit_label.position = pos - exit_label.size * .5
	if goal.distance_to(pos) > 30.:
		direction = (goal - pos).normalized()
	chevron.rotation = direction.angle()
	chevron.position = pos + direction * (33. + absf(direction.x) * 33.)


func leave():
	cancel_input()
	if app.walk.leave_room():
		app.step_city(0.)
		app.update_lods()
		app.logbook.record(app, "exit")
		refresh()
