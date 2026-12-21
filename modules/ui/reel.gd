extends Control

const Angling := preload("res://modules/game/angling.gd")
var line: Angling

func _draw() -> void:
	draw_rect(Rect2(0,0,540,30), Color("0a1d2a"))
	draw_rect(Rect2((line.target - line.margin) * 540,0,line.margin * 1080,30),Color("45bc9a"))
	draw_rect(Rect2(507,0,33,30),Color("de6551"))
	draw_rect(Rect2(line.tension * 540 - 4,-5,8,40),Color("ffefd2"))
	draw_rect(Rect2(0,47,540,8),Color("244755"))
	draw_rect(Rect2(0,47,540 * line.progress,8),Color("ffcc76"))
