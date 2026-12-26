extends Control

const Angling := preload("res://modules/game/angling.gd")
var line: Angling
var point := Vector2.ZERO
var aim := false
var valid := false
var pool := Color("8ee6c6")
var chosen := Vector2.ZERO
var press_left := false
var press_right := false
var reel_button: Button
var left: Button
var right: Button
var hook: Button
var pull: Button

func steering() -> float:
	return float(press_right or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(press_left or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))

func show_tip(pixel: Vector2) -> void:
	point = pixel-global_position
	queue_redraw()

func _draw() -> void:
	var accent := pool if valid or not aim else Color("ff9381")
	var r := 22.0 if aim else 11.0
	var big := line.phase=="bite" or (line.phase=="fight" and line.burst)
	var t := fmod(line.elapsed*1.65,1.0)
	if line.phase=="wait" and line.trailing:
		for wake in 3:
			draw_arc(point+Vector2(-26,14),8+fposmod(t*32+wake*11,33),1.8,4.4,18,Color("c2ebe4"),2,true)
	if big or (line.elapsed>0.55 and line.elapsed<1.0):
		for i in 7:
			var ray := Vector2.UP.rotated((i-3)*0.44)
			draw_line(point+ray*15,point+ray*(19+11*sin(PI*t)),accent,3,true)
		r = 18.0
	draw_arc(point,r,0,TAU,32,Color("192530"),4,true)
	draw_arc(point,r,0,TAU,32,accent,2,true)
	draw_arc(point,r+14*t,0,TAU,32,Color(accent,1-t),2,true)
	if aim:
		for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			draw_line(point+axis*16,point+axis*32,accent,3,true)

func update_state() -> String:
	var battle := line.phase=="fight"
	var caught := line.phase=="landed"
	left.visible = battle
	right.visible = battle
	var lure := line.rig=="spinner" and line.phase=="wait"
	reel_button.visible = battle or lure
	hook.visible = not battle and not caught and not lure
	pull.visible = caught
	if not battle:
		press_left = false
		press_right = false
	if caught:
		return "%s · %d см · %s"%[line.SPECIES[line.fish][0],line.length_cm,"Бережный улов · чешуя для масла" if line.clean else "Уха, продажа или отпускание"]
	hook.disabled = line.phase!="bite"
	hook.text = "Подсечь  ·  Пробел" if not hook.disabled else "Подсечь после всплеска"
	if lure:
		return ("Погоня · ритм %d/2 · пауза перед всплеском"%mini(2,line.pulses)) if line.trailing else line.retrieve_hint()
	if not battle:
		if line.phase=="wait" and line.trailing:
			return "Рябь у поплавка · не спешите, дождитесь всплеска"
		return "Клюёт! Подсеките сейчас" if not hook.disabled else "Следите за поплавком. Дождитесь всплеска."
	var side := "◀" if line.direction<0 else "▶"
	if line.tension>0.82:
		return "Перегруз! Отпустите подмотку"
	if line.slack>0:
		return "Слабина! Начните подмотку"
	if line.escape>0.5:
		return "Уходит в укрытие "+side+"  ·  ведите удочку в другую сторону"
	if line.burst:
		return "Рывок "+side+"  ·  на мгновение отпустите леску"
	return "Рыба тянет "+side+"  ·  держите белую метку в мятном секторе"

class Meter extends Control:
	var line: Angling
	func _draw() -> void:
		if line.phase!="fight":
			if line.phase=="landed":
				draw_rect(Rect2(0,22,size.x,5),Color("93dcb4"))
			else:
				draw_rect(Rect2(0,22,size.x,5),Color("453653"))
				draw_circle(Vector2(size.x*(0.5-0.4*line.travel),23),8+2*sin(line.elapsed*7),Color("93dcb4") if line.phase=="bite" else Color("af99d1"))
			return
		var w := size.x
		var grade := clampf(1-line.wear/line.clean_limit(),0,1)
		draw_rect(Rect2(0,0,w*grade,3),Color("ffe08c"))
		draw_rect(Rect2(0,6,w,22),Color("16111e"))
		var low:=maxf(0,line.target-line.margin)
		var high:=minf(1,line.target+line.margin)
		draw_rect(Rect2(low*w,6,(high-low)*w,22),Color("45bc9a"))
		draw_rect(Rect2(w*0.91,6,w*0.09,22),Color("de6551"))
		if line.reserve_line:draw_arc(Vector2(w-19,17),9,0,TAU,24,Color("eedcff"),2,true)
		draw_rect(Rect2(line.tension*w-4,0,8,35),Color("ffefd2"))
		draw_rect(Rect2(0,40,w,7),Color("493965"))
		draw_rect(Rect2(0,40,w*line.progress,7),Color("dbb7fc"))
