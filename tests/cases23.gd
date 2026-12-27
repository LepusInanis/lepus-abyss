extends SceneTree

func _initialize()->void:
	var route:=preload("res://tests/apprentice23.gd").new()
	route.play()
	quit(int(route.failures>0))
