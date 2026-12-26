extends SceneTree
## Check synthetic soak profiles separately from wall-time route coverage.
const Slot := preload("res://modules/core/save_slot.gd")

func _initialize() -> void:
	var paths := OS.get_cmdline_user_args()
	assert(paths)
	for path:String in paths:
		var slot:=Slot.new(path)
		var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
		var g:=slot.read_game()
		assert(g and not slot.recovered and data.version>=12)
		assert(g.position.distance_to(Vector2(data.position[0],data.position[1]))<.001)
		assert(absf(data.time-g.clock)<.0001)
		print("Checkpoint22 schema ",data.version," primary position ",g.position," clock ",g.clock)
	print("Checkpoint22 OK ",paths.size())
	quit()
