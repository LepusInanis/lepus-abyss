extends SceneTree


## Run standalone or as res://tests/architecture_contract.gd in a copy of Game Core.
func _initialize():
	run.call_deferred()


func run():
	var prefix := (
		"res://architecture/"
		if FileAccess.file_exists("res://architecture/rooms/manifest.json")
		else "res://"
	)
	var api = load(prefix + "foundation.gd").new()
	var regions = null
	if ResourceLoader.exists("res://modules/game/regions.gd"):
		regions = load("res://modules/game/regions.gd").new()
		regions.zones.assign(api.region_zones())
		for point in [Vector2.ZERO, Vector2(27, 0), Vector2(29, 28)]:
			for action in ["gather", "fish"]:
				assert(not regions.allowed(action, point))
			for action in ["trade", "craft"]:
				assert(regions.allowed(action, point))
		assert(regions.allowed("gather", Vector2(31, 0)))
		print("Game Core Regions: town, perimeter and professions OK")
	for id in api.exteriors:
		for suffix in ["", ".far"]:
			assert(ResourceLoader.exists(api.visual_path("arch." + id + suffix, 0.)))
	for module in api.catalog.modules.values():
		assert(ResourceLoader.exists(prefix + module.path))
	var ids := {}
	var stations := 0
	var flights := 0
	var floors := 0
	for view in api.district_views():
		assert(not ids.has(view.id))
		ids[view.id] = true
		var building := Node3D.new()
		root.add_child(building)
		building.transform = Transform3D(
			Basis(Vector3.UP, view.yaw).scaled(Vector3.ONE * view.scale), view.origin
		)
		var inside := Node3D.new()
		building.add_child(inside)
		var kit := {"inside": inside, "id": view.id}
		var records: Array = api.region_stations(view)
		if regions:
			regions.stations.assign(records)
		for floor_data in view.floors:
			floors += 1
			api.sync(kit, floor_data.id, true, null)
			var body = api.make_collision(building, view.id, floor_data.id)
			assert(is_equal_approx(body.position.y, floor_data.elevation) and body.get_child_count() > 5)
			for record in records:
				if record.floor != floor_data.id:
					continue
				var marker: Marker3D = inside.get_child(record.floor).get_node(record.id)
				var point := Vector2(marker.global_position.x, marker.global_position.z)
				assert(point.is_equal_approx(record.at))
				assert(is_equal_approx(marker.get_meta("radius") * view.scale, record.radius))
				if regions:
					assert(regions.at_station(record.kind, point, record.floor))
					assert(not regions.at_station(record.kind, point, record.floor + 1))
				stations += 1
		for portal in view.portals:
			if portal.id == "stairs":
				flights += 1
				assert(portal.from == 0 and portal.to == 1 and portal.steps > 0)
				assert(is_equal_approx(portal.exit.y, view.floors[1].elevation))
				assert(portal.at.z > portal.exit.z)
			else:
				assert(portal.from == 0 and portal.to == -1 and portal.exit.z > portal.at.z)
		api.sync(kit, -1, true, null)
		assert(inside.get_child_count() == 0)
		building.free()
	assert(ids.size() == 8 and flights == 4 and floors == 12 and stations == 20)
	print("Architecture contract OK: 8 buildings, 12 floors, 4 stairways, 20 stations")
	quit()
