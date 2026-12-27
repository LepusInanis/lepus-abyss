extends SceneTree
const Island=preload("res://modules/world/island.gd")
func _initialize()->void:
	var w:=Island.new("Посвящение",3,true)
	var dry:=0
	var deposits:=0
	var mats:={}
	for x in range(-89,-5):
		w.heights.clear()
		for z in range(-42,42):
			for i in range(x*12,x*12+12):
				for j in range(z*12,z*12+12):
					if w.ground(Vector2(i+0.5,j+0.5))>=Island.SHORE:dry+=1
			for d:Array in Island.Land.deposits(w,Vector2i(x,z)):
				mats[d[1]]=mats.get(d[1],0)+1
				deposits+=1
	print("Mainland 1008 x 1008 m · dry cells ",dry," · deposits ",deposits," ",mats)
	quit()
