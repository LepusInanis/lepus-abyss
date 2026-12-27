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
	key = id.get_slice(":",0)
	if ":" in id:
		grade = id.get_slice(":",1).to_int()
	if Arms.provider and Arms.provider.has_method("icon"):
		custom = Arms.provider.call("icon",StringName(key))

func line(a: Vector2, b: Vector2, ink: Color, width: float=3) -> void:
	draw_line(a,b,ink,width,true)

func poly(points: Array, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),ink)

func disk(at: Vector2, radius: float, ink: Color) -> void:
	draw_circle(at,radius,ink,true,-1,true)

var fallback := false
static var unseen := {}

func shape(xy: Array, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0,xy.size(),2):
		points.append(Vector2(xy[i],xy[i+1]))
	draw_colored_polygon(points,tint)

func _draw() -> void:
	fallback = false
	symbol()
	var rare:=Catalogue.rarity(key,grade)
	draw_set_transform(size/2,0,Vector2.ONE*minf(size.x,size.y)/48.0)
	if rare:
		draw_arc(Vector2.ZERO,22,0,TAU,32,Catalogue.INK[rare],2.,true)
		for i in rare:disk(Vector2(-16+6*i,-13),2.3,Catalogue.INK[rare])
	var tier:=grade+1
	if key in Catalogue.Arsenal.LIFE:tier=Catalogue.Arsenal.WEAPONS[key].tier
	if key in Catalogue.TEXTILES:tier=Catalogue.TEXTILES[key][1]
	if tier in [1,2,3,4]:
		draw_set_transform(size/2,0,Vector2.ONE*minf(size.x,size.y)/48.0)
		var title: String = ["I","II","III","IV"][tier-1]
		draw_string_outline(ThemeDB.fallback_font,Vector2(2,18),title,HORIZONTAL_ALIGNMENT_RIGHT,19,15,5,SEA)
		draw_string(ThemeDB.fallback_font,Vector2(2,18),title,HORIZONTAL_ALIGNMENT_RIGHT,19,15,WHITE)

func symbol() -> void:
	if custom:
		draw_texture_rect(custom,Rect2(Vector2.ZERO,size),false)
		return
	draw_set_transform(size/2,0,Vector2.ONE*minf(size.x,size.y)/48.0)
	var o := Vector2.ZERO
	disk(o,23,SEA)
	draw_arc(o,22,0,TAU,36,Color("3d6571"),1.3,true)
	if key.begins_with("print."):
		shape([-11,-15,12,-15,11,11,6,16,-14,16,-11,11],SAND)
		line(Vector2(-14,-14),Vector2(12,-14),WHITE,5)
		for y in [-7,-2,3]:line(Vector2(-7,y),Vector2(5,y),OAK,1.7)
		disk(Vector2(7,8),6,CORAL)
		disk(Vector2(7,8),2.7,SAND)
		return
	if key=="rule":
		shape([-14,-14,14,14,-14,14],SAND)
		shape([-8,0,0,8,-8,8],SEA)
		for x in [-5,1,7]:line(Vector2(x,11),Vector2(x,14),OAK,1.7)
		return
	if key in Catalogue.Arsenal.LIFE and key not in ["sword","club","dagger","bow","shield","battleaxe","maul","spear"]:
		edge()
		return
	match key:
		"seal_tide","seal_amber","seal_roost":
			disk(o,15,{"seal_tide":MINT,"seal_amber":SAND,"seal_roost":CORAL}[key])
			shape([-10,-8,0,-5,10,-8,0,11],SEA)
			disk(o,3,WHITE)
		"armor.angler":
			draw_arc(o,10,PI,TAU,20,SAND,12,true)
			line(Vector2(-18,1),Vector2(18,1),OAK,5)
			line(Vector2(6,-4),Vector2(14,-15),MINT,3)
		"armor.sash","armor.strap":
			line(Vector2(-12,14),Vector2(11,-14),OAK if key=="armor.strap" else MINT,10)
			draw_arc(o,6,0,TAU,12,SAND,3,true)
			if key=="armor.sash":line(Vector2(5,-3),Vector2(14,9),WHITE,4)
		"armor.apron","armor.aegis","armor.mantle":
			var tint:Color={"armor.apron":OAK,"armor.aegis":STEEL,"armor.mantle":WHITE}[key]
			shape([-8,-14,0,-10,8,-14,15,12,0,16,-15,12],tint)
			line(Vector2(-8,-5),Vector2(8,-5),SAND,3)
			if key=="armor.apron":shape([-6,0,6,0,6,8,-6,8],SAND)
			if key=="armor.aegis":shape([0,-3,8,2,0,13,-8,2],MINT)
			if key=="armor.mantle":disk(Vector2(0,-5),4,CORAL)
		"armor.gloves","armor.laces","armor.scout":
			for i in [-1,1]:
				line(Vector2(6*i,-13),Vector2(6*i,7),MINT if key=="armor.scout" else OAK,9)
				if key=="armor.gloves":disk(Vector2(6*i,9),6,SAND)
				elif key=="armor.laces":line(Vector2(6*i,7),Vector2(15*i,12),SAND,8)
				for k in 3:line(Vector2(2*i,-10+k*5),Vector2(10*i,-7+k*5),WHITE,1.8)
		"armor.cap","armor.helm":
			draw_arc(o,12,PI,TAU,18,STEEL if key=="armor.helm" else MINT,7,true)
			line(Vector2(-15,0),Vector2(15,0),SAND,4)
			if key=="armor.helm":line(Vector2(0,-14),Vector2(0,9),WHITE,5)
		"armor.scale","armor.mail","armor.gambeson":
			var cloth:Color={"armor.scale":MINT,"armor.mail":STEEL,"armor.gambeson":SAND}[key]
			shape([-8,-14,0,-8,8,-14,16,-8,11,-2,10,12,0,15,-10,12,-11,-2,-16,-8],cloth)
			for y in [-4,2,8]:
				for x in [-6,0,6]:draw_arc(Vector2(x,y),3,0,PI,6,SEA,1.6,true)
		"armor.gauntlets","armor.sandals","armor.sabatons":
			var tint:=OAK if key=="armor.sandals" else STEEL
			for i in [-1,1]:
				line(Vector2(6*i,-13),Vector2(6*i,7),tint,9)
				if key=="armor.gauntlets":disk(Vector2(6*i,9),6,WHITE)
				else:line(Vector2(6*i,7),Vector2(15*i,12),tint,8)
				line(Vector2(2*i,-5),Vector2(10*i,-5),SAND,3)
		"letter":
			shape([-17,-11,17,-11,17,11,-17,11],SAND)
			shape([-17,11,-2,-1,2,-1,17,11],WHITE.darkened(.1))
			shape([-17,-11,17,-11,0,4],OAK)
			shape([-17,-11,17,-11,0,1],WHITE)
			disk(Vector2(0,2),5,Color("9b363f"))
			disk(Vector2(-1,1),3,CORAL)
		"board":
			shape([-17,3, 4,-13, 16,-7, 14,-1, -7,15, -17,9],OAK)
			shape([-17,3, 4,-13, 16,-7, -7,9],SAND)
			line(Vector2(-10,3),Vector2(3,-7),OAK,2)
			line(Vector2(-7,5),Vector2(8,-6),OAK,1.5)
			line(Vector2(-6,9),Vector2(-7,14),WHITE,2)
		"white_hide","hide":
			var tone := WHITE if key=="white_hide" else OAK
			shape([-8,-15, -4,-12, 4,-12, 8,-15, 16,-9, 10,-4, 10,6, 16,12, 9,16, 6,12, 0,15, -6,12, -9,16, -16,12, -10,6, -10,-4, -16,-9],tone)
			shape([0,-12, 7,-9, 4,-6, 7,6, 4,10, 0,12],tone.darkened(.24))
			line(Vector2(-8,-8),Vector2(-6,8),tone.lightened(.38),2)
		"heart_shard":
			shape([-9,-13,-3,-9,3,-13,15,-8,14,2,1,17,-15,2,-14,-7],CORAL.darkened(.24))
			shape([-6,-9,1,-13,6,-2,1,14,-4,2],Color("d491e7"))
			line(Vector2(0,-8),Vector2(1,6),WHITE,2)
		"bone":
			line(Vector2(-9,10),Vector2(9,-10),WHITE,6)
			for p: Vector2 in [Vector2(-12,7),Vector2(-7,12),Vector2(12,-7),Vector2(7,-12)]:
				disk(p,4,WHITE)
				disk(p-Vector2(1,1),1.6,SAND)
		"horn":
			for k in [-1,1]:
				line(Vector2(k*2,13),Vector2(k*13,-2),OAK,5)
				line(Vector2(k*13,-2),Vector2(k*14,-12),SAND,3)
				line(Vector2(k*10,1),Vector2(k*6,-14),SAND,3)
				line(Vector2(k*13,-2),Vector2(k*17,-6),WHITE,2)
		"fang":
			shape([-12,16,-4,3,-4,-10,11,-10,10,-3,4,7],WHITE)
			shape([-12,16,5,0,7,-10,11,-10,10,-3,4,7],SAND)
			line(Vector2(-5,-11),Vector2(10,-12),OAK,7)
		"sinew":
			for i in 3:
				draw_arc(Vector2(i*5-13,-7),14,.2,1.62,12,CORAL.lightened(i*.17),3,true)
				line(Vector2(i*5-13,7),Vector2(i*5-14,13),SAND,2)
		"fat":
			shape([-16,6,-12,-8,6,-14,14,-8,16,7,0,13],SAND)
			shape([-16,6,-12,-8,6,-14,14,-8,0,1],WHITE)
			line(Vector2(-12,6),Vector2(2,9),OAK,2)
		"feather":
			shape([-7,8,-8,-5,0,-13,15,-17,12,-7,6,-1,11,-3,5,4],MINT)
			line(Vector2(-13,15),Vector2(9,-11),WHITE,2)
		"scale":
			for p: Vector2 in [Vector2(-6,2),Vector2(6,2),Vector2(0,-6)]:
				disk(p,9,Color("308b9d"))
				draw_arc(p,9,0,PI,16,MINT,2,true)
				disk(p-Vector2.ONE*3,2,WHITE)
		"shirt","armor.cuirass_leather":
			var c := Color("8798ce") if key=="shirt" else OAK
			shape([-8,-14,-3,-11,3,-11,8,-14,18,-6,13,0,9,-3,10,14,-10,14,-9,-3,-13,0,-18,-6],c)
			shape([-4,-12,4,-12,0,-5],SEA)
			if key!="shirt":
				shape([-11,-5,0,-3,11,-5,8,3,0,7,-8,3],c.darkened(.35))
				line(Vector2(0,-4),Vector2(0,6),SAND)
				line(Vector2(-10,10),Vector2(10,10),WHITE,2)
		"armor.hood","armor.cloak":
			disk(Vector2(0,-5),11,Color("a798db"))
			shape([-10,-9,10,-9,16,12,5,10,0,14,-5,10,-16,12],Color("a798db"))
			if key=="armor.hood":
				disk(Vector2(0,-2),8,SEA)
				disk(Vector2(0,10),2.5,SAND)
			else:
				shape([-8,-7,0,3,11,-6,0,-2],Color("473f72"))
				line(Vector2(-3,3),Vector2(-8,9),Color("473f72"))
		"armor.bracers","armor.greaves_iron","boots":
			for sx in [-1,1]:
				var c := STEEL if key=="armor.greaves_iron" else OAK
				shape([sx*3,-12,sx*13,-12,sx*11,10,sx*4,10],c)
				line(Vector2(sx*4,-9),Vector2(sx*12,-9),SAND,4)
				if key=="boots":
					line(Vector2(sx*6,11),Vector2(sx*15,11),c,7)
					line(Vector2(sx*6,14),Vector2(sx*15,14),SAND,2)
				elif key=="armor.greaves_iron":
					disk(Vector2(sx*8,-11),6,c.lightened(.35))
					line(Vector2(sx*8,-6),Vector2(sx*7,8),WHITE,2)
				else:
					line(Vector2(sx*4,-2),Vector2(sx*12,4),WHITE,2)
					line(Vector2(sx*4,7),Vector2(sx*11,7),SAND,3)
		"armor.pauldrons_leather":
			for sx in [-1,1]:
				for i in 3:
					line(Vector2(sx*(4+i*2),-7+i*7),Vector2(sx*(11+i*2),-11+i*8),OAK,7)
					disk(Vector2(sx*(9+i*2),-8+i*7),1.7,SAND)
		"bag.field","bag.frame","bag.pouch","bag.satchel","bag.creel":
			var c: Color = {"bag.field":OAK,"bag.frame":MINT,"bag.pouch":SAND,"bag.satchel":CORAL,"bag.creel":STEEL}[key]
			var a := -5 if key in ["bag.satchel","bag.pouch"] else -11
			draw_arc(Vector2(0,a),8,-PI,0,16,c,3,true)
			draw_rect(Rect2(-12,a,24,13-a),c.darkened(.18))
			shape([-12,a,12,a,11,0,0,5,-11,0],c)
			if key=="bag.frame":
				for x in [-14,14]:
					line(Vector2(x,-12),Vector2(x,13),STEEL,3)
			elif key=="bag.creel":
				for y in [2,6,10]:
					line(Vector2(-12,y),Vector2(12,y),SAND,2)
			elif key=="bag.satchel":
				line(Vector2(-12,8),Vector2(11,-9),SAND,3)
			elif key=="bag.pouch":
				line(Vector2(-17,-6),Vector2(17,-6),OAK,5)
			disk(Vector2(0,3),3,WHITE)
		"meat":
			line(Vector2(1,0),Vector2(11,-11),WHITE,5)
			disk(Vector2(11,-11),4,SAND)
			disk(Vector2(-4,4),11,CORAL)
			draw_arc(Vector2(-4,4),8,2.8,4.9,12,WHITE,2,true)
		"bait":
			draw_arc(Vector2(-6,0),7,PI*.5,PI*2,18,CORAL,5,true)
			draw_arc(Vector2(8,0),7,0,PI,12,CORAL,5,true)
			disk(Vector2(-6,7),2,WHITE)
		"spinner":
			shape([0,-17,8,-10,7,-2,0,6,-7,-2,-8,-10],SAND)
			line(Vector2(-4,-10),Vector2(0,-1),WHITE)
			line(Vector2(0,4),Vector2(0,13),CORAL,4)
			draw_arc(Vector2(0,8),7,0,PI,14,STEEL,2,true)
		"resin":
			shape([-11,5,-9,-1,0,-17,9,-1,11,5,6,13,0,15,-6,13],Color("dc743a"))
			draw_arc(Vector2(0,5),7,0,PI,16,SAND,3,true)
			disk(Vector2(-4,1),2,WHITE)
		"shell":
			shape([-16,-5,-9,-12,0,-14,9,-12,16,-5,13,2,5,12,-5,12,-13,2],WHITE)
			for k in [-2,-1,0,1,2]:
				line(Vector2(k*6,-10+abs(k)*2),Vector2(k*2,9),CORAL,2)
		"quartz":
			shape([-13,-2,-4,-16,3,-14,3,-8,13,-13,9,11,-5,16],Color("a998dd"))
			line(Vector2(-4,-10),Vector2(-2,11),WHITE)
			line(Vector2(8,-6),Vector2(5,9),STEEL)
		"wood","logging":
			for i in 2:
				var p := Vector2(-9,1+8*i)
				line(p,p+Vector2(18,-9),OAK,9)
				line(p+Vector2(0,-3),p+Vector2(18,-12),SAND,2)
				disk(p,4.5,SAND)
				disk(p,2,OAK)
		"handle","ash_haft","ash":
			line(Vector2(-9,13),Vector2(9,-13),Color("562f22"),13 if key=="ash" else 8)
			line(Vector2(-9,12),Vector2(8,-14),Color("dbad6c"),10 if key=="ash" else 6)
			line(Vector2(-6,6),Vector2(7,-14),WHITE,1.5)
			if key in ["handle","ash_haft"]:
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
		"stone","mining":
			var color := STEEL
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
			if key=="perch":
				shape([-4,-8,0,-16,7,-8],tint)
				for x in [-3,2]:
					line(Vector2(x,-6),Vector2(x+2,2),SEA,2)
			elif key=="trout":
				for x in [0,6,11]:
					disk(Vector2(x,4),1.7,WHITE)
			elif key=="moonfish":
				draw_arc(Vector2(9,-11),5,0.0,4.1,18,WHITE,2,true)
			elif key=="mullet":
				line(Vector2(-4,3),Vector2(11,3),SEA,2)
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
			if key in ["axe","pick"] and grade in [0,1,2]:
				var c: Color = [SAND,Color("b49b94"),STEEL][grade]
				line(Vector2(-11,13),Vector2(9,-12),OAK.lightened(.2) if grade==0 else OAK.darkened(.1*grade),5)
				if key=="axe":
					if grade==0:
						shape([2,-16,9,-13,16,-5,10,1,-2,-9],c)
					elif grade==1:
						shape([-1,-9,1,-16,8,-16,16,-7,15,0,8,2],c)
					else:
						shape([-2,-11,3,-17,13,-12,18,-13,17,-4,11,3,3,4,7,-4],c)
						line(Vector2(17,-5),Vector2(10,2),WHITE,3)
				else:
					if grade==0:
						shape([-2,-17,8,-12,15,-7,15,6,9,-4,-4,-10],c)
					elif grade==1:
						shape([-12,-13,-9,-20,3,-14,11,-10,15,-2,15,6,7,-5],c)
					else:
						shape([-14,-11,-6,-18,6,-17,15,-8,17,2,13,11,10,-2,2,-10,-6,-13],c)
						line(Vector2(-6,-17),Vector2(4,-15),WHITE,2)
				for i in grade+1:
					line(Vector2(-2-i*2,-8+i*2),Vector2(5-i*2,-1+i*2),MINT if grade==2 else WHITE,1.7)
			elif key=="spear":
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
		"lab","elixir.focus","elixir.focus.prime","elixir.tide","elixir.tide.prime","elixir.hearth","elixir.hearth.prime","elixir.edge","elixir.edge.prime","elixir.sap","elixir.sap.prime","elixir.moon","elixir.moon.prime":
			const Liquid := preload("res://modules/game/alembic.gd")
			var c := MINT if key=="lab" else Color(Liquid.COLOR[Liquid.KINDS.find(key.get_slice(".",1))])
			line(Vector2(0,-14),Vector2(0,0),STEEL,10)
			disk(Vector2(0,4),13,STEEL)
			disk(Vector2(0,5),10,c)
			line(Vector2(-6,-14),Vector2(6,-14),SAND,5)
			disk(Vector2(-5,1),2.5,WHITE)
			if key.ends_with(".prime"):
				shape([12,-17,14,-11,19,-9,14,-7,12,-2,10,-7,5,-9,10,-11],SAND)
			if key=="lab":
				line(Vector2(2,-14),Vector2(16,-9),SAND)
				line(Vector2(16,-9),Vector2(16,3),SAND)
		"press":
			draw_rect(Rect2(-13,-12,26,25),STEEL,false,4)
			line(Vector2(-12,10),Vector2(12,10),OAK,8)
			line(Vector2(0,-17),Vector2(0,1),SAND,6)
			line(Vector2(-8,1),Vector2(8,1),SAND,4)
		"fine_iron":
			shape([-16,3,-10,-6,9,-11,16,-5,16,5,-8,12,-16,8],SEA)
			shape([-16,3,-10,-6,9,-11,16,-5,-5,2],MINT)
			line(Vector2(-5,3),Vector2(15,-3),WHITE,2)
			line(Vector2(5,-9),Vector2(10,4),WHITE,3)
		"steel":
			shape([-16,3,-10,-6,9,-11,16,-5,16,5,-8,12,-16,8],STEEL)
			shape([-16,3,-10,-6,9,-11,16,-5,-5,2],WHITE)
			line(Vector2(-5,3),Vector2(15,-3),SEA,2)
			line(Vector2(1,-10),Vector2(5,-3),MINT,3)
		"heartwood":
			line(Vector2(-10,14),Vector2(12,-13),OAK,10)
			line(Vector2(-12,12),Vector2(10,-15),SAND)
			for i in 3:
				line(Vector2(-12+i*4,7-i*4),Vector2(-4+i*4,13-i*4),MINT,3)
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
		"supper","stew","broth":
			if key=="supper":
				shape([7,-5,15,-14,15,-3],MINT)
			draw_arc(o,12,0,PI,18,CORAL,6,true)
			line(Vector2(-14,0),Vector2(14,0),SAND,4)
			for x: int in [-6,0,6]:
				line(Vector2(x,-4),Vector2(x+2,-11),WHITE,2)
		"flask","spring":
			line(Vector2(0,-13),Vector2(0,-5),SAND,10)
			disk(Vector2(0,3),11,MINT if key=="spring" else OAK)
			draw_arc(o+Vector2(0,3),11,0,TAU,24,SAND,2,true)
		"wrap":
			line(Vector2(-12,6),Vector2(12,-6),WHITE,15)
			line(Vector2(0,-7),Vector2(0,7),CORAL,4)
			line(Vector2(-7,0),Vector2(7,0),CORAL,4)
		"seal_mine","seal_crypt":
			shape([-9,15,0,-14,9,15,0,9],CORAL)
			disk(Vector2(0,-3),10,SAND)
			disk(Vector2(0,-3),6,MINT if key=="seal_crypt" else OAK)
		"fiber":
			for i in 3:
				draw_arc(o,5+i*4,-1.8,3.8,24,SAND,2,true)
			disk(Vector2(6,-8),4,CORAL)
		"hands":
			line(Vector2(-7,10),Vector2(5,-3),OAK,11)
			for i in 4:
				line(Vector2(i*3-6,2),Vector2(i*6-10,-10-i%2*4),SAND,4)
			line(Vector2(-8,7),Vector2(-14,-2),SAND,4)
		"fists","animals":
			disk(Vector2(0,5),8,SAND)
			for i in 4:
				disk(Vector2(-11+7*i,-6-3*sin(i*PI/3)),3.3,WHITE)
		_:
			fallback = true
			if key not in unseen and unseen.size()<48:
				unseen[key] = true
			poly([Vector2(5,-15),Vector2(7,6),Vector2(-5,15),Vector2(-7,-6)],MINT)
			disk(o,3,SEA)

const Catalogue := preload("res://modules/game/catalog.gd")

func edge() -> void:
	var w:Dictionary=Catalogue.Arsenal.WEAPONS[key]
	var kind:=Catalogue.Arsenal.family(key)
	var ink: Color={"медь":CORAL,"кость":SAND,"камень":Color("858599"),"железо":STEEL}.get(w.material,WHITE)
	if key in Catalogue.Arsenal.RELICS:ink=MINT
	if key in Catalogue.Arsenal.HEIRLOOMS:ink=Color("f7c156")
	if key=="nameless_sword":ink=Color("e1aaff")
	if kind=="bow":
		draw_arc(Vector2(-11,0),18,-1.47,1.47,14,SAND,4,true)
		line(Vector2(-10,-18),Vector2(-10,18),WHITE,2)
		line(Vector2(-14,0),Vector2(16,0),WHITE,2)
		shape([16,0,9,-4,9,4],CORAL)
	elif kind=="shield":
		shape([-12,-16,12,-16,11,8,0,18,-11,8],SAND)
		shape([-9,-13,9,-13,8,7,0,14,-8,7],OAK)
		line(Vector2(0,-14),Vector2(0,14),SAND,3)
		disk(Vector2(0,-2),5,ink)
		if key=="rim_shield":draw_arc(Vector2.ZERO,14,0,TAU,20,CORAL,3,true)
	else:
		line(Vector2(-14,14),Vector2(8,-8),OAK,5)
		match kind:
			"battleaxe":shape([-6,-16,10,-16,17,-4,15,9,10,4,0,-6,-10,-10],ink)
			"warpick":shape([-5,-16,8,-14,17,-4,16,6,9,-3,1,-9,-8,-10],ink)
			"maul":shape([0,-19,18,-2,10,7,-9,-10],ink)
			"spear":shape([1,-3,5,-12,16,-16,12,-5,3,-1],ink)
			"sabre":
				shape([-8,3,7,-6,16,-16,15,-5,8,2,-4,8],ink)
				draw_arc(Vector2(-6,7),7,-.36,2.1,10,SAND,2,true)
			"dirk":shape([-10,2,9,-11,3,5,-3,8],ink)
			_:shape([-8,4,10,-15,16,-16,14,-10,-3,9],ink)
		if kind in ["sabre","dirk","sword"]:line(Vector2(-12,1),Vector2(0,13),SAND)
		line(Vector2(-14,14),Vector2(-10,10),SAND,2)
