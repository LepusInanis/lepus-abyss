class_name WeaponLibrary
extends RefCounted
## Lepus: Abyss weapon library: stylised low-poly weapons for the rabbit character.
##
##   var mesh := WeaponLibrary.get_mesh(&"sword", &"iron", 1, 0)   # kind, material, variant, lod
##   var node := WeaponLibrary.create(&"bow", &"wood", 0)            # WLWeapon with LODs
##   WeaponLibrary.info(&"spear")                                   # {hands, class, length, ...}
##
## Weapon space (same as CLTools): the grip of the right hand at the origin, the weapon points
## along +Y (blade, head, spear tip), the cutting edge / striking face looks to -Z. Shields:
## the strap at the origin, the face looks to -Z... see README "Weapon space".
## All weapons use the character library's shared vertex-colour material (CLMaterials.body()),
## so a weapon costs one draw call per visible LOD. Depends on modules/character_library.

const KINDS := [&"club", &"dagger", &"sword", &"spear", &"battle_axe", &"war_hammer", &"bow", &"arrow", &"shield"]
const MATERIALS := [&"wood", &"stone", &"copper", &"iron", &"abyssite"]
const VARIANTS := 3
const LOD_RANGES := [12.0, 30.0]   ## LOD0 until 12 m, LOD1 until 30 m, then hidden (like CL tools)

## hands: 1 or 2; class: animation set used by WLCombat; length: metres along +Y from the
## butt to the tip; grip: where the right hand holds (0 = butt end, 1 = tip); materials.
const INFO := {
	&"club": {"hands": 1, "class": &"1h", "length": 0.62, "materials": MATERIALS},
	&"dagger": {"hands": 1, "class": &"dagger", "length": 0.36, "materials": MATERIALS},
	&"sword": {"hands": 1, "class": &"1h", "length": 0.78, "materials": MATERIALS},
	&"spear": {"hands": 2, "class": &"spear", "length": 1.45, "materials": MATERIALS},
	&"battle_axe": {"hands": 2, "class": &"2h", "length": 0.95, "materials": MATERIALS},
	&"war_hammer": {"hands": 2, "class": &"2h", "length": 0.95, "materials": MATERIALS},
	&"bow": {"hands": 2, "class": &"bow", "length": 0.95, "materials": [&"wood", &"copper", &"iron", &"abyssite"]},
	&"arrow": {"hands": 1, "class": &"ammo", "length": 0.58, "materials": MATERIALS},
	&"shield": {"hands": 1, "class": &"shield", "length": 0.5, "materials": MATERIALS},
}
const RU := {&"club": "Дубина", &"dagger": "Кинжал", &"sword": "Меч", &"spear": "Копьё", &"battle_axe": "Боевой топор",
	&"war_hammer": "Боевой молот", &"bow": "Лук", &"arrow": "Стрела", &"shield": "Щит"}
const VARIANT_RU := {
	&"club": ["Простая", "Шипастая", "Булава"], &"dagger": ["Листовидный", "С гардой", "Изогнутый"],
	&"sword": ["Короткий", "Длинный", "Сабля"], &"spear": ["Листовидное", "Рогатина", "Пика"],
	&"battle_axe": ["Бородовидный", "Двойной", "Полумесяц"], &"war_hammer": ["Киянка", "Клевец", "Кувалда"],
	&"bow": ["Простой", "Рекурсивный", "Составной"], &"arrow": ["Простая", "Широкая", "Бронебойная"],
	&"shield": ["Круглый", "Каплевидный", "Баклер"],
}

## Per material: [blade/head, edge highlight, handle wood, wrap/leather, fittings, glow]
const PAL := {
	&"wood": [Color(0.78, 0.60, 0.38), Color(0.90, 0.74, 0.50), Color(0.50, 0.35, 0.22), Color(0.36, 0.25, 0.18), Color(0.60, 0.44, 0.28), 0.0],
	&"stone": [Color(0.50, 0.53, 0.58), Color(0.74, 0.77, 0.82), Color(0.50, 0.36, 0.22), Color(0.42, 0.32, 0.22), Color(0.46, 0.44, 0.42), 0.0],
	&"copper": [Color(0.84, 0.50, 0.28), Color(1.0, 0.74, 0.50), Color(0.46, 0.31, 0.20), Color(0.30, 0.22, 0.30), Color(0.72, 0.42, 0.24), 0.0],
	&"iron": [Color(0.66, 0.69, 0.75), Color(0.92, 0.94, 0.98), Color(0.38, 0.26, 0.18), Color(0.22, 0.18, 0.24), Color(0.48, 0.50, 0.56), 0.0],
	&"abyssite": [Color(0.24, 0.16, 0.36), Color(0.72, 0.50, 1.0), Color(0.14, 0.12, 0.17), Color(0.10, 0.09, 0.12), Color(0.36, 0.26, 0.52), 0.85],
}

static var _cache := {}


static func has_weapon(kind: StringName, material: StringName = &"iron") -> bool:
	return INFO.has(kind) and (INFO[kind].materials as Array).has(material)


static func info(kind: StringName) -> Dictionary:
	return INFO.get(kind, {})


static func display_name(kind: StringName, material: StringName, variant := 0) -> String:
	return "%s %s (%s)" % [RU.get(kind, String(kind)), VARIANT_RU[kind][posmod(variant, VARIANTS)].to_lower(), material_ru(material)]


static func material_ru(material: StringName) -> String:
	return {&"wood": "дерево", &"stone": "камень", &"copper": "медь", &"iron": "железо", &"abyssite": "абиссит"}.get(material, String(material))


static func get_mesh(kind: StringName, material: StringName = &"iron", variant := 0, lod := 0) -> ArrayMesh:
	lod = clampi(lod, 0, 1)
	variant = posmod(variant, VARIANTS)
	if not has_weapon(kind, material):
		material = (INFO.get(kind, {"materials": [&"wood"]}).materials as Array)[0]
	var key := "%s|%s|%d|%d" % [kind, material, variant, lod]
	if not _cache.has(key):
		var b := build(kind, material, variant, lod)
		var m := b.commit(CLMaterials.body(), false)
		m.resource_name = "wl_" + key
		_cache[key] = m
	return _cache[key]


static func create(kind: StringName, material: StringName = &"iron", variant := 0) -> WLWeapon:
	var w := WLWeapon.new()
	w.setup(kind, material, variant)
	return w


static func clear_cache() -> void:
	_cache.clear()


static func cache_stats() -> Dictionary:
	return {"meshes": _cache.size()}


## Local point of the tip (for trails, hit tests): +Y end of the weapon in weapon space.
static func tip(kind: StringName, variant := 0) -> Vector3:
	match kind:
		&"bow":
			return Vector3(0, 0.46, 0)
		&"shield":
			return Vector3(0, 0, -0.05)
	var l: float = INFO[kind].length
	return Vector3(0, l * (0.82 if kind != &"spear" else 0.7), 0)


# --- icon support (used by modules/interface_library/tools/il_icon_bake.gd) ----------------

static func icon_node(kind: StringName, material: StringName) -> Node3D:
	if not has_weapon(kind, material):
		return null
	if kind != &"arrow":
		return create(kind, material, 1 if kind in [&"sword", &"battle_axe"] else 0)
	var mi := MeshInstance3D.new()
	mi.mesh = get_mesh(kind, material, 0, 0)
	if kind == &"arrow":
		# a bundle of three arrows reads better than one thin stick
		var root := Node3D.new()
		for i in 3:
			var a := MeshInstance3D.new()
			a.mesh = mi.mesh
			a.position = Vector3((i - 1) * 0.045, -0.02 * absf(i - 1), 0)
			a.rotation.z = (i - 1) * 0.12
			root.add_child(a)
		mi.free()
		return root
	return mi


static func icon_view(kind: StringName) -> Dictionary:
	match kind:
		&"shield":
			return {"yaw": -65.0, "pitch": -12.0, "roll": 0.0}
		&"bow":
			return {"yaw": 90.0, "roll": -40.0, "pitch": -6.0}
		&"arrow":
			return {"yaw": 90.0, "roll": -45.0, "pitch": -6.0, "fill": 0.9}
		&"spear":
			return {"yaw": 90.0, "roll": -45.0, "pitch": -6.0, "fill": 0.95}
	return {"yaw": 90.0, "roll": -42.0, "pitch": -6.0}


# --- geometry -----------------------------------------------------------------------------

static func build(kind: StringName, material: StringName, variant: int, lod: int) -> CLMeshBuilder:
	var b := CLMeshBuilder.new(null, hash(["wl", kind, material, variant, lod]))
	b.shade = 0.05
	var p: Array = PAL[material]
	var g := WLGeo.new(b, p, lod, material)
	match kind:
		&"club":
			g.club(variant)
		&"dagger":
			g.dagger(variant)
		&"sword":
			g.sword(variant)
		&"spear":
			g.spear(variant)
		&"battle_axe":
			g.battle_axe(variant)
		&"war_hammer":
			g.war_hammer(variant)
		&"bow":
			g.bow(variant)
		&"arrow":
			g.arrow(variant)
		&"shield":
			g.shield(variant)
	return b
