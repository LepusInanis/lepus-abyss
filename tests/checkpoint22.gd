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
		var expected:=Vector2(data.position[0],data.position[1])
		if data.get("visit") and data.visit.schema==1:
			# A legacy visit parked the overworld avatar at the gate. Check the
			# independent local room position after migration into the open world.
			var visit:Dictionary=data.visit
			var origin:=Slot.Journey.District.restore(visit)
			assert(origin and origin.city and origin.walk.room and not g.visit)
			assert(g.town.walk.room==visit.building and g.town.walk.level==visit.floor)
			assert(is_equal_approx(g.town.walk.progress,visit.progress))
			var old_room:Transform3D=origin.transforms[visit.building]
			var new_room:Transform3D=g.town.transforms[visit.building]
			var point:Vector3=new_room*(old_room.affine_inverse()*origin.walk.position)
			expected=g.island.land.CITY+Vector2(point.x,point.z)
		assert(g.position.distance_to(expected)<.001)
		assert(absf(data.time-g.clock)<.0001)
		print("Checkpoint22 schema ",data.version," primary position ",g.position," clock ",g.clock)
	print("Checkpoint22 OK ",paths.size())
	quit()
