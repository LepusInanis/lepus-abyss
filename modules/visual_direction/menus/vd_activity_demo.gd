class_name VDActivityDemo
extends RefCounted
## DEMO rules behind VDActivity in the preview, only so the visuals can be tried by hand. The
## game has its own (TASK-014 validates the timing in Game Core) and does not use this file.

var kind: StringName
var v := {}
var done := false
var quality := 0.0        ## 0..1, shown as words, changes nothing
var _on := false
var _t := 0.0
var _sum := 0.0


func _init(p_kind: StringName, icon: Variant) -> void:
	kind = p_kind
	v = {"icon": icon, "progress": 0.0, "marker": 0.0, "heat": 0.75, "feedback_id": 0}
	match kind:
		&"forge":
			v.merge({"zone": [0.38, 0.62], "best": [0.46, 0.54], "heat_zone": [0.45, 0.9], "hits": 0, "hits_needed": 5, "hint": "Бейте, когда метка в зелёной зоне"}, true)
		&"smelt":
			v.merge({"heat": 0.2, "heat_zone": [0.6, 0.82], "hint": "Удерживайте мехи, чтобы держать жар"}, true)
		&"cook":
			v.merge({"heat": 0.55, "zone": [0.62, 0.84], "best": [0.7, 0.78], "hint": "Снимите блюдо вовремя"}, true)
		&"fish":
			v.merge({"zone": [0.35, 0.72], "marker": 0.2, "hint": "Удерживайте, чтобы вываживать"}, true)


func act(type: StringName, data: Dictionary) -> void:
	if done:
		return
	match type:
		&"bellows", &"reel":
			_on = data.get("on", false)
		&"hit":
			var m: float = v.marker
			var hot: bool = v.heat > v.heat_zone[0]
			var f := "miss" if not hot or m < v.zone[0] or m > v.zone[1] else ("best" if m > v.best[0] and m < v.best[1] else "good")
			_feedback(f)
			v.heat = maxf(0.0, v.heat - 0.06)
			if f != "miss":
				v.hits += 1
				_sum += 1.0 if f == "best" else 0.6
				v.progress = float(v.hits) / v.hits_needed
				if v.hits >= v.hits_needed:
					_finish(_sum / v.hits_needed)
		&"stir":
			_sum += 0.05
			_feedback("good")
		&"take":
			var p: float = v.progress
			_finish(1.0 if p > v.best[0] and p < v.best[1] else (0.6 if p > v.zone[0] and p < v.zone[1] else 0.15))


func _feedback(f: String) -> void:
	v.feedback = f
	v.feedback_id += 1


func _finish(q: float) -> void:
	quality = clampf(q, 0.0, 1.0)
	done = true
	_feedback("best" if quality > 0.85 else ("good" if quality > 0.4 else "miss"))


func step(delta: float) -> void:
	if done:
		return
	_t += delta
	match kind:
		&"forge":
			v.marker = 0.5 - 0.5 * cos(_t * 2.6)
			v.heat = clampf(v.heat + (0.5 if _on else -0.045) * delta, 0.0, 1.0)
		&"smelt":
			v.heat = clampf(v.heat + (0.38 if _on else -0.16) * delta, 0.0, 1.0)
			if v.heat > v.heat_zone[0] and v.heat < v.heat_zone[1]:
				v.progress += delta / 5.0
				_sum += delta
			if v.progress >= 1.0:
				_finish(clampf(_sum / _t * 1.3, 0.3, 1.0))
		&"cook":
			v.progress += delta / 9.0
			if v.progress >= 1.0:
				_finish(0.1)
		&"fish":
			v.marker = clampf(v.marker + ((0.42 if _on else -0.36) + 0.3 * sin(_t * 2.3)) * delta, 0.0, 1.0)
			if v.marker > v.zone[0] and v.marker < v.zone[1]:
				v.progress += delta / 7.0
			if v.progress >= 1.0:
				_finish(0.8)
		_:
			v.progress += delta / 2.5
			if v.progress >= 1.0:
				_finish(0.6)


func words() -> String:
	return "Отличная работа" if quality > 0.85 else ("Хорошая работа" if quality > 0.4 else "Получилось неважно")
