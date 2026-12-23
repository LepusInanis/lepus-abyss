extends Control
const Journey:=preload("res://modules/game/journey.gd")
const Land:=Journey.Island.Land
var game:Journey

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("131b2a"))
	var center:=game.position.snapped(Vector2(3,3))
	for x in range(-26,26):
		for z in range(-20,20):
			var p:=center+Vector2(x,z)*3
			var at:=size*0.5+Vector2(x,z)*8
			if p.distance_to(center)>16 and cell(p) not in game.skills.visited:continue
			var color:=Color("315979") if game.island.ground(p)<0.12 else Color("455b48")
			if Land.bridge(p) or Land.road(p)<1.6:color=Color("917452")
			draw_rect(Rect2(at,Vector2(8,8)),color)
			if cell(p) in game.skills.visited:draw_circle(at+Vector2(4,4),1.9,Color("bc97dc"))
	for p:Vector2 in [Land.GATE,Land.RUIN]:
		var at:Vector2=size*0.5+(p-center)*(8.0/3)
		if not Rect2(Vector2.ONE*10,size-Vector2.ONE*20).has_point(at):continue
		for offset in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			if cell(p+offset*6) in game.skills.visited:
				draw_circle(at,7,Color("f4be78"))
				draw_string(ThemeDB.fallback_font,Vector2(clampf(at.x-28,2,351),maxf(at.y-10,18)),"Город" if p==Land.GATE else "Руины",0,64,15)
				break
	draw_circle(size*0.5,6,Color.WHITE)
func cell(p:Vector2)->String:
	var c:=Vector2i(((p+Vector2.ONE*3)/6).floor())
	return "%d,%d"%[c.x,c.y]
