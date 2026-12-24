extends Control

const Arms := preload("res://modules/art/arms.gd")
const SEA := Color("133444")
const MINT := Color("6de4bb")
const SAND := Color("ffcf7b")
const WHITE := Color("ffefd0")
const STEEL := Color("abbfe0")
const CORAL := Color("ff8272")
const OAK := Color("bd7849")
var key: String
var grade := -1
var custom: Texture2D

func _init(id: String) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	key = id
	if Arms.provider and Arms.provider.has_method("icon"):
		custom = Arms.provider.call("icon",StringName(key))

func line(a: Vector2, b: Vector2, ink: Color, width: float=3) -> void:
	draw_line(a,b,ink,width,true)

func poly(points: Array, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),ink)

func disk(at: Vector2, radius: float, ink: Color) -> void:
	draw_circle(at,radius,ink,true,-1,true)

func _draw() -> void:
	if custom:
		draw_texture_rect(custom,Rect2(Vector2.ZERO,size),false)
		return
	draw_set_transform(size/2,0,Vector2.ONE*minf(size.x,size.y)/48.0)
	var o := Vector2.ZERO
	disk(o,23,SEA)
	draw_arc(o,22,0,TAU,36,Color("3d6571"),1.3,true)
	match key:
		"wood","board","logging":
			for i in 2:
				var p := Vector2(-9,1+8*i)
				line(p,p+Vector2(18,-9),OAK,9)
				line(p+Vector2(0,-3),p+Vector2(18,-12),SAND,2)
				disk(p,4.5,SAND)
				disk(p,2,OAK)
		"handle","ash":
			line(Vector2(-9,13),Vector2(9,-13),Color("562f22"),13 if key=="ash" else 8)
			line(Vector2(-9,12),Vector2(8,-14),Color("dbad6c"),10 if key=="ash" else 6)
			line(Vector2(-6,6),Vector2(7,-14),WHITE,1.5)
			if key=="handle":
				for i in 3:
					line(Vector2(-14+i*2,8-i*3),Vector2(-6+i*2,14-i*3),OAK,2)
			else:
				disk(Vector2(-9,12),5,SAND)
				line(Vector2(2,-4),Vector2(14,-5),MINT,4)
		"copper_ring":
			draw_arc(o,12,0,TAU,28,OAK.darkened(0.28),8,true)
			draw_arc(o-Vector2.DOWN*2,12,0,TAU,28,Color("eb935f"),5,true)
			draw_arc(o-Vector2.DOWN*2,12,3,4.7,12,WHITE,2,true)
		"copper":
			poly([Vector2(-17,1),Vector2(7,-10),Vector2(14,-7),Vector2(17,3),Vector2(-7,14),Vector2(-17,10)],Color("a85333"))
			poly([Vector2(-17,1),Vector2(7,-10),Vector2(14,-7),Vector2(-8,4)],Color("ed995d"))
			line(Vector2(-13,0),Vector2(6,-9),WHITE,2)
		"copper_ore":
			poly([Vector2(-16,8),Vector2(-10,-9),Vector2(4,-15),Vector2(14,-4),Vector2(12,12),Vector2(-8,14)],Color("327369"))
			poly([Vector2(-16,8),Vector2(-10,-9),Vector2(4,-15),Vector2(1,2)],MINT)
			for p: Vector2 in [Vector2(7,6),Vector2(-4,2),Vector2(2,-6)]:
				disk(p,4,Color("db7740"))
				disk(p-Vector2.DOWN*2,2,SAND)
		"moonstone":
			poly([Vector2(0,-18),Vector2(13,-2),Vector2(4,15),Vector2(-9,8),Vector2(-13,-4)],Color("655fc2"))
			poly([Vector2(0,-18),Vector2(13,-2),Vector2(1,2),Vector2(-13,-4)],Color("ccb8f7"))
			poly([Vector2(0,-18),Vector2(1,2),Vector2(-13,-4)],Color("a2f7fa"))
			line(Vector2(1,1),Vector2(4,14),WHITE,2)
		"ingot":
			poly([Vector2(-17,1),Vector2(7,-10),Vector2(14,-7),Vector2(17,3),Vector2(-7,14),Vector2(-17,10)],STEEL.darkened(0.4))
			poly([Vector2(-17,1),Vector2(7,-10),Vector2(14,-7),Vector2(-8,4)],STEEL)
			poly([Vector2(-17,1),Vector2(-8,4),Vector2(-7,14),Vector2(-17,10)],STEEL.darkened(0.24))
			line(Vector2(-13,0),Vector2(6,-9),WHITE,2)
		"ore":
			poly([Vector2(-16,8),Vector2(-10,-9),Vector2(4,-15),Vector2(14,-4),Vector2(12,12),Vector2(-8,14)],Color("854b44"))
			poly([Vector2(-16,8),Vector2(-10,-9),Vector2(4,-15),Vector2(1,2)],Color("da9259"))
			line(Vector2(1,-11),Vector2(-2,4),STEEL,4)
			line(Vector2(-2,4),Vector2(-10,10),WHITE,3)
			line(Vector2(8,-2),Vector2(5,6),STEEL,3)
		"stone","quartz","mining":
			var color := Color("c6a1ef") if key=="quartz" else STEEL
			poly([Vector2(-15,6),Vector2(-9,-9),Vector2(3,-14),Vector2(14,0),Vector2(9,11),Vector2(-7,12)],color.darkened(0.28))
			poly([Vector2(-15,6),Vector2(-9,-9),Vector2(3,-14),Vector2(5,2)],color)
			line(Vector2(-9,-8),Vector2(2,-13),WHITE,2)
		"radish","berry","farm","wheat":
			line(Vector2(0,10),Vector2(0,-11),MINT,2)
			for sign_x: int in [-1,1]:
				line(Vector2(0,-5),Vector2(8*sign_x,-12),MINT,5)
			if key=="wheat":
				for i in 3:
					line(Vector2(1,-7+i*5),Vector2(7,-12+i*5),SAND,4)
					line(Vector2(-1,-7+i*5),Vector2(-7,-12+i*5),SAND,4)
			elif key=="berry":
				for point: Vector2 in [Vector2(-5,2),Vector2(5,2),Vector2(0,9)]:
					disk(point,5,Color("d197f8"))
					disk(point-Vector2.ONE,1.5,WHITE)
			else:
				disk(Vector2(0,4),9,CORAL)
				disk(Vector2(-3,1),2,WHITE)
				line(Vector2(0,12),Vector2(-2,16),WHITE,2)
		"perch","trout","moonfish","mullet","cast","fish":
			var tint: Color = {"trout":CORAL,"moonfish":SAND,"mullet":STEEL}.get(key,MINT)
			poly([Vector2(-14,-8),Vector2(-4,0),Vector2(-14,8)],tint)
			draw_set_transform(size/2,0,Vector2(1,0.67)*size.x/48)
			disk(Vector2(3,0),11,tint)
			disk(Vector2(8,-2),2,SEA)
			line(Vector2(-3,-8),Vector2(0,-2),WHITE,2)
		"shield":
			poly([Vector2(-13,-10),Vector2(0,-15),Vector2(13,-10),Vector2(10,5),Vector2(0,15),Vector2(-10,5)],SAND)
			line(Vector2.UP*10,Vector2.DOWN*10,SEA,4)
		"bow","rod":
			draw_arc(Vector2(-8,0),16,-PI/2,PI/2,20,SAND,3,true)
			line(Vector2(-8,-16),Vector2(-8,16),WHITE,1.5)
			if key=="bow":
				line(Vector2(-12,0),Vector2(15,0),CORAL,2)
			else:
				disk(Vector2(-8,10),4,CORAL)
		"axe","pick","hoe","spade","battleaxe","spear","dagger","sword","maul","club","craft":
			line(Vector2(-11,13),Vector2(2,-2) if key=="dagger" else Vector2(9,-12),OAK,5)
			if key=="spear":
				poly([Vector2(15,-18),Vector2(11,-4),Vector2(3,-3),Vector2(1,-11)],STEEL)
				line(Vector2(-1,-5),Vector2(6,1),SAND)
			elif key=="dagger":
				line(Vector2(-11,0),Vector2(1,11),SAND,4)
				poly([Vector2(-8,2),Vector2(11,-11),Vector2(4,1),Vector2(-2,8)],WHITE)
			elif key=="sword":
				line(Vector2(-4,4),Vector2(-12,-2),SAND)
				line(Vector2(-4,4),Vector2(4,10),SAND)
				line(Vector2(-4,4),Vector2(12,-14),STEEL,6)
			elif key=="pick":
				draw_arc(Vector2(-5,6),17,-1.58,-0.05,15,STEEL,5,true)
			elif key=="club":
				line(Vector2(2,-3),Vector2(10,-12),SAND,9)
			elif key=="spade":
				poly([Vector2(0,-8),Vector2(8,-16),Vector2(17,-16),Vector2(16,-6),Vector2(9,1)],MINT)
				line(Vector2(-14,9),Vector2(-7,15),WHITE,3)
			elif key=="hoe":
				line(Vector2(1,-14),Vector2(13,-5),SAND,3)
				poly([Vector2(9,-8),Vector2(15,-5),Vector2(12,6),Vector2(4,3)],MINT)
			elif key in ["maul","craft"]:
				line(Vector2(-1,-13),Vector2(14,-2),STEEL,9)
			elif key=="battleaxe":
				poly([Vector2(-11,-10),Vector2(-3,-18),Vector2(6,-12),Vector2(15,-8),Vector2(15,5),Vector2(4,-2),Vector2(2,-8)],CORAL)
				line(Vector2(15,-8),Vector2(15,5),WHITE)
			else:
				poly([Vector2(4,-14),Vector2(16,-6),Vector2(9,2),Vector2(1,-6)],STEEL)
				line(Vector2(16,-6),Vector2(9,2),WHITE)
		"camp":
			poly([Vector2(-17,12),Vector2(0,-14),Vector2(17,12)],SAND)
			poly([Vector2(-6,12),Vector2(0,0),Vector2(6,12)],SEA)
			line(Vector2(-4,-16),Vector2(4,-7),OAK)
		"fire":
			line(Vector2(-12,12),Vector2(12,8),OAK,5)
			poly([Vector2(0,-16),Vector2(11,3),Vector2(5,10),Vector2(-7,10),Vector2(-10,1)],CORAL)
			disk(Vector2(0,5),5,SAND)
		"forge":
			poly([Vector2(-17,-8),Vector2(16,-8),Vector2(9,0),Vector2(4,1),Vector2(6,9),Vector2(-7,9),Vector2(-5,0),Vector2(-11,-1)],STEEL)
			line(Vector2(-11,11),Vector2(10,11),SAND,5)
		"furnace":
			draw_rect(Rect2(-6,-16,12,12),STEEL)
			draw_rect(Rect2(-14,-8,28,22),OAK)
			draw_rect(Rect2(-9,-3,18,14),SEA)
			disk(Vector2(0,5),6,CORAL)
			disk(Vector2(0,7),3,SAND)
		"post":
			line(Vector2(0,14),Vector2(0,-11),OAK,8)
			line(Vector2(-15,-11),Vector2(15,-11),SAND,6)
		"base","wall","floor","roof","door","window","fence","chest","bench","storage","gate","building":
			for i in 3:
				line(Vector2(-11,-7+8*i),Vector2(11,-7+8*i),STEEL if key=="base" else OAK,7)
			if key in ["window","door","gate"]:
				draw_rect(Rect2(-6,-7,12,12 if key=="window" else 20),SEA)
				line(Vector2(0,-7),Vector2(0,5),MINT,2)
			if key in ["bench","fence"]:
				for x: int in [-9,9]:
					line(Vector2(x,-12),Vector2(x,15),SAND,4)
			if key in ["roof","building"]:
				poly([Vector2(-16,-2),Vector2(0,-16),Vector2(16,-2)],CORAL)
			if key in ["chest","storage"]:
				draw_rect(Rect2(-4,-3,8,8),SAND)
		"meat","supper","stew":
			draw_arc(o,12,0,PI,18,CORAL,6,true)
			line(Vector2(-14,0),Vector2(14,0),SAND,4)
			for x: int in [-6,0,6]:
				line(Vector2(x,-4),Vector2(x+2,-11),WHITE,2)
		"fiber","bait","shell","resin":
			for i in 3:
				draw_arc(o,5+i*4,-1.8,3.8,24,SAND if key!="shell" else WHITE,2,true)
			disk(Vector2(6,-8),4,CORAL)
		"fists","animals":
			disk(Vector2(0,5),8,SAND)
			for i in 4:
				disk(Vector2(-11+7*i,-6-3*sin(i*PI/3)),3.3,WHITE)
		_:
			poly([Vector2(5,-15),Vector2(7,6),Vector2(-5,15),Vector2(-7,-6)],MINT)
			disk(o,3,SEA)
