class_name VDHudLayout
extends RefCounted
## Position and size of the HUD elements chosen by the player (TASK-ART-011). Pure data, so the
## host stores it with its own settings:
##   {"scale": 1.0, "opacity": 1.0, "lefty": false, "items": {"stick": {"dx": 0.02, "dy": -0.1, "s": 1.2}}}
## dx / dy are fractions of the screen, so one layout fits any resolution; VDHud keeps every
## element inside the safe area whatever the numbers are.

const ELEMENTS := {
	&"belt":"Приёмы и припасы", &"status": "Портрет и полосы", &"menu": "Кнопки меню", &"stick": "Джойстик", &"hotbar": "Быстрая панель",
	&"use": "Главное действие", &"dodge": "Уклонение", &"block": "Блок", &"pickup": "Подобрать",
	&"interact": "Взаимодействие", &"chart": "Мини-карта", &"orders": "Заказы",
}
const SCALE := Vector2(0.8, 1.4)        ## whole HUD
const ITEM_SCALE := Vector2(0.7, 1.6)   ## one element, on top of it
const OPACITY := Vector2(0.4, 1.0)


static func defaults() -> Dictionary:
	return {"scale": 1.0, "opacity": 1.0, "lefty": false, "items": {}}


## Any stored value -> a valid layout (wrong types and unknown ids are dropped).
static func normalize(v: Variant) -> Dictionary:
	var out := defaults()
	if not v is Dictionary:
		return out
	var d: Dictionary = v
	out.scale = clampf(_num(d.get("scale"), 1.0), SCALE.x, SCALE.y)
	out.opacity = clampf(_num(d.get("opacity"), 1.0), OPACITY.x, OPACITY.y)
	out.lefty = d.get("lefty", false) is bool and bool(d.get("lefty", false))
	if d.get("items") is Dictionary:
		for k in d.items:
			if not ELEMENTS.has(StringName(str(k))) or not d.items[k] is Dictionary:
				continue
			var e := {"dx": clampf(_num(d.items[k].get("dx"), 0.0), -1.0, 1.0), "dy": clampf(_num(d.items[k].get("dy"), 0.0), -1.0, 1.0),
				"s": snappedf(clampf(_num(d.items[k].get("s"), 1.0), ITEM_SCALE.x, ITEM_SCALE.y), 0.001)}
			if e.dx != 0.0 or e.dy != 0.0 or e.s != 1.0:
				out["items"][String(k)] = e
	return out


static func _num(v: Variant, other: float) -> float:
	return float(v) if (v is float or v is int) and is_finite(float(v)) else other


static func item(d: Dictionary, id: StringName) -> Dictionary:
	return (d.get("items", {}) as Dictionary).get(String(id), {"dx": 0.0, "dy": 0.0, "s": 1.0})
