class_name CLTools
extends RefCounted
## Hand tools. Each tool is built in its own space: grip at the origin, shaft along +Y.
## `hold` is the transform under the hand bone (BoneAttachment3D on hand_r) that makes the
## tool sit correctly for every animation of CLHumanoidAnims.
## Tiers follow the ore list of the visual library: 0 stone, 1 copper, 2 iron, 3 gold, 4 abyssite.

const TOOLS := [&"axe", &"pickaxe", &"shovel", &"hoe", &"fishing_rod", &"hammer", &"watering_can", &"seed_pouch"]
const TIERS := ["stone", "copper", "iron", "gold", "abyssite"]
const TIER_HEAD := [Color(0.55, 0.55, 0.58), Color(0.80, 0.48, 0.28), Color(0.62, 0.65, 0.70), Color(0.95, 0.78, 0.30), Color(0.30, 0.20, 0.45)]
const TIER_HANDLE := [Color(0.50, 0.36, 0.22), Color(0.56, 0.38, 0.22), Color(0.45, 0.30, 0.19), Color(0.40, 0.25, 0.16), Color(0.14, 0.12, 0.17)]
const GRIP := Color(0.30, 0.20, 0.14)

static var _cache := {}


static func hold(tool: StringName) -> Transform3D:
	match tool:
		&"fishing_rod":
			return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(115.0)), Vector3(0, -0.05, 0.0))
		&"watering_can":
			return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(50.0)), Vector3(0, -0.05, 0.0))
		&"seed_pouch":
			return Transform3D(Basis.IDENTITY, Vector3(0, -0.06, 0.02))
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(160.0)), Vector3(0, -0.05, 0.0))


## Local position of the fishing rod tip (for the line), in tool space.
const ROD_TIP := Vector3(0, 1.45, 0)


static func get_mesh(tool: StringName, tier := 1, lod := 0) -> ArrayMesh:
	tier = clampi(tier, 0, TIERS.size() - 1)
	lod = clampi(lod, 0, 1)
	var key := "%s|%d|%d" % [tool, tier, lod]
	if not _cache.has(key):
		var b := build(tool, tier, lod)
		var m := b.commit(CLMaterials.body(), false)
		m.resource_name = "cl_tool_" + key
		_cache[key] = m
	return _cache[key]


static func build(tool: StringName, tier: int, lod: int) -> CLMeshBuilder:
	var b := CLMeshBuilder.new(null, hash(["cl_tool", tool, tier, lod]))
	b.shade = 0.04
	var head: Color = TIER_HEAD[tier]
	var wood: Color = TIER_HANDLE[tier]
	var sides := 6 if lod == 0 else 4
	var glow := tier == 4
	match tool:
		&"axe":
			_shaft(b, -0.1, 0.6, 0.022, wood, sides)
			if tier == 0:
				b.box(Vector3(0, 0.52, -0.06), Vector3(0.05, 0.12, 0.14), head)
				b.box(Vector3(0, 0.52, 0.0), Vector3(0.06, 0.06, 0.05), GRIP)
			else:
				b.box(Vector3(0, 0.52, -0.02), Vector3(0.045, 0.08, 0.09), head.darkened(0.15))
				var pts := [Vector3(0, 0.45, -0.06), Vector3(0, 0.59, -0.06), Vector3(0, 0.64, -0.21), Vector3(0, 0.40, -0.21)]
				for sx in [-1.0, 1.0]:
					var o := Vector3(0.012 * sx, 0, 0)
					b.flat(PackedVector3Array([pts[0] + o, pts[1] + o, pts[2], pts[3]]), head, head.darkened(0.1))
				b.tube(PackedVector3Array([pts[3], pts[2]]), [0.004, 0.004], [head.lightened(0.35)], 4, false, false)
			if glow:
				_gem(b, Vector3(0, 0.52, 0.03))
		&"pickaxe":
			_shaft(b, -0.1, 0.62, 0.022, wood, sides)
			var p := PackedVector3Array([Vector3(0, 0.5, -0.27), Vector3(0, 0.575, -0.12), Vector3(0, 0.6, 0), Vector3(0, 0.575, 0.12), Vector3(0, 0.5, 0.27)])
			b.tube(p, [0.004, 0.026, 0.034, 0.026, 0.004], [head.lightened(0.2), head, head.darkened(0.15), head, head.lightened(0.2)], sides, false, false)
			if glow:
				_gem(b, Vector3(0, 0.6, 0.0))
		&"shovel":
			_shaft(b, -0.35, 0.55, 0.022, wood, sides)
			b.tube(PackedVector3Array([Vector3(-0.06, -0.36, 0), Vector3(0.06, -0.36, 0)]), [0.018, 0.018], [GRIP], sides, true, true)
			b.box(Vector3(0, 0.6, 0.0), Vector3(0.05, 0.1, 0.04), head.darkened(0.2))
			var c := 0.035
			var s := [Vector3(-0.1, 0.62, c), Vector3(0.1, 0.62, c), Vector3(0.09, 0.82, 0.0), Vector3(0.0, 0.88, -0.01), Vector3(-0.09, 0.82, 0.0)]
			b.flat(PackedVector3Array(s), head, head.darkened(0.12))
		&"hoe":
			_shaft(b, -0.2, 0.78, 0.02, wood, sides)
			b.box(Vector3(0, 0.78, -0.03), Vector3(0.04, 0.05, 0.07), head.darkened(0.2))
			var hb := [Vector3(-0.08, 0.8, -0.06), Vector3(0.08, 0.8, -0.06), Vector3(0.08, 0.7, -0.15), Vector3(-0.08, 0.7, -0.15)]
			b.flat(PackedVector3Array(hb), head, head.darkened(0.12))
		&"hammer":
			_shaft(b, -0.08, 0.3, 0.018, wood, sides)
			b.box(Vector3(0, 0.3, 0.0), Vector3(0.05, 0.05, 0.16), head, Basis.IDENTITY, head.lightened(0.1))
			b.box(Vector3(0, 0.3, 0.09), Vector3(0.06, 0.06, 0.03), head.darkened(0.15))
		&"fishing_rod":
			var rod := PackedVector3Array([Vector3(0, -0.22, 0), Vector3(0, 0.1, 0), Vector3(0, 0.7, 0), ROD_TIP])
			b.tube(rod, [0.02, 0.016, 0.01, 0.004], [GRIP, wood, wood.lightened(0.1), wood.lightened(0.2)], sides, true, true)
			b.tube(PackedVector3Array([Vector3(0, 0.04, 0.03), Vector3(0, 0.04, 0.07)]), [0.035, 0.035], [head], 8 if lod == 0 else 5, true, true)
			if lod == 0:
				for y in [0.45, 0.85, 1.2]:
					b.tube(PackedVector3Array([Vector3(0, y, 0.0), Vector3(0, y, 0.025)]), [0.006, 0.006], [head], 4, true, true)
		&"watering_can":
			var col := head if tier > 0 else Color(0.42, 0.58, 0.62)
			b.tube(PackedVector3Array([Vector3(0, -0.3, -0.02), Vector3(0, -0.12, -0.02)]), [0.1, 0.095], [col.darkened(0.15), col], 10 if lod == 0 else 6, true, true)
			b.tube(PackedVector3Array([Vector3(0, -0.12, -0.02), Vector3(0, -0.06, 0.0), Vector3(0, -0.12, 0.08)]), [0.012, 0.014, 0.012], [col.darkened(0.2)], 5, true, true, [], Vector3.RIGHT)
			b.tube(PackedVector3Array([Vector3(0, -0.26, 0.07), Vector3(0, -0.17, 0.2), Vector3(0, -0.12, 0.27)]), [0.024, 0.016, 0.012], [col, col, col.lightened(0.1)], 5, false, true)
			b.ellipsoid(Vector3(0, -0.115, 0.285), Vector3(0.03, 0.02, 0.03), 6, 3, col.darkened(0.1), col)
		&"seed_pouch":
			var sack := Color(0.80, 0.70, 0.50)
			b.ellipsoid(Vector3(0, -0.07, 0), Vector3(0.06, 0.07, 0.055), 8 if lod == 0 else 5, 4 if lod == 0 else 3, sack.darkened(0.1), sack, Basis.IDENTITY, [], 0.8)
			b.tube(PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, 0.03, 0)]), [0.022, 0.03], [sack.darkened(0.15)], 6, false, true)
			b.tube(PackedVector3Array([Vector3(0, -0.005, 0), Vector3(0, 0.005, 0)]), [0.026, 0.026], [Color(0.75, 0.25, 0.2)], 6, false, false)
	return b


static func _shaft(b: CLMeshBuilder, y0: float, y1: float, r: float, col: Color, sides: int) -> void:
	b.tube(PackedVector3Array([Vector3(0, y0, 0), Vector3(0, (y0 + y1) * 0.5, 0), Vector3(0, y1, 0)]), [r * 1.1, r, r * 0.95], [col.darkened(0.12), col, col.lightened(0.05)], sides, true, true)
	b.tube(PackedVector3Array([Vector3(0, y0, 0), Vector3(0, y0 + 0.1, 0)]), [r * 1.25, r * 1.2], [GRIP], sides, true, true)


static func _gem(b: CLMeshBuilder, p: Vector3) -> void:
	b.glow = 1.0
	b.ellipsoid(p, Vector3(0.018, 0.024, 0.018), 5, 3, Color(0.62, 0.38, 0.98), Color(0.82, 0.62, 1.0))
	b.glow = 0.0
