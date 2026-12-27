extends RefCounted
## Local floor plans, X/Z in metres. The door faces local +Z.
var open_world := false
var plans: Dictionary
var level := 0
var elevation := 0.
var climbing := false
var progress := 0.
var radius := .32
var stature := 2.2
var current: Dictionary = {}
var homes: Array[Dictionary] = []
var private_lots:Array[Rect2]=[]
var posts: Array[Vector3] = []
var counters: Array[Transform3D] = []
var position := Vector3(0, 0, 3.73)
var room := ""
var approach := ""


func register(id: String, root: Node3D):
	if plans.has(id):
		var plan: Dictionary = plans[id]
		var half: Vector2 = Vector2(plan.width, plan.depth) * .5
		homes.append(
			{
				"id": id,
				"inv": root.transform.affine_inverse(),
				"half": half,
				"door": plan.door / 2,
				"plan": plan,
				"scale": root.scale.x
			}
		)
	elif id in ["produce", "apothecary"]:
		counters.append(root.transform.affine_inverse())
	elif id in ["grove", "lamp_post", "barrel", "crate"]:
		posts.append(root.position)


func blocked(p: Vector3) -> bool:
	if (not open_world and (absf(p.x) > 23 or absf(p.z) > 22)) or p.length_squared() < 6.71:
		return true
	if private_lots:
		var at:=Vector2(p.x,p.z)
		for lot:Rect2 in private_lots:
			if lot.grow(radius).has_point(at):return true
	for point in posts:
		if point.distance_squared_to(p) < .49:
			return true
	for transform in counters:
		var pt: Vector3 = transform * p
		if absf(pt.x) < 2.07 and absf(pt.z) < 1.46:
			return true
	for home in homes:
		var q: Vector3 = home.inv * p
		var x := q.x
		var z := q.z
		var w: float = home.half.x
		var d: float = home.half.y
		var pad: float = radius / home.scale
		var margin := pad + .124
		if absf(z) < d + margin and absf(absf(x) - w) < margin:
			return true
		if absf(x) < w + margin:
			if absf(z + d) < margin:
				return true
			var storey: int = level if room == home.id else 0
			if (
				absf(z - d) < margin
				and (
					storey != 0
					or absf(x) > home.door - pad - .055
					or stature > home.plan.lintel * home.scale
				)
			):
				return true
			if absf(z) < d:
				var plan: Dictionary = home.plan.floors[storey]
				if stature > plan.ceiling * home.scale:
					return true
				for item in plan.solids:
					var rect: Array = item.rect
					if absf(x - rect[0]) < rect[2] * .5 + pad and absf(z - rect[1]) < rect[3] * .5 + pad:
						return true
				if home.plan.has("stairs"):
					var st: Dictionary = home.plan.stairs
					var dx: float = absf(x - st.x)
					# Enclose both sides of the stairwell. Each landing has a single entry.
					if absf(z) < st.front + pad + .045 and absf(dx - st.width / 2) < pad + .05:
						return true
					if dx < st.width / 2 and not climbing:
						if storey == 0 and z < st.front - .14 and z > st.back - pad:
							return true
						if storey == 1 and z > st.back + .14 and z < st.front + pad:
							return true
			elif (not private_lots or z> -d) and z < d + 1.93 and x < -1.0 and home.id != "fishery":
				return true
			elif home.id == "fishery" and absf(z - d - 1.86) < .75 and x < -.68:
				return true
			elif home.id == "guild" and absf(z - d - 1.56) < .53 and absf(absf(x) - 1.91) < .53:
				return true
		if (
			home.id in ["forge", "workshop", "warehouse"]
			and x > w
			and x < w + 4
			and absf(z - .49) < d + .31
		):
			return true
	return false


func move(delta: Vector3):
	# Substeps prevent crossing a thin wall even after a stalled frame.
	var steps := maxi(1, ceili(delta.length() / .095))
	for i in steps:
		var step := delta / steps
		var along_x := position + Vector3(step.x, 0, 0)
		if not blocked(along_x):
			position = along_x
			track_flight()
		var along_z := position + Vector3(0, 0, step.z)
		if not blocked(along_z):
			position = along_z
			track_flight()
	locate()


func track_flight():
	if current.is_empty() or not current.plan.has("stairs"):
		return
	var q: Vector3 = current.inv * position
	var st: Dictionary = current.plan.stairs
	if absf(q.x - st.x) > st.width * .5:
		return
	if climbing or (q.z < st.front and q.z > st.back):
		progress = clampf((st.front - q.z) / (st.front - st.back), 0., 1.)
		climbing = progress > 0. and progress < 1.
		level = int(progress >= .83)
		elevation = progress * st.rise * current.scale


func locate():
	var previous := room
	var last_approach := approach
	room = ""
	approach = ""
	for home in homes:
		var q: Vector3 = home.inv * position
		if absf(q.x) < home.half.x and absf(q.z) <= home.half.y:
			room = home.id
			approach = room
			current = home
			if previous != room:
				reset_floor()
			track_flight()
			return
		var reach := 1.34 if last_approach != home.id else 1.54
		if absf(q.x) < home.door + .28 and q.z > home.half.y and q.z < home.half.y + reach:
			approach = home.id

	current = {}
	reset_floor()


func reset_floor():
	level = 0
	elevation = 0
	climbing = false
	progress = 0


func stair_target() -> Vector3:
	var st: Dictionary = current.plan.stairs
	return (
		current.inv.affine_inverse()
		* Vector3(
			st.x, current.plan.base + level * st.rise, st.front + .42 if level == 0 else st.back - .42
		)
	)


# Draw the threshold and place the visitor using the same scaled transform as collisions.
func doorway(outward: float, across := 0.0) -> Vector3:
	for house in homes:
		if house.id == room:
			return house.inv.affine_inverse() * Vector3(across, .21, house.half.y + outward)
	return position


func leave_room() -> bool:
	if room.is_empty():
		return false
	var outside := doorway(1.78)
	outside.y = 0
	if blocked(outside):
		return false
	position = outside
	locate()
	return true
