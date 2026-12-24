extends Control
## Pen sketches used only for species in the character's field book.
const BEHAVIOR:={"rabbit":"Прячется при приближении. Днём кормится среди травы.",
	"fox":"Ночью охотится на кроликов.","deer":"Держится в стороне от хищников. На острове собирается в стада.",
	"wolf":"Ночной охотник. Преследует оленей и кроликов.","boar":"Защищает территорию, если таковы правила мира.",
	"robin":"При опасности взлетает.","gull":"Избегает близкого контакта, взлетает при испуге.",
	"perch":"Уходит в сторону при приближении.","trout":"Держится воды и избегает опасности."}
var kind: String

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE

func _draw()->void:
	draw_set_transform(size/2,0,size/48.0)
	var sand:=Color("e4bc84")
	var dark:=Color("363039")
	var fur:Color={"rabbit":Color("deccba"),"wolf":Color("939eae"),"fox":Color("d46b4b"),
		"deer":Color("ca8955"),"gull":Color("efeeea"),"ooze":Color("80cbac"),"boar":Color("966755")}.get(kind,sand)
	draw_circle(Vector2.ZERO,23,Color("151827"))
	if kind in ["trout","perch","mullet","moonfish"]:
		draw_colored_polygon(PackedVector2Array([Vector2(-17,-10),Vector2(-7,0),Vector2(-17,10)]),sand)
		draw_circle(Vector2(4,0),11,Color("73abb9"))
		draw_circle(Vector2(9,-3),2,dark)
		draw_line(Vector2(1,1),Vector2(-6,6),sand,3)
		return
	if kind in ["deer","rabbit","wolf","boar","fox","elder"]:
		for s:int in [-1,1]:
			if kind in ["deer","elder"]:
				draw_polyline(PackedVector2Array([Vector2(4*s,-5),Vector2(13*s,-14),Vector2(12*s,-19)]),sand,2,true)
				draw_line(Vector2(9*s,-10),Vector2(6*s,-17),sand,2,true)
			draw_line(Vector2(7*s,-4),Vector2(11*s,-18 if kind=="rabbit" else -10),fur,6,true)
	draw_colored_polygon(PackedVector2Array([Vector2(-13,-5),Vector2(0,-10),Vector2(13,-5),Vector2(6,14),Vector2(-6,14)]),fur)
	for side:int in [-1,1]:
		draw_circle(Vector2(side*5,-1),2,dark)
		if kind=="boar":draw_line(Vector2(side*5,12),Vector2(side*10,6),Color.WHITE,2)
	draw_circle(Vector2(0,10),3,dark)
