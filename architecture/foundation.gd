extends "architecture.gd"
## Game Core 0.5.0 building.view, generated from the same data as sync and make_collision.
## All positions in a building view are local to the unscaled building unless noted.
const STATION_KINDS := {
	"cooking": "fire", "fabrication": "bench", "smithing": "forge", "smelting": "furnace"
}


func building_view(id: String, origin: Vector3, yaw: float, scale: float) -> Dictionary:
	if not catalog.homes.has(id) or scale <= 0.:
		return {}
	var plan: Dictionary = catalog.homes[id]
	var extent := Vector2(plan.width, plan.depth)
	var floors: Array[Dictionary] = []
	var solids: Array[Dictionary] = []
	var stations: Array[Dictionary] = []
	for level in plan.floors.size():
		var floor_data: Dictionary = plan.floors[level]
		var elevation: float = plan.base + floor_data.offset
		floors.append(
			{
				"id": level,
				"asset": floor_data.asset,
				"use": floor_data.use,
				"elevation": elevation,
				"bounds": Rect2(-extent * .5, extent),
				"height": floor_data.ceiling
			}
		)
		for item in floor_data.solids:
			var r: Array = item.rect
			var size := Vector2(r[2], r[3])
			solids.append(
				{"id": item.id, "floor": level, "bounds": Rect2(Vector2(r[0], r[1]) - size * .5, size)}
			)
		for station in floor_data.stations:
			var a: Array = station.anchor
			stations.append(
				{
					"id": station.id,
					"kind": STATION_KINDS.get(station.profession, station.profession),
					"profession": station.profession,
					"floor": level,
					"radius": station.radius,
					"at": Vector3(a[0], elevation + a[1], a[2])
				}
			)
	var portals: Array[Dictionary] = [
		{
			"id": "door",
			"from": 0,
			"to": -1,
			"width": plan.door,
			"height": plan.lintel,
			"at": Vector3(0, plan.base, plan.depth * .5),
			"exit": Vector3(0, 0, plan.depth * .5 + 1.78)
		}
	]
	if plan.has("stairs"):
		var st: Dictionary = plan.stairs
		portals.append(
			{
				"id": "stairs",
				"from": 0,
				"to": 1,
				"at": Vector3(st.x, plan.base, st.front),
				"exit": Vector3(st.x, plan.base + st.rise, st.back),
				"width": st.width,
				"steps": st.steps,
				"landing": st.landing
			}
		)
	return {
		"region": zones.id,
		"id": id,
		"origin": origin,
		"yaw": yaw,
		"scale": scale,
		"floors": floors,
		"solids": solids,
		"portals": portals,
		"stations": stations,
		"lights": []
	}


func district_views() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row in zones.buildings:
		result.append(
			building_view(row[0], Vector3(row[1], 0, row[2]), deg_to_rad(row[3]), zones.building_scale)
		)
	return result


## Regions.at_station consumes XZ coordinates and radii in the district frame.
func region_stations(view: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for station in view.stations:
		var point: Vector3 = view.origin + Basis(Vector3.UP, view.yaw) * (station.at * view.scale)
		var record: Dictionary = station.duplicate()
		record.building = view.id
		record.at = Vector2(point.x, point.z)
		record.radius *= view.scale
		result.append(record)
	return result


## The two C02 polygons are axis-aligned rectangles. Do not broaden arbitrary polygons.
func region_zones() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for area in zones.areas:
		if area.natural_harvest:
			continue
		var corners := PackedVector2Array()
		for vertex in area.polygon_xz:
			corners.append(Vector2(vertex[0], vertex[1]))
		var bounds := Rect2(corners[0], Vector2.ZERO)
		for corner in corners:
			bounds = bounds.expand(corner)
		assert(corners.size() == 4 and corners.has(bounds.position) and corners.has(bounds.end))
		assert(
			(
				corners.has(Vector2(bounds.position.x, bounds.end.y))
				and corners.has(Vector2(bounds.end.x, bounds.position.y))
			)
		)
		# Rect2 excludes the right/bottom edge. Include the protected perimeter too.
		bounds.size += Vector2.ONE * .00001
		result.append({"id": area.id, "bounds": bounds, "denied": ["gather", "fish"], "exceptions": []})
	return result
