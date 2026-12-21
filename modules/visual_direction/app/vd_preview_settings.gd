class_name VDPreviewSettings
extends RefCounted
## What the settings screen shows in the Visual Preview, and what each row does there. The game
## supplies its own settings_view() / settings_set() and does not need this file.

const TIMES := [[&"day", "День"], [&"evening", "Вечер"], [&"night", "Ночь"]]


static func view(app: VDPreview) -> Array:
	var q := app.quality if app else VDQuality.MEDIUM
	var hud := app.hud.custom() if app and app.hud else VDHudLayout.defaults()
	var presets := []
	for i in VDQuality.NAMES.size():
		presets.append([i, {"LOW": "Низкое", "MEDIUM": "Среднее", "HIGH": "Высокое", "ULTRA": "Ультра"}[VDQuality.NAMES[i]]])
	var out := [
		{"id": &"graphics", "title": "Графика", "rows": [
			{"id": &"style", "title": "Стиль мира", "kind": "choice", "value": app.style if app else &"B",
				"options": [[&"B", "Фэнтези"], [&"C", "Бездна"], [&"auto", "Авто"]],
				"note": "Авто: днём «Фэнтези», вечером и ночью «Бездна»"},
			{"id": &"quality", "title": "Качество", "kind": "choice", "value": q, "options": presets,
				"note": "Меняет тени, дальность, свет и разрешение. Стиль остаётся тем же"},
			{"id": &"fps", "title": "Счётчик FPS", "kind": "choice", "value": app.fps_mode if app else 0,
				"options": [[0, "Скрыт"], [1, "Кратко"], [2, "Подробно"]]},
		]},
		{"id": &"interface", "title": "Интерфейс", "rows": [
			{"id": &"hud_scale", "title": "Размер элементов на экране", "kind": "slider", "value": hud.scale * 100.0, "min": 80, "max": 140, "step": 5, "suffix": "%"},
			{"id": &"hud_opacity", "title": "Непрозрачность", "kind": "slider", "value": hud.opacity * 100.0, "min": 40, "max": 100, "step": 5, "suffix": "%"},
			{"id": &"hud_lefty", "title": "Для левой руки", "kind": "toggle", "value": hud.lefty, "note": "Джойстик справа, действия слева"},
			{"id": &"hud_edit", "title": "Расположение", "kind": "action", "label": "Настроить", "primary": true, "note": "Перетащите элементы и задайте размер каждому"},
			{"id": &"hero_look", "title": "Внешность героя", "kind": "action", "label": "Изменить"},
		]},
		{"id": &"diagnostics", "title": "Диагностика", "rows": [
			{"id": &"last_session", "title": "Прошлый запуск", "kind": "info", "value": app.last_session_text() if app else "Завершён штатно"},
			{"id": &"export", "title": "Отчёт", "kind": "action", "label": "Сохранить", "primary": true, "note": "Копируется в буфер обмена и сохраняется в файлы JSON и TXT"},
			{"id": &"night_test", "title": "Проверка ночной графики", "kind": "action", "label": "Открыть"},
			{"id": &"safe_reset", "title": "Безопасный режим", "kind": "action", "label": "Сбросить", "enabled": app != null and app.safe_step > 0,
				"note": "Включается сам, когда частота кадров долго остаётся низкой"},
			{"id": &"dev_mode", "title": "Инструменты разработчика", "kind": "toggle", "value": app.dev_mode if app else false,
				"note": "Панель стилей, времени суток и всех прототипов поверх игры"},
		]},
	]
	if app and app.dev_mode:
		out[0].rows.append({"id": &"time", "title": "Время суток (разработчик)", "kind": "choice", "value": app.time_of_day, "options": TIMES})
	return out


static func apply(app: VDPreview, id: StringName, value: Variant) -> void:
	match id:
		&"style":
			app.set_look(StringName(value), app.night, app.quality, app.time_of_day)
		&"quality":
			app.set_look(app.style, app.night, int(value), app.time_of_day)
		&"time":
			app.set_look(app.style, value == &"night", app.quality, value)
		&"fps":
			app.set_fps_mode(int(value))
		&"hud_scale", &"hud_opacity", &"hud_lefty":
			var d := app.hud.custom()
			match id:
				&"hud_scale": d.scale = float(value) / 100.0
				&"hud_opacity": d.opacity = float(value) / 100.0
				_: d.lefty = bool(value)
			app.save_hud_layout(d)
		&"hud_edit":
			app.open_panel(&"hud_editor", &"settings")
		&"hero_look":
			app.open_panel(&"creator", &"settings")
		&"night_test":
			app.open_panel(&"night_test", &"settings")
		&"export":
			app.export_report()
		&"safe_reset":
			app.safe_step = 0
			app.apply_overrides({}, app.time_of_day, "safe_mode reset")
		&"dev_mode":
			app.set_dev_mode(bool(value))
