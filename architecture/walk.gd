extends RefCounted
## Local floor plans, X/Z in metres. The door faces local +Z.
const PLANS := {
	"cottage": Vector2(5.9, 5.1),
	"townhouse": Vector2(5.44, 5.75),
	"guild": Vector2(8.4, 7.55),
	"tavern": Vector2(7.88, 6.22),
	"forge": Vector2(5.83, 5.24),
	"fishery": Vector2(6.72, 5.16),
	"workshop": Vector2(5.89, 5.09),
	"warehouse": Vector2(7.67, 7.87)
}
const PAD := .185
var homes: Array[Dictionary] = []
var posts: Array[Vector3] = []
var counters: Array[Transform3D] = []
var position := Vector3(0, 0, 3.73)
var room := ""
var approach := ""


func register(id: String, root: Node3D):
	if PLANS.has(id):
		var half: Vector2 = PLANS[id] * .5
		homes.append(
			{
				"id": id,
				"inv": root.transform.affine_inverse(),
				"half": half,
				"door": 1.19 if id in ["warehouse", "guild"] else .77
			}
		)
	elif id in ["produce", "apothecary"]:
		counters.append(root.transform.affine_inverse())
	elif id in ["grove", "lamp_post", "barrel", "crate"]:
		posts.append(root.position)


func blocked(p: Vector3) -> bool:
	if absf(p.x) > 23 or absf(p.z) > 22 or p.length_squared() < 6.71:
		return true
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
		if absf(z) < d + .32 and absf(absf(x) - w) < .33:
			return true
		if absf(x) < w + .31:
			if absf(z + d) < .35:
				return true
			if absf(z - d) < .34 and absf(x) > home.door - PAD:
				return true
			if absf(z) < d:
				# Dining table and benches, shelves, bedding and shop counters.
				if absf(x) < 1.12 and absf(z - .32) < 1.18:
					return true
				if x < -w + 2.74 and z < -d + 1.0:
					return true
				if Vector2(x + .7 * w, z - .75).length() < .54:
					return true
				if home.id in ["townhouse", "cottage"]:
					if x > w - 2.25 and z < 3.15 - d:
						return true
				elif home.id == "warehouse":
					if x > -.05 and absf(z + .68 * d) < .61:
						return true
				elif x > .04 * w and x < .94 * w and absf(z + .4 * d) < .69:
					return true
			elif z < d + 1.93 and x < -1.0 and home.id != "fishery":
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
		var along_z := position + Vector3(0, 0, step.z)
		if not blocked(along_z):
			position = along_z
	locate()


func locate():
	var last_approach := approach
	room = ""
	approach = ""
	for home in homes:
		var q: Vector3 = home.inv * position
		if absf(q.x) < home.half.x and absf(q.z) <= home.half.y:
			room = home.id
			approach = room
			return
		var reach := 1.34 if last_approach != home.id else 1.54
		if absf(q.x) < home.door + .28 and q.z > home.half.y and q.z < home.half.y + reach:
			approach = home.id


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
