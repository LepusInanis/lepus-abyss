class_name VDCreatureVariants
extends RefCounted
## Visual creature variants (TASK-ART-010, stage 6): an extensible layer over the character
## library's procedural animals that does NOT fork their meshes. A variant is data:
##
##   id:  {species, base (character-library variant), name, rarity 0..4, scale,
##         recolor (fur mapping), extras [feature ids], marks}
##
## and its mesh = the base species mesh with recoloured vertex colours + extra geometry added to
## the SAME builder before commit, so a variant still costs one mesh, one material and one draw
## call per LOD, shares the species rig and animation library, and is cached per id and LOD.
## Long-term target: hundreds of variants from ~20 species and ~30 reusable features, not
## hundreds of separate models. Rare variants read differently by silhouette, size, colour and
## markings first; glow is optional (only "magic" has a faint one).
##
##   var deer := VDCreatureVariants.create(&"deer.albino")   # VDVariantAnimal (a CLAnimal)
##   add_child(deer); deer.play_state(&"eat")

## Rarity names (bestiary / loot use the same scale as the inventory).
const RARITY := ["Обычная", "Необычная", "Редкая", "Эпическая", "Легендарная"]

const VARIANTS := {
	&"deer.common": {"species": &"deer", "base": 0, "name": "Лесной олень", "rarity": 0, "scale": 1.0,
		"recolor": &"", "extras": []},
	&"deer.albino": {"species": &"deer", "base": 0, "name": "Олень-альбинос", "rarity": 2, "scale": 0.97,
		"recolor": &"albino", "extras": [&"pink_eyes"]},
	&"deer.old": {"species": &"deer", "base": 0, "name": "Старый рогач", "rarity": 1, "scale": 1.26,
		"recolor": &"old", "extras": [&"crown_antlers", &"ruff", &"grey_muzzle"]},
	&"deer.magic": {"species": &"deer", "base": 0, "name": "Лунный олень", "rarity": 3, "scale": 1.05,
		"recolor": &"moon", "extras": [&"spots", &"branch_antlers", &"moon_tips"]},
	&"deer.elite": {"species": &"deer", "base": 0, "name": "Вожак Чащи", "rarity": 3, "scale": 1.2,
		"recolor": &"elite", "extras": [&"crown_antlers", &"bark_plates", &"war_marks", &"ruff"]},
}

static var _meshes := {}


static func ids() -> Array:
	return VARIANTS.keys()


static func get_def(id: StringName) -> Dictionary:
	return VARIANTS.get(id, {})


static func of_species(species: StringName) -> Array:
	var out := []
	for id in VARIANTS:
		if VARIANTS[id].species == species:
			out.append(id)
	return out


static func create(id: StringName) -> VDVariantAnimal:
	var c := VDVariantAnimal.new()
	c.variant_id = id
	c.rebuild()
	return c


static func clear_cache() -> void:
	_meshes.clear()


static func cache_size() -> int:
	return _meshes.size()


## The skinned mesh of variant `id` at `lod` (0..2). Cached.
static func mesh(id: StringName, lod: int) -> ArrayMesh:
	var key := "%s|%d" % [id, lod]
	if _meshes.has(key):
		return _meshes[key]
	var d := get_def(id)
	var b: CLMeshBuilder = CLQuadruped.build(d.species, int(d.base), lod)
	if StringName(d.recolor) != &"":
		var cols := b._col
		for i in cols.size():
			cols[i] = recolor(cols[i], d.recolor)
		b._col = cols
	var r := CLQuadruped.rig(d.species)
	for f in d.extras:
		_feature(b, r, d.species, f, lod)
	var m := b.commit(CLMaterials.body(), true)
	m.resource_name = "vd_variant|" + key
	_meshes[key] = m
	return m


## Fur colour mapping of a variant. Alpha (the glow channel) is kept.
static func recolor(c: Color, kind: StringName) -> Color:
	var a := c.a
	var l := c.get_luminance()
	var out := c
	match kind:
		&"albino":
			# pale cream fur, rosy where the coat was dark (nose, hooves, inner ears)
			out = Color(0.8, 0.74, 0.66) * (0.7 + 0.3 * l)
			out = out.lerp(Color(0.8, 0.6, 0.6), clampf(0.4 - l, 0.0, 0.4) * 1.5)
		&"old":
			out = c.lerp(Color(l, l, l), 0.38).darkened(0.12)
		&"moon":
			# silver-blue coat with a dusky back
			out = Color(0.3, 0.31, 0.36).lerp(Color(0.64, 0.66, 0.71), clampf(l * 1.1, 0.0, 1.0))
		&"elite":
			out = Color(0.2, 0.15, 0.12).lerp(Color(0.62, 0.5, 0.4), clampf(l * 1.15, 0.0, 1.0))
	out.a = a
	return out


# --------------------------------------------------------------------------- features

static func _feature(b: CLMeshBuilder, r: CLRig, species: StringName, f: StringName, lod: int) -> void:
	var head := r.pos(&"head")
	var hips := r.pos(&"hips")
	var chest := r.pos(&"chest")
	var neck := r.pos(&"neck")
	var dd: Dictionary = CLQuadruped.SPECIES[species]
	var hr: Vector3 = dd.hr
	var br: Vector2 = dd.br
	var hc := head + Vector3(0, hr.y * 0.15, 0)
	match f:
		&"pink_eyes":
			b.bone(&"head")
			for e in [&"eye_l", &"eye_r"]:
				var ep := r.pos(e) + Vector3(0, 0, 0.004)
				b.ellipsoid(ep, Vector3(0.011, 0.013, 0.009), 6, 3, Color(0.78, 0.22, 0.3), Color(0.95, 0.45, 0.5))
		&"grey_muzzle":
			b.bone(&"head")
			b.ellipsoid(hc + Vector3(0, -hr.y * 0.35, hr.z * 0.95), Vector3(hr.x * 0.62, hr.y * 0.4, hr.z * 0.55), 8, 4, Color(0.74, 0.72, 0.7), Color(0.82, 0.8, 0.78))
		&"ruff":
			# shaggy neck mane: a fan of flat tufts down the throat
			var n := 9 if lod == 0 else (5 if lod == 1 else 3)
			for i in n:
				var t := float(i) / maxf(n - 1, 1)
				b.blend(&"chest", &"neck", 0.3 + 0.6 * t)
				var p := chest.lerp(neck, 0.25 + 0.6 * t) + Vector3(0, -br.y * 0.55, br.y * 0.35)
				var col := Color(0.42, 0.34, 0.27).lerp(Color(0.62, 0.55, 0.47), t)
				for sx in [-1.0, 1.0]:
					var s: float = sx
					b.flat(PackedVector3Array([p + Vector3(0.07 * s, 0.05, -0.01), p + Vector3(0.01 * s, 0.05, 0.05), p + Vector3(0.035 * s, -0.12, 0.03)]), col.darkened(0.12), col)
		&"crown_antlers", &"branch_antlers":
			b.bone(&"head")
			var crown := f == &"crown_antlers"
			var ac := Color(0.6, 0.5, 0.38) if crown else Color(0.72, 0.7, 0.66)
			var seg := 5 if lod < 2 else 3
			for sx in [-1.0, 1.0]:
				var s: float = sx
				var a0 := hc + Vector3(hr.x * 0.42 * s, hr.y * 0.85, -hr.z * 0.12)
				var a1 := a0 + Vector3(0.08 * s, 0.11, -0.07)
				var a2 := a1 + Vector3(0.1 * s, 0.12, -0.02)
				var a3 := a2 + Vector3(0.06 * s, 0.13, 0.05)
				var a4 := a3 + Vector3(-0.01 * s, 0.09, 0.07)
				b.tube(PackedVector3Array([a0, a1, a2, a3, a4]), [0.024, 0.02, 0.016, 0.012, 0.004], [ac.darkened(0.25), ac.darkened(0.1), ac, ac, ac.lightened(0.15)], seg, true, true)
				if lod < 2:
					var tips := [[a1, Vector3(0.0, 0.07, 0.09)], [a2, Vector3(0.03 * s, 0.1, 0.06)], [a3, Vector3(0.06 * s, 0.08, -0.03)], [a2.lerp(a3, 0.5), Vector3(-0.02 * s, 0.1, 0.02)]]
					if crown:
						tips.append([a3.lerp(a4, 0.4), Vector3(0.05 * s, 0.07, 0.03)])
						tips.append([a0.lerp(a1, 0.5), Vector3(0.01 * s, 0.03, 0.1)])   # brow tine
					for tp in tips:
						var base: Vector3 = tp[0]
						var dv: Vector3 = tp[1]
						b.tube(PackedVector3Array([base, base + dv * 0.6, base + dv]), [0.011, 0.007, 0.002], [ac, ac.lightened(0.08), ac.lightened(0.18)], 4, false, true)
				if not crown and lod == 0:
					# young leaves on the branches (moon deer): small flat pairs
					for k in 3:
						var lp := a1.lerp(a3, 0.3 + 0.3 * k)
						var lc := Color(0.45, 0.7, 0.5)
						b.flat(PackedVector3Array([lp, lp + Vector3(0.04 * s, 0.015, 0.02), lp + Vector3(0.015 * s, 0.035, -0.01)]), lc.darkened(0.15), lc)
		&"moon_tips":
			# faint glow beads on the antler tips (alpha = glow channel)
			b.bone(&"head")
			for sx in [-1.0, 1.0]:
				var s: float = sx
				var a4 := hc + Vector3(hr.x * 0.42 * s, hr.y * 0.85, -hr.z * 0.12) + Vector3(0.23 * s, 0.45, 0.03)
				var g := Color(0.78, 0.86, 1.0, 0.35)
				b.ellipsoid(a4, Vector3(0.016, 0.016, 0.016), 6, 3, g, g)
		&"spots":
			# pale rows of spots along the back (adult fawn pattern)
			var rows := 2 if lod < 2 else 1
			var per := 7 if lod == 0 else 4
			for row in rows:
				for i in per:
					var t := (float(i) + 0.5 * row) / float(per)
					b.blend(&"hips", &"chest", t)
					for sx in [-1.0, 1.0]:
						var s: float = sx
						var p := hips.lerp(chest, t) + Vector3(br.x * (0.42 + 0.22 * row) * s, br.y * (0.86 - 0.18 * row), 0)
						b.ellipsoid(p, Vector3(0.016, 0.009, 0.02), 5, 2, Color(0.95, 0.96, 1.0), Color(0.95, 0.96, 1.0))
		&"bark_plates":
			# moss-and-bark plates on the shoulders and the back: an old forest leader
			var n := 4 if lod == 0 else 2
			for i in n:
				var t := 0.35 + 0.6 * float(i) / maxf(n - 1, 1)
				b.blend(&"hips", &"chest", t)
				var p := hips.lerp(chest, t) + Vector3(0, br.y * 0.92, 0)
				var bc := Color(0.33, 0.26, 0.2)
				b.box(p, Vector3(br.x * 1.5, 0.04, 0.1), bc, Basis(Vector3.RIGHT, -0.15), Color(0.36, 0.44, 0.24))
		&"war_marks":
			# pale scar stripes on the flanks and the brow
			b.blend(&"hips", &"chest", 0.6)
			for sx in [-1.0, 1.0]:
				var s: float = sx
				for k in 3:
					var p := hips.lerp(chest, 0.45 + 0.12 * k) + Vector3(br.x * 0.96 * s, br.y * (0.2 - 0.12 * k), 0)
					b.box(p, Vector3(0.006, 0.09, 0.016), Color(0.86, 0.82, 0.74), Basis(Vector3.RIGHT, 0.5), Color(0.92, 0.88, 0.8))
			b.bone(&"head")
			b.box(hc + Vector3(0, hr.y * 0.72, hr.z * 0.5), Vector3(0.05, 0.008, 0.02), Color(0.86, 0.82, 0.74), Basis.IDENTITY, Color(0.92, 0.88, 0.8))
