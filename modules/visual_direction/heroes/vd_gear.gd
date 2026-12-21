class_name VDGear
extends RefCounted
## Bags, armour and carried weapons for the three races (TASK-ART-010, stage 3).
##
## Bags and armour are skinned to the hero's own rig and fitted to the race and build (torso,
## arm, leg and skull sizes come from the same profile as the body), so they bend with the body
## in every clip. Everything a hero wears is merged into ONE mesh per LOD (one extra draw call per
## visible LOD, however many items). Weapons stay separate rigid meshes from the weapon library
## on sockets (hand, belt, back), so drawing / stowing swaps no geometry.
##
##   VDGear.ITEMS["bag.field"]                      # def: name, slot, kind, grams, slots ...
##   var meshes := VDGear.build_set(look, ["bag.field", "armor.cloak"])   # [LOD0, LOD1]
##   hero.wear(["bag.field", "bag.pouch", "armor.helm_iron"])            # VDHero
##   hero.set_weapon(&"weapon.sword_iron", false)                       # stowed on the belt
##
## Item ids follow the TASK-013 snapshot ("bag.field" in slot "back"). Grams, slots and limits
## here are DEMO values for the visual prototype, not game balance.
##
## Race checks the TASK-013 brief asks for: horns under the helmet (horn openings with rims),
## lepus ears through the hood / helmet (ear slits), the draconid tail under the cloak (a tail
## slit), the shield and two-handed weapons on the back over the backpack, belt bags at the hips.

const REVISION := 1
## Equipment slots (TASK-013 "gear" container) -> Russian name.
const SLOTS := {
	&"back": "Спина (рюкзак)", &"belt_l": "Пояс слева", &"belt_r": "Пояс справа", &"extra": "Доп. сумка",
	&"profession": "Проф. сумка", &"head": "Голова", &"shoulders": "Плечи", &"chest": "Торс",
	&"arms": "Руки", &"legs": "Ноги", &"cloak": "Плащ",
}
## Bag kinds as TASK-013 container kinds.
const BAG_KINDS := {&"backpack": "Основной рюкзак", &"belt": "Поясная сумка", &"extra": "Дополнительная сумка",
	&"profession": "Профессиональная сумка"}

## Item defs (DEMO numbers). bag: kind, slots, max_grams (carry limit it adds), accepts
## (categories, empty = any). armour: material, tier. All: name, slot, grams, quality, rarity.
const ITEMS := {
	"bag.field": {"name": "Полевой рюкзак", "slot": &"back", "kind": &"backpack", "slots": 8, "max_grams": 24000, "grams": 900, "accepts": []},
	"bag.frame": {"name": "Рамный рюкзак путешественника", "slot": &"back", "kind": &"backpack", "slots": 14, "max_grams": 36000, "grams": 2400, "accepts": []},
	"bag.pouch": {"name": "Поясной кошель", "slot": &"belt_l", "kind": &"belt", "slots": 2, "max_grams": 1500, "grams": 150, "accepts": []},
	"bag.belt_satchel": {"name": "Поясная сумка", "slot": &"belt_r", "kind": &"belt", "slots": 4, "max_grams": 3000, "grams": 300, "accepts": []},
	"bag.satchel": {"name": "Наплечная сумка", "slot": &"extra", "kind": &"extra", "slots": 6, "max_grams": 9000, "grams": 600, "accepts": []},
	"bag.herbalist": {"name": "Сумка травника", "slot": &"profession", "kind": &"profession", "slots": 10, "max_grams": 4000, "grams": 400, "accepts": [&"plants", &"seeds"]},
	"bag.creel": {"name": "Рыбацкая корзина", "slot": &"profession", "kind": &"profession", "slots": 8, "max_grams": 9000, "grams": 1100, "accepts": [&"fish", &"bait"]},
	"bag.tool_roll": {"name": "Свёрток инструментов", "slot": &"profession", "kind": &"profession", "slots": 6, "max_grams": 7000, "grams": 700, "accepts": [&"tools"]},
	"bag.quiver": {"name": "Набедренный колчан", "slot": &"profession", "kind": &"profession", "slots": 3, "max_grams": 2500, "grams": 450, "accepts": [&"ammo"]},
	"armor.hood": {"name": "Шерстяной капюшон", "slot": &"head", "material": &"wool", "tier": 0, "grams": 350},
	"armor.helm_iron": {"name": "Железный шлем", "slot": &"head", "material": &"iron", "tier": 2, "grams": 1800},
	"armor.pauldrons_leather": {"name": "Кожаные наплечники", "slot": &"shoulders", "material": &"leather", "tier": 1, "grams": 700},
	"armor.pauldrons_iron": {"name": "Железные наплечники", "slot": &"shoulders", "material": &"iron", "tier": 2, "grams": 2200},
	"armor.cuirass_leather": {"name": "Кожаный нагрудник", "slot": &"chest", "material": &"leather", "tier": 1, "grams": 2600},
	"armor.cuirass_iron": {"name": "Железная кираса", "slot": &"chest", "material": &"iron", "tier": 2, "grams": 7400},
	"armor.bracers": {"name": "Кожаные наручи", "slot": &"arms", "material": &"leather", "tier": 1, "grams": 400},
	"armor.greaves_iron": {"name": "Железные поножи", "slot": &"legs", "material": &"iron", "tier": 2, "grams": 2100},
	"armor.cloak": {"name": "Дорожный плащ", "slot": &"cloak", "material": &"wool", "tier": 0, "grams": 1300},
}
## Carried weapons: def id -> [weapon-library kind, material, variant]. Where they rest when
## stowed follows the weapon class: 1h / dagger -> left hip, 2h / spear / bow -> back, shield ->
## back (over the backpack, if any).
const WEAPONS := {
	&"weapon.sword_iron": [&"sword", &"iron", 1], &"weapon.dagger_copper": [&"dagger", &"copper", 1],
	&"weapon.club_wood": [&"club", &"wood", 1], &"weapon.axe_iron": [&"battle_axe", &"iron", 0],
	&"weapon.hammer_stone": [&"war_hammer", &"stone", 2], &"weapon.spear_iron": [&"spear", &"iron", 0],
	&"weapon.bow_wood": [&"bow", &"wood", 1], &"weapon.shield_wood": [&"shield", &"wood", 0],
	&"weapon.shield_iron": [&"shield", &"iron", 1],
}
const WEAPON_NAMES := {
	&"weapon.sword_iron": "Железный меч", &"weapon.dagger_copper": "Медный кинжал", &"weapon.club_wood": "Дубина",
	&"weapon.axe_iron": "Боевой топор", &"weapon.hammer_stone": "Каменный молот", &"weapon.spear_iron": "Копьё",
	&"weapon.bow_wood": "Охотничий лук", &"weapon.shield_wood": "Деревянный щит", &"weapon.shield_iron": "Железный щит",
}
## Demo kits for galleries and the preview.
const KITS := {
	&"traveller": ["bag.field", "bag.pouch", "armor.cloak", "armor.hood"],
	&"warrior": ["armor.helm_iron", "armor.pauldrons_iron", "armor.cuirass_iron", "armor.bracers", "armor.greaves_iron", "bag.pouch"],
	&"hunter": ["armor.cuirass_leather", "armor.pauldrons_leather", "armor.bracers", "bag.quiver", "bag.belt_satchel"],
	&"naturalist": ["bag.frame", "bag.herbalist", "bag.satchel", "armor.hood"],
	&"angler": ["bag.creel", "bag.satchel", "bag.pouch"],
	&"crafter": ["bag.tool_roll", "bag.belt_satchel", "armor.cuirass_leather"],
}
const KIT_NAMES := {&"traveller": "Путник", &"warrior": "Воин", &"hunter": "Охотник", &"naturalist": "Натуралист",
	&"angler": "Рыбак", &"crafter": "Ремесленник"}
const KIT_WEAPONS := {&"warrior": [&"weapon.sword_iron", &"weapon.shield_iron"], &"hunter": [&"weapon.bow_wood", &"weapon.dagger_copper"],
	&"traveller": [&"weapon.spear_iron"], &"crafter": [&"weapon.hammer_stone"]}
## LOD visibility (metres). Small pieces vanish beyond the second range; big silhouettes
## (backpacks, cloak, cuirass) keep LOD1 to any distance.
const LOD_RANGES := [9.0, 26.0]
const BIG := ["bag.field", "bag.frame", "armor.cloak", "armor.cuirass_leather", "armor.cuirass_iron", "bag.creel"]

const C_CANVAS := Color("a3946f")
const C_LEATHER := Color("6e4b31")
const C_LEATHER_D := Color("4a3324")
const C_WOOL := Color("5b4c40")
const C_IRON := Color("7f868f")
const C_IRON_D := Color("545a62")
const C_BRASS := Color("b48f4c")
const C_ROPE := Color("c0a676")
const C_WICKER := Color("b08a52")

static var _cache := {}


static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func slot_of(id: String) -> StringName:
	return StringName(ITEMS.get(id, {}).get("slot", &""))


static func is_bag(id: String) -> bool:
	return ITEMS.get(id, {}).has("kind")


## Keeps one item per slot (the last one wins), drops unknown ids, keeps the order.
static func normalize(ids: Array) -> Array:
	var by_slot := {}
	for id in ids:
		var s := String(id)
		if ITEMS.has(s):
			by_slot[slot_of(s)] = s
	var out := []
	for id in ids:
		var s := String(id)
		if ITEMS.has(s) and by_slot.get(slot_of(s)) == s and s not in out:
			out.append(s)
	return out


## Total grams of worn items (TASK-013: equipment counts towards the carried mass).
static func grams(ids: Array) -> int:
	var g := 0
	for id in normalize(ids):
		g += int(ITEMS[id].grams)
	return g


## One merged skinned mesh per LOD for everything in `ids` on this appearance (cached).
static func build_set(look: Dictionary, ids: Array) -> Array:
	var items := normalize(ids)
	var race := StringName(look.get("race", "lepus"))
	var key := "%s|%.2f|%d|%d|%s" % [race, float(look.get("build", 0.5)), int(look.get("ears", 0)), int(look.get("horns", 0)), ",".join(items)]
	if _cache.has(key):
		return _cache[key]
	var out := []
	for lod in 2:
		var b := _Fit.new(look, lod)
		for id in items:
			b.build(id)
		out.append(b.m.commit(CLMaterials.body(), true) if not b.m.is_empty() else null)
	_cache[key] = out
	return out


## Icon mesh of one item (LOD0, only one piece of a pair), on the default human.
static func icon_mesh(id: String) -> ArrayMesh:
	var b := _Fit.new(VDRaces.default_appearance(&"human"), 0)
	b.one_side = true
	b.build(id)
	return b.m.commit(CLMaterials.body(), false)


static func triangles(mesh: ArrayMesh) -> int:
	if mesh == null:
		return 0
	var n := 0
	for s in mesh.get_surface_count():
		n += (mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


static func clear_cache() -> void:
	_cache.clear()


static func cache_size() -> int:
	return _cache.size()


## Where a stowed weapon rests: [socket id, Transform3D in socket space]. `pack` is the depth
## of a worn backpack (back items move out over it).
static func stow(weapon_id: StringName, pack := 0.0) -> Array:
	var w: Array = WEAPONS.get(weapon_id, [&"sword", &"iron", 0])
	var cls: StringName = WeaponLibrary.info(w[0]).get("class", &"1h")
	match cls:
		&"1h", &"dagger":
			# hanging on the left hip, point down and slightly back
			return [&"belt_l", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(196.0)) * Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(0.03, 0.0, -0.02))]
		&"shield":
			# shield face is +X in weapon space: turn it to look out of the back (-Z)
			return [&"back", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -0.04, -0.05 - pack))]
		_:
			# diagonal across the back, grip low on the right
			var b := Basis(Vector3.FORWARD, deg_to_rad(-38.0))
			var drop := 0.36 if w[0] == &"spear" else 0.24
			return [&"back", Transform3D(b, Vector3(-0.1, -drop, -0.02 - pack - (0.05 if pack > 0.0 else 0.0)))]


## Grip in the hand: [socket id, Transform3D]. Shields go to the left hand.
static func hold(weapon_id: StringName) -> Array:
	var w: Array = WEAPONS.get(weapon_id, [&"sword", &"iron", 0])
	if w[0] == &"shield":
		return [&"hand_l", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, 0.06, 0.06))]   # face forward
	if w[0] == &"bow":
		return [&"hand_l", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(12.0)), Vector3(0, 0.0, 0.02))]
	# ready grip: the blade / head points forward and a little up
	return [&"hand_r", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(68.0 if w[0] != &"spear" else 80.0)), Vector3(0, 0.0, 0.0))]


## Depth of the worn backpack (for stow()).
static func pack_depth(ids: Array) -> float:
	if "bag.frame" in ids:
		return 0.2
	if "bag.field" in ids:
		return 0.15
	return 0.0


# ======================================================================= fitted builder

class _Fit:
	var look: Dictionary
	var lod := 0
	var id: StringName
	var rig: CLRig
	var m: CLMeshBuilder
	var w := 1.0     ## race width
	var tk := 1.0    ## build thickness
	var seg := 12    ## ring sides
	var one_side := false   ## icons: only the left piece of pairs
	var d: Dictionary

	func _init(p_look: Dictionary, p_lod: int) -> void:
		look = p_look
		lod = p_lod
		id = StringName(look.get("race", "lepus"))
		rig = VDRaces.rig(id)
		d = VDRaces.get_def(id)
		m = CLMeshBuilder.new(rig, 31 + p_lod)
		m.shade = 0.05
		w = {&"lepus": 0.92, &"human": 1.0, &"draconid": 1.13}[id]
		tk = lerpf(0.88, 1.17, float(look.get("build", 0.5)))
		seg = 12 if lod == 0 else 7

	func P(b: StringName) -> Vector3:
		return rig.pos(b)

	## Torso half extents (x, z) and centre z at height y (same profile as the body loft).
	func torso(y: float) -> Vector3:
		var hy := P(&"hips").y
		var sy := P(&"spine").y
		var cy := P(&"chest").y
		var shy := P(&"upper_arm_l").y
		var ys := [hy - 0.1, hy - 0.02, sy + 0.03, sy + 0.1, cy + 0.03, shy - 0.06]
		var rr := [Vector3(0.15, 0.115, -0.012), Vector3(0.158, 0.118, -0.008), Vector3(0.133, 0.098, 0.0),
			Vector3(0.142, 0.104, 0.006), Vector3(0.165, 0.115, 0.014), Vector3(0.178, 0.108, 0.01)]
		if id == &"lepus":
			rr[3] = Vector3(0.15, 0.115, 0.006)
		var r: Vector3 = rr[0]
		if y >= float(ys[ys.size() - 1]):
			r = rr[rr.size() - 1]
		else:
			for i in range(1, ys.size()):
				if y < float(ys[i]):
					var t := inverse_lerp(float(ys[i - 1]), float(ys[i]), y)
					r = (rr[i - 1] as Vector3).lerp(rr[i], clampf(t, 0.0, 1.0))
					break
		return Vector3(r.x * w * tk, r.y * tk, r.z)

	## Binding of torso height y: [bone_a, bone_b, weight_b].
	func tbind(y: float) -> Array:
		var hy := P(&"hips").y
		var sy := P(&"spine").y
		var cy := P(&"chest").y
		if y >= cy:
			return [&"chest", &"chest", 0.0]
		if y >= sy:
			return [&"spine", &"chest", inverse_lerp(sy, cy, y)]
		if y >= hy:
			return [&"hips", &"spine", inverse_lerp(hy, sy, y) * 0.8]
		return [&"hips", &"hips", 0.0]

	func vb(b: Array) -> Array:
		m.blend(b[0], b[1], b[2])
		return m._binding()

	## Grid of rows (Array of PackedVector3Array, same length), per-row binding and colour.
	## Outer faces point away from `axis(y)`; double = also the inner side (colour darkened).
	func grid(rows: Array, binds: Array, cols: Array, closed: bool, double := false, skip := Callable()) -> void:
		var bb := []
		for b in binds:
			bb.append(vb(b))
		var nc: int = (rows[0] as PackedVector3Array).size()
		var last := nc if closed else nc - 1
		for r in rows.size() - 1:
			var ra: PackedVector3Array = rows[r]
			var rb2: PackedVector3Array = rows[r + 1]
			var ca: Color = cols[mini(r, cols.size() - 1)]
			var cb: Color = cols[mini(r + 1, cols.size() - 1)]
			for s in last:
				if skip.is_valid() and skip.call(r, s):
					continue
				var s1 := (s + 1) % nc
				var a := ra[s]
				var b := ra[s1]
				var c := rb2[s1]
				var dd := rb2[s]
				var mid := (a + b + c + dd) * 0.25
				var inside := Vector3(0, mid.y, torso(mid.y).z)
				var outv := mid + (mid - inside)
				m._vbind = [bb[r], bb[r], bb[r + 1]]
				m.tri_out(a, b, c, inside, ca, ca, cb)
				m._vbind = [bb[r], bb[r + 1], bb[r + 1]]
				m.tri_out(a, c, dd, inside, ca, cb, cb)
				if double:
					var ia := ca.darkened(0.35)
					var ib := cb.darkened(0.35)
					m._vbind = [bb[r], bb[r], bb[r + 1]]
					m.tri_out(a, b, c, outv, ia, ia, ib)
					m._vbind = [bb[r], bb[r + 1], bb[r + 1]]
					m.tri_out(a, c, dd, outv, ia, ib, ib)
		m._vbind = []

	## Part of an ellipsoid surface (lat -90..90, lon 0 = +X, 90 = +Z front), optional inner side.
	func shell(c: Vector3, r: Vector3, lat0: float, lat1: float, lon0: float, lon1: float, segs: int, rings: int,
			col_a: Color, col_b: Color, double := false, basis := Basis.IDENTITY) -> void:
		var g := []
		for i in rings + 1:
			var la := deg_to_rad(lerpf(lat0, lat1, float(i) / rings))
			var row := []
			for j in segs + 1:
				var lo := deg_to_rad(lerpf(lon0, lon1, float(j) / segs))
				row.append(c + basis * Vector3(cos(lo) * cos(la) * r.x, sin(la) * r.y, sin(lo) * cos(la) * r.z))
			g.append(row)
		for i in rings:
			var ca := col_a.lerp(col_b, float(i) / rings)
			var cb := col_a.lerp(col_b, float(i + 1) / rings)
			for j in segs:
				var a: Vector3 = g[i][j]
				var b: Vector3 = g[i][j + 1]
				var cc: Vector3 = g[i + 1][j + 1]
				var dd: Vector3 = g[i + 1][j]
				m.tri_out(a, b, cc, c, ca, ca, cb)
				m.tri_out(a, cc, dd, c, ca, cb, cb)
				if double:
					var o := c + ((a + cc) * 0.5 - c) * 3.0
					m.tri_out(a, b, cc, o, ca.darkened(0.4), ca.darkened(0.4), cb.darkened(0.4))
					m.tri_out(a, cc, dd, o, ca.darkened(0.4), cb.darkened(0.4), cb.darkened(0.4))

	## Soft box-like bag: an ellipsoid squashed towards a box (n = roundness), on the current bone.
	func sack(c: Vector3, r: Vector3, col_a: Color, col_b: Color, basis := Basis.IDENTITY) -> void:
		var segs := 10 if lod == 0 else 6
		var rings := 6 if lod == 0 else 4
		m.ellipsoid(c, r, segs, rings, col_a, col_b, basis, [], 0.75)

	func strap(points: Array, binds: Array, col: Color, width := 0.02, thick := 0.006) -> void:
		var pts := PackedVector3Array(points)
		var radii := []
		var cols := []
		for i in pts.size():
			radii.append(Vector2(width, thick))
			cols.append(col)
		m.tube(pts, radii, cols, 4, false, false, binds, Vector3.UP)

	func build(item_id: String) -> void:
		match item_id:
			"bag.field": _backpack(false)
			"bag.frame": _backpack(true)
			"bag.pouch": _pouch(1.0, 0.85)
			"bag.belt_satchel": _pouch(-1.0, 1.25)
			"bag.satchel": _satchel()
			"bag.herbalist": _herbalist()
			"bag.creel": _creel()
			"bag.tool_roll": _tool_roll()
			"bag.quiver": _quiver()
			"armor.hood": _hood()
			"armor.helm_iron": _helm()
			"armor.pauldrons_leather": _pauldrons(false)
			"armor.pauldrons_iron": _pauldrons(true)
			"armor.cuirass_leather": _cuirass(false)
			"armor.cuirass_iron": _cuirass(true)
			"armor.bracers": _bracers()
			"armor.greaves_iron": _greaves()
			"armor.cloak": _cloak()

	# -------------------------------------------------------------- bags

	func _backpack(frame: bool) -> void:
		var cy := P(&"chest").y
		var shy := P(&"upper_arm_l").y
		var sy := P(&"spine").y
		var t := torso(cy + 0.03)
		var back := t.z - t.y
		var depth := 0.085 if not frame else 0.1
		var c := Vector3(0, cy + (0.0 if not frame else 0.03), back - depth * 0.95)
		var size := Vector3(0.13 * w, 0.165, depth) if not frame else Vector3(0.15 * w, 0.21, depth)
		m.bone(&"chest")
		sack(c, size, C_CANVAS.darkened(0.12), C_CANVAS)
		# top flap and buckle straps
		m.ellipsoid(c + Vector3(0, size.y * 0.72, 0.006), Vector3(size.x * 1.02, size.y * 0.32, size.z * 1.06), 10 if lod == 0 else 6, 3, C_LEATHER, C_LEATHER.lightened(0.06), Basis.IDENTITY, [], 0.4)
		if lod == 0:
			for sx in [-0.45, 0.45]:
				m.box(c + Vector3(size.x * sx, size.y * 0.32, -size.z * 0.98), Vector3(0.018, 0.12, 0.006), C_LEATHER_D)
				m.box(c + Vector3(size.x * sx, size.y * 0.27, -size.z * 1.0), Vector3(0.022, 0.016, 0.008), C_BRASS)
			# front pocket
			m.ellipsoid(c + Vector3(0, -size.y * 0.35, -size.z * 0.92), Vector3(size.x * 0.62, size.y * 0.34, 0.03), 8, 4, C_CANVAS.darkened(0.2), C_CANVAS.darkened(0.08))
		if frame:
			# wooden frame, bedroll on top, pot on the side
			var fc := C_LEATHER.lightened(0.1)
			for sx in [-1.0, 1.0]:
				m.box(c + Vector3(size.x * 1.02 * sx, 0.0, 0.0), Vector3(0.022, size.y * 2.3, 0.022), Color("7a5a3a"))
			m.box(c + Vector3(0, -size.y * 1.08, 0), Vector3(size.x * 2.2, 0.022, 0.022), Color("7a5a3a"))
			var roll := PackedVector3Array([c + Vector3(-size.x * 1.15, size.y * 1.18, 0.01), c + Vector3(size.x * 1.15, size.y * 1.18, 0.01)])
			m.tube(roll, [0.05, 0.05], [Color("5e6b4f"), Color("5e6b4f")], 8 if lod == 0 else 5)
			if lod == 0:
				for sx in [-0.6, 0.6]:
					m.tube(PackedVector3Array([c + Vector3(size.x * sx, size.y * 1.18 - 0.052, 0.01), c + Vector3(size.x * sx, size.y * 1.18 + 0.052, 0.012)]), [0.054, 0.054], [fc, fc], 6, false, false)
				m.tube(PackedVector3Array([c + Vector3(size.x * 1.1, -size.y * 0.45, -0.02), c + Vector3(size.x * 1.1, -size.y * 0.2, -0.02)]), [0.045, 0.045], [C_IRON_D, C_IRON], 8)
		# shoulder straps: back top -> over the shoulder -> down the chest -> under the arm
		var front := torso(cy + 0.03)
		var fz := front.z + front.y * 1.04 + 0.006
		var wz := torso(sy + 0.05)
		for sx in [-1.0, 1.0]:
			var x: float = 0.075 * w * sx
			var pts := [c + Vector3(x, size.y * 0.8, depth * 0.4), Vector3(x * 1.05, shy + 0.035, back * 0.3), Vector3(x * 1.15, shy + 0.01, 0.03),
				Vector3(x * 1.2, cy + 0.06, fz), Vector3(x * 1.45, cy - 0.04, fz - 0.01), Vector3(sx * front.x * 0.95, cy - 0.06, front.z),
				Vector3(sx * front.x * 0.9, cy - 0.07, back + 0.02), c + Vector3(size.x * 0.8 * sx, -size.y * 0.75, depth * 0.6)]
			var binds := []
			for p in pts:
				binds.append([&"chest", &"chest", 0.0])
			strap(pts, binds, C_LEATHER_D, 0.019 * w, 0.006)

	func _belt_point(side: float, ang: float, drop: float, out := 0.022) -> Vector3:
		# point on the belt line (spine + 0.03) at angle ang (0 = side, 90 = front), pushed out
		var y := P(&"spine").y + 0.03 - drop
		var hy := P(&"hips").y
		var t := torso(maxf(y, hy - 0.02))
		var hem := 0.17 * w * tk if y < P(&"spine").y - 0.02 else 0.0
		var a := deg_to_rad(ang)
		var rx := maxf(t.x, hem)
		var rz := maxf(t.y, hem * 0.74)
		return Vector3(cos(a) * (rx + out) * side, y, t.z + sin(a) * (rz + out))

	func _pouch(side: float, scale_k: float) -> void:
		var c := _belt_point(side, 38.0, 0.06 * scale_k, 0.024 * scale_k)
		m.bone(&"hips")
		var n := Vector3(c.x, 0, c.z - torso(c.y).z).normalized()
		var basis := Basis(Vector3.UP, atan2(n.x, n.z))
		var r := Vector3(0.042, 0.052, 0.024) * scale_k
		if scale_k > 1.0:
			# belt satchel: a stiff box with a rounded lid, lighter leather
			m.box(c, Vector3(r.x * 1.9, r.y * 1.7, r.z * 1.9), Color("8a5f3c"), basis, Color("9a6c46"))
		else:
			sack(c, r, C_LEATHER.darkened(0.08), C_LEATHER, basis)
		m.ellipsoid(c + basis * Vector3(0, r.y * 0.55, 0.004), Vector3(r.x * 1.04, r.y * 0.42, r.z * 1.1), 8 if lod == 0 else 5, 3, C_LEATHER_D, C_LEATHER_D.lightened(0.05), basis, [], 0.3)
		if lod == 0:
			m.ellipsoid(c + basis * Vector3(0, r.y * 0.25, r.z * 1.05), Vector3(0.008, 0.008, 0.004), 6, 3, C_BRASS, C_BRASS.lightened(0.15), basis)
			m.box(c + basis * Vector3(0, r.y * 1.05, -r.z * 0.2), Vector3(r.x * 0.5, 0.03, 0.008), C_LEATHER_D, basis)
		# the belt itself under the pouches (only once)

	func _satchel() -> void:
		# hangs on the right hip, strap over the left shoulder
		var hy := P(&"hips").y
		var cy := P(&"chest").y
		var shy := P(&"upper_arm_l").y
		var sy := P(&"spine").y
		var c := _belt_point(-1.0, -18.0, 0.14, 0.05)
		var r := Vector3(0.026, 0.075, 0.095)
		m.bone(&"hips")
		var basis := Basis(Vector3.UP, deg_to_rad(-8.0))
		sack(c, r, C_CANVAS.darkened(0.28), C_CANVAS.darkened(0.12), basis)
		m.ellipsoid(c + Vector3(-0.004, r.y * 0.45, 0), Vector3(r.x * 1.15, r.y * 0.55, r.z * 1.04), 8 if lod == 0 else 5, 3, C_LEATHER, C_LEATHER.lightened(0.05), basis, [], 0.3)
		var ft := torso(cy + 0.03)
		var fw := torso(sy + 0.03)
		var front := ft.z + ft.y * 1.05 + 0.008
		var back := ft.z - ft.y - 0.008
		var pts := [c + Vector3(-0.01, r.y * 0.8, 0.07), Vector3(-fw.x * 0.75, sy + 0.02, fw.z + fw.y + 0.012), Vector3(0.0, cy - 0.02, front),
			Vector3(ft.x * 0.55, cy + 0.07, front - 0.01), Vector3(0.09 * w, shy + 0.035, 0.0), Vector3(ft.x * 0.55, cy + 0.05, back),
			Vector3(0.0, cy - 0.03, back), Vector3(-fw.x * 0.75, sy + 0.0, fw.z - fw.y - 0.012), c + Vector3(-0.01, r.y * 0.8, -0.07)]
		var binds := []
		for p in pts:
			binds.append(tbind((p as Vector3).y))
		binds[0] = [&"hips", &"hips", 0.0]
		binds[binds.size() - 1] = [&"hips", &"hips", 0.0]
		strap(pts, binds, C_LEATHER_D, 0.016, 0.005)

	func _hip_back(side: float) -> Vector3:
		return _belt_point(side, -55.0, 0.08, 0.04)

	func _herbalist() -> void:
		var c := _hip_back(1.0)
		var r := Vector3(0.07, 0.065, 0.04)
		var n := Vector3(c.x, 0, c.z - torso(c.y).z).normalized()
		var basis := Basis(Vector3.UP, atan2(n.x, n.z))
		m.bone(&"hips")
		sack(c, r, Color("6f7f52"), Color("8c9a64"), basis)
		m.ellipsoid(c + basis * Vector3(0, r.y * 0.5, 0.004), Vector3(r.x * 1.04, r.y * 0.4, r.z * 1.1), 8 if lod == 0 else 5, 3, C_LEATHER, C_LEATHER, basis, [], 0.3)
		if lod == 0:
			# herbs sticking out
			for i in 5:
				var a := float(i) / 4.0 - 0.5
				var base := c + basis * Vector3(a * r.x * 1.2, r.y * 0.8, -0.01)
				var tip := base + basis * Vector3(a * 0.05, 0.09 + 0.02 * absf(a), -0.02)
				m.flat(PackedVector3Array([base + basis * Vector3(-0.008, 0, 0), tip, base + basis * Vector3(0.008, 0, 0)]), Color("5f8a3e").lightened(0.1 * float(i % 2)))
			m.ellipsoid(c + basis * Vector3(r.x * 0.4, r.y * 0.86, 0), Vector3(0.012, 0.012, 0.012), 6, 3, Color("c75a7a"), Color("e886a0"))

	func _creel() -> void:
		var c := _hip_back(-1.0) + Vector3(-0.02, -0.03, 0.0)
		var r := Vector3(0.06, 0.07, 0.085)
		var n := Vector3(c.x, 0, c.z - torso(c.y).z).normalized()
		var basis := Basis(Vector3.UP, atan2(n.x, n.z))
		m.bone(&"hips")
		m.box(c, Vector3(r.x * 2.0, r.y * 2.0, r.z * 2.0), C_WICKER, basis, C_WICKER.lightened(0.08))
		if lod == 0:
			for i in 4:
				var yy := -r.y + r.y * 2.0 * (float(i) + 0.5) / 4.0
				m.box(c + basis * Vector3(0, yy, 0), Vector3(r.x * 2.06, 0.01, r.z * 2.06), C_WICKER.darkened(0.25), basis)
			m.box(c + basis * Vector3(0, r.y + 0.008, 0), Vector3(r.x * 2.1, 0.016, r.z * 2.12), C_WICKER.darkened(0.1), basis)
			m.box(c + basis * Vector3(0, r.y + 0.022, r.z * 0.4), Vector3(0.03, 0.014, 0.05), C_LEATHER_D, basis)

	func _tool_roll() -> void:
		var y := P(&"spine").y + 0.03 - 0.07
		var t := torso(y)
		var z := t.z - maxf(t.y, 0.17 * w * tk * 0.74) - 0.045
		m.bone(&"hips")
		var pts := PackedVector3Array([Vector3(-t.x * 0.85, y, z + 0.02), Vector3(0, y, z), Vector3(t.x * 0.85, y, z + 0.02)])
		m.tube(pts, [0.042, 0.045, 0.042], [C_LEATHER, C_LEATHER.lightened(0.05), C_LEATHER], seg, true, true, [], Vector3.UP)
		for sx in [-0.45, 0.45]:
			m.tube(PackedVector3Array([Vector3(t.x * sx, y - 0.05, z - 0.004), Vector3(t.x * sx, y + 0.05, z - 0.004)]), [0.047, 0.047], [C_LEATHER_D, C_LEATHER_D], 6, false, false)
		if lod == 0:
			# handles of a hammer and tongs sticking out
			m.tube(PackedVector3Array([Vector3(-t.x * 0.9, y + 0.01, z + 0.01), Vector3(-t.x * 0.9 - 0.08, y + 0.03, z + 0.01)]), [0.011, 0.011], [Color("7a5a3a"), Color("7a5a3a")], 5)
			m.box(Vector3(t.x * 0.9 + 0.035, y + 0.01, z + 0.015), Vector3(0.07, 0.012, 0.012), C_IRON_D)

	func _quiver() -> void:
		var c := _hip_back(-1.0) + Vector3(0, 0.02, 0)
		m.bone(&"hips")
		var tilt := Basis(Vector3.FORWARD, deg_to_rad(18.0)) * Basis(Vector3.RIGHT, deg_to_rad(-20.0))
		var a := c + tilt * Vector3(0, -0.12, 0)
		var b := c + tilt * Vector3(0, 0.14, 0)
		m.tube(PackedVector3Array([a, c, b]), [0.034, 0.038, 0.04], [C_LEATHER_D, C_LEATHER, C_LEATHER.lightened(0.08)], seg, true, false)
		if lod == 0:
			for i in 5:
				var o := tilt * Vector3(cos(i * 1.3) * 0.02, 0.0, sin(i * 1.3) * 0.02)
				var s := b + o
				m.tube(PackedVector3Array([s, s + tilt * Vector3(0, 0.07, 0)]), [0.003, 0.003], [Color("6b5232"), Color("6b5232")], 3, false, false)
				m.flat(PackedVector3Array([s + tilt * Vector3(0, 0.035, 0), s + tilt * Vector3(0.016, 0.06, 0), s + tilt * Vector3(0, 0.075, 0)]), Color("e8e0cf") if i % 2 == 0 else Color("9b6cf0").lightened(0.2))

	# -------------------------------------------------------------- armour

	func _skull() -> Array:
		var sk: Vector3 = d.skull
		var hc := P(&"head") + Vector3(0, float(d.skull_up), 0)
		return [hc, sk]

	func _hood() -> void:
		var s := _skull()
		var hc: Vector3 = s[0]
		var sk: Vector3 = s[1]
		m.bone(&"head")
		var r := sk * Vector3(1.16, 1.12, 1.14) + Vector3(0.01, 0.01, 0.01)
		var lat0 := -40.0
		# back and sides, open in front of the face
		var segs := 12 if lod == 0 else 7
		shell(hc + Vector3(0, 0.0, -0.006), r, lat0, 88.0, 125.0, 415.0, segs, 6 if lod == 0 else 4, C_WOOL.darkened(0.1), C_WOOL, true)
		# a soft peak over the brow
		shell(hc + Vector3(0, 0.0, -0.006), r * Vector3(1.0, 1.0, 1.02), 30.0, 88.0, 55.0, 125.0, 4, 3, C_WOOL, C_WOOL.lightened(0.04), true)
		# cowl around the neck and shoulders (chest bone)
		m.bone(&"chest")
		var ny := P(&"neck").y
		var t := torso(P(&"upper_arm_l").y - 0.03)
		var rows := []
		for k in 3:
			var yy := ny + 0.04 - k * 0.05
			var rx := lerpf(0.085 * w, t.x * 1.05 + 0.01, float(k) / 2.0)
			var rz := lerpf(0.075, t.y * 1.08 + 0.012, float(k) / 2.0)
			var row := PackedVector3Array()
			for j in segs:
				var a := TAU * float(j) / segs
				row.append(Vector3(cos(a) * rx, yy, t.z + sin(a) * rz))
			rows.append(row)
		var b := [[&"chest", &"neck", 0.6], [&"chest", &"chest", 0.0], [&"chest", &"chest", 0.0]]
		grid(rows, b, [C_WOOL.lightened(0.03), C_WOOL, C_WOOL.darkened(0.08)], true, false)
		_head_openings(hc, sk, r, C_WOOL.darkened(0.25))

	## Rims where ears (lepus) or horns (draconid) come through head gear.
	func _head_openings(hc: Vector3, sk: Vector3, r: Vector3, col: Color) -> void:
		if lod > 0:
			return
		m.bone(&"head")
		if id == &"lepus":
			for e in [&"ear_l", &"ear_r"]:
				var p := P(e)
				var dir := (p - hc).normalized()
				var on := hc + dir * Vector3(r.x, r.y, r.z).length() * 0.62
				m.ellipsoid(on, Vector3(0.03, 0.012, 0.024), 8, 3, col, col.lightened(0.1), Basis(Vector3.FORWARD, -dir.x * 0.6))
		elif id == &"draconid":
			for sx in [1.0, -1.0]:
				var p := hc + Vector3(sk.x * 0.55 * sx, sk.y * 0.75, -sk.z * 0.25)
				var dir := (p - hc).normalized()
				var on := hc + Vector3(dir.x * r.x, dir.y * r.y, dir.z * r.z)
				m.ellipsoid(on, Vector3(0.026, 0.01, 0.026), 8, 3, col, col.lightened(0.15), Basis(Vector3.FORWARD, -sx * 0.55))

	func _helm() -> void:
		var s := _skull()
		var hc: Vector3 = s[0]
		var sk: Vector3 = s[1]
		m.bone(&"head")
		var r := sk * Vector3(1.12, 1.1, 1.12) + Vector3(0.012, 0.012, 0.012)
		var segs := 14 if lod == 0 else 8
		shell(hc + Vector3(0, 0.004, -0.004), r, -8.0, 90.0, 0.0, 360.0, segs, 5 if lod == 0 else 3, C_IRON_D, C_IRON)
		# brim band and crest ridge
		var band := PackedVector3Array()
		for j in segs + 1:
			var a := TAU * float(j) / segs
			band.append(hc + Vector3(cos(a) * r.x * 1.03, -r.y * 0.1, sin(a) * r.z * 1.03 - 0.004))
		for j in segs:
			var a0 := band[j]
			var a1 := band[j + 1]
			m.box((a0 + a1) * 0.5, Vector3((a1 - a0).length() + 0.004, 0.024, 0.012), C_BRASS.darkened(0.15), Basis(Vector3.UP, -atan2((a1 - a0).z, (a1 - a0).x)))
		m.box(hc + Vector3(0, r.y * 0.62, 0), Vector3(0.016, r.y * 0.7, r.z * 1.7), C_IRON.lightened(0.08), Basis(Vector3.RIGHT, 0.0))
		if id == &"human" and lod == 0:
			m.box(hc + Vector3(0, -r.y * 0.35, r.z * 1.0), Vector3(0.016, 0.07, 0.012), C_IRON)   # nasal guard
		if id == &"lepus" and lod == 0:
			for sx in [1.0, -1.0]:
				m.box(hc + Vector3(r.x * 0.92 * sx, -r.y * 0.4, r.z * 0.2), Vector3(0.012, 0.075, 0.06), C_IRON_D)   # cheek guards
		_head_openings(hc, sk, r, C_BRASS)

	func _pauldrons(iron: bool) -> void:
		var ar: Array = d.arms
		for sx in ([1.0] if one_side else [1.0, -1.0]):
			var ua := &"upper_arm_l" if sx > 0 else &"upper_arm_r"
			var p := P(ua)
			var r := Vector3(0.068, 0.055, 0.07) * Vector3(w * tk, 1.0, lerpf(1.0, tk, 0.6)) * (1.08 if iron else 1.0)
			var c := p + Vector3(0.012 * sx, 0.012, 0.0)
			m.bone(ua)
			var col_a := C_IRON_D if iron else C_LEATHER_D
			var col_b := C_IRON if iron else C_LEATHER
			shell(c, r, -18.0, 90.0, 0.0, 360.0, 10 if lod == 0 else 6, 4 if lod == 0 else 2, col_a, col_b)
			if iron and lod == 0:
				shell(c + Vector3(0.006 * sx, -0.03, 0), r * Vector3(1.08, 0.7, 1.06), -25.0, 30.0, 0.0, 360.0, 10, 2, col_a.darkened(0.1), col_a)
				m.ellipsoid(c + Vector3(r.x * 0.55 * sx, r.y * 0.75, 0), Vector3(0.008, 0.008, 0.008), 5, 3, C_BRASS, C_BRASS)
			elif lod == 0:
				m.box(c + Vector3(0, r.y * 0.4, r.z * 0.98), Vector3(0.05, 0.008, 0.006), C_LEATHER_D.darkened(0.2))

	func _cuirass(iron: bool) -> void:
		var sy := P(&"spine").y
		var cy := P(&"chest").y
		var shy := P(&"upper_arm_l").y
		var ys := [sy - 0.035, sy + 0.04, cy - 0.04, cy + 0.03, shy - 0.06, shy - 0.025]
		var grow := 0.016 if iron else 0.011
		var rows := []
		var binds := []
		var cols := []
		var segs := 16 if lod == 0 else 9
		for i in ys.size():
			var y: float = ys[i]
			var t := torso(y)
			var k := 1.0 + (0.05 if i < 5 else -0.08)
			var row := PackedVector3Array()
			for j in segs:
				var a := TAU * float(j) / segs
				var front := sin(a)
				var bump := 1.0 + (0.05 * front if i >= 2 and i <= 3 and front > 0.2 else 0.0)
				row.append(Vector3(cos(a) * (t.x * k + grow), y, t.z + sin(a) * (t.y * k * bump + grow)))
			rows.append(row)
			binds.append(tbind(y))
			var base := C_IRON if iron else C_LEATHER
			cols.append(base.darkened(0.12) if i == 0 or i == ys.size() - 1 else base.lightened(0.04 * (i % 2)))
		grid(rows, binds, cols, true, false)
		if lod == 0:
			# central ridge / stitched seam and a belt of plates at the bottom
			var front_pts := []
			var fb := []
			for i in ys.size() - 1:
				var t := torso(ys[i])
				front_pts.append(Vector3(0, ys[i], t.z + t.y * 1.04 + grow + 0.004))
				fb.append(tbind(ys[i]))
			var pts := PackedVector3Array(front_pts)
			var radii := []
			var cc := []
			for i in pts.size():
				radii.append(Vector2(0.008 if iron else 0.004, 0.004))
				cc.append(C_IRON.lightened(0.15) if iron else C_LEATHER_D)
			m.tube(pts, radii, cc, 4, false, false, fb, Vector3.FORWARD)
			if iron:
				for sx in [-1.0, 1.0]:
					var t2 := torso(cy)
					m.ellipsoid(Vector3(t2.x * 0.5 * sx, cy + 0.07, t2.z + t2.y + grow + 0.004), Vector3(0.007, 0.007, 0.005), 5, 3, C_BRASS, C_BRASS)
			else:
				# side lacing
				m.bone(&"spine")
				for i in 3:
					var yy := sy + 0.02 + i * 0.05
					var t3 := torso(yy)
					for sx in [-1.0, 1.0]:
						m.box(Vector3((t3.x + grow + 0.003) * sx, yy, t3.z), Vector3(0.004, 0.006, 0.03), C_ROPE)

	func _bracers() -> void:
		var ar: Array = d.arms
		for sx in ([1.0] if one_side else [1.0, -1.0]):
			var la := &"lower_arm_l" if sx > 0 else &"lower_arm_r"
			var hb := &"hand_l" if sx > 0 else &"hand_r"
			var a := P(la)
			var b := P(hb)
			var r := 0.04 * w * lerpf(1.0, tk, 0.6) + 0.008
			var pts := PackedVector3Array([a.lerp(b, 0.45), a.lerp(b, 0.7), a.lerp(b, 0.9)])
			m.tube(pts, [r * 0.96, r, r * 0.92], [C_LEATHER_D, C_LEATHER, C_LEATHER_D], 9 if lod == 0 else 5, false, false,
				[[la, la, 0.0], [la, la, 0.0], [la, hb, 0.25]], Vector3.FORWARD)
			if lod == 0:
				m.bone(la)
				for k in 2:
					var p := a.lerp(b, 0.55 + k * 0.2)
					m.box(p + Vector3(0, 0, r * 1.02), Vector3(r * 1.1, 0.006, 0.006), C_ROPE)

	func _greaves() -> void:
		for sx in ([1.0] if one_side else [1.0, -1.0]):
			var ll := &"lower_leg_l" if sx > 0 else &"lower_leg_r"
			var fb := &"foot_l" if sx > 0 else &"foot_r"
			var a := P(ll)
			var b := P(fb)
			var r := 0.05 * w * lerpf(1.0, tk, 0.6) + 0.012
			var pts := PackedVector3Array([a.lerp(b, 0.12), a.lerp(b, 0.45), a.lerp(b, 0.82)])
			m.tube(pts, [Vector2(r * 1.05, r * 1.15), Vector2(r, r * 1.08), Vector2(r * 0.86, r * 0.95)], [C_IRON_D, C_IRON, C_IRON_D], 10 if lod == 0 else 6, false, false,
				[[ll, ll, 0.0], [ll, ll, 0.0], [ll, ll, 0.0]], Vector3.FORWARD)
			if lod == 0:
				m.bone(ll)
				m.ellipsoid(a.lerp(b, 0.06) + Vector3(0, 0, r * 0.8), Vector3(r * 0.75, r * 0.65, r * 0.5), 8, 4, C_IRON_D, C_IRON.lightened(0.1))   # knee cop

	func _cloak() -> void:
		var hy := P(&"hips").y
		var cy := P(&"chest").y
		var sy := P(&"spine").y
		var shy := P(&"upper_arm_l").y
		var ny := P(&"neck").y
		var tail := int(d.tail) > 1
		var bottom := hy - (0.3 if not tail else 0.26)
		var ys := [ny + 0.02, shy + 0.02, cy + 0.02, sy + 0.02, hy, hy - 0.13, bottom]
		if lod > 0:
			ys = [ny + 0.02, shy + 0.02, sy + 0.02, hy, bottom]
		var cols_n := 13 if lod == 0 else 7
		var rows := []
		var binds := []
		var cols := []
		for i in ys.size():
			var y: float = ys[i]
			var t := torso(clampf(y, hy - 0.02, shy))
			var flare := maxf(0.0, (shy - y)) * 0.18
			var rx := (t.x if y < shy else 0.09 * w) + 0.03 + flare * 0.6 + (0.03 if y < shy + 0.01 and y > shy - 0.1 else 0.0)
			var rz := (t.y if y < shy else 0.08) + 0.03 + flare
			if y < hy:
				rx = maxf(rx, 0.2 * w * tk + flare * 0.5)
				rz = maxf(rz, 0.15 * tk + flare)
			var row := PackedVector3Array()
			for j in cols_n:
				# from the front of the right shoulder round the back to the left one
				var a := deg_to_rad(lerpf(-205.0 + 6.0 * i, 25.0 - 6.0 * i, float(j) / (cols_n - 1)))
				row.append(Vector3(cos(a) * rx, y, t.z + sin(a) * rz))
			rows.append(row)
			binds.append(tbind(maxf(y, hy)) if y >= hy else [&"hips", &"hips", 0.0])
			cols.append(Color("4d3f5c").lightened(0.05 * float(i % 2)) if i > 0 else Color("4d3f5c").lightened(0.08))
		var mid := (cols_n - 1) / 2   # the column at the centre of the back
		var rows_n := ys.size()
		var slit := func(r: int, s: int) -> bool:
			return tail and r >= rows_n - 3 and (s == mid - 1 or s == mid)
		grid(rows, binds, cols, false, true, slit)
		if lod == 0:
			# clasp at the collar
			m.bone(&"chest")
			var t := torso(shy)
			m.ellipsoid(Vector3(0, ny + 0.0, t.z + t.y * 0.9 + 0.02), Vector3(0.018, 0.018, 0.008), 8, 4, C_BRASS, Color("9b6cf0"))
