extends SceneTree
# Bake distance to the nearest street centre. World units, no colour data.
const LANES:=[[-35,0,24,0],[0,-15,0,14],[-17,-7,16,-9],[-20,9,22,8],[-23.7,-26,-24,0],[-24,-18,-7,-8],[0,14,-14,20],[0,14,11,22],[15,-10,17,8],[-13,-6,-13,8],[-27,14,27,14],[-7,-30,-7,-8],[7,-29,7,-8],[20,-19,28,-19]]
const SIZE:=1024
func _initialize()->void:
	var bytes:=PackedByteArray()
	bytes.resize(SIZE*SIZE)
	bytes.fill(255)
	for lane:Array in LANES:
		var a:=Vector2(lane[0],lane[1])
		var b:=Vector2(lane[2],lane[3])
		var rect:=Rect2(a,Vector2.ZERO).expand(b).grow(3.2)
		var lo:=((rect.position/68.+Vector2(.5,.5))*SIZE).floor()
		var hi:=((rect.end/68.+Vector2(.5,.5))*SIZE).ceil()
		for y in range(maxi(0,lo.y),mini(SIZE,hi.y)):
			for x in range(maxi(0,lo.x),mini(SIZE,hi.x)):
				var p:=(Vector2(x+.5,y+.5)/SIZE-Vector2(.5,.5))*68.
				var d:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
				var i:int=y*SIZE+x
				bytes[i]=mini(bytes[i],roundi(d*80))
	var field:=Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_L8,bytes)
	quit(field.save_png("res://modules/world/lanes.png"))
