class_name VDCreatures
extends RefCounted
## Concept creatures (original designs) for the art-direction review. Not a monster library:
## one model each, a procedural idle (no skeleton) and a short description.
##   VDCreatures.create(&"slime", &"C")  -> VDCreature node
## Ids: deer (ordinary animal, from the character library), slime, golem, rootstalker,
## crystal_crawler, eclipse_hare (legendary).

const IDS := [&"deer", &"slime", &"golem", &"rootstalker", &"crystal_crawler", &"eclipse_hare"]
const INFO := {
	&"deer": {"name": "Лесной олень", "role": "Обычное животное", "size": 1.6,
		"text": "Мирный обитатель полян. Знакомый силуэт задаёт масштаб и контрастирует с фантастическими существами."},
	&"slime": {"name": "Росяной слизень", "role": "Фэнтезийный слизень", "size": 0.9,
		"text": "Глянцевая капля с ростком на макушке. Мягкие формы и крупные глаза: безобидный, но любопытный."},
	&"golem": {"name": "Мшистый голем", "role": "Голем", "size": 2.6,
		"text": "Сложен из валунов и плит, на плечах растёт мох. Тёплая трещина-сердце (в Бездне фиолетовая)."},
	&"rootstalker": {"name": "Корнелап", "role": "Лесной монстр", "size": 1.9,
		"text": "Охотник из коры и корней с костяной маской. Спина поросла мхом и грибами, глаза светятся."},
	&"crystal_crawler": {"name": "Кристаллоспин", "role": "Подземное существо", "size": 1.4,
		"text": "Слепой сегментный ползун глубин. Кристаллы на спине накапливают свет и мерцают в темноте."},
	&"eclipse_hare": {"name": "Затменный заяц", "role": "Легендарное существо", "size": 4.2,
		"text": "Страж Бездны: чёрная шерсть, белая маска, фиолетовые руны и парящее кольцо камней."},
}

static var _cache := {}


static func create(id: StringName, style: StringName = &"A") -> Node3D:
	if id == &"deer":
		var d := CharacterLibrary.create_animal(&"deer", 0)
		d.play_state(&"idle")
		return d
	var c := VDCreature.new()
	c.name = String(id).capitalize()
	c.setup(id, style)
	return c


## Parts of a creature: [{mesh, transform, anim}] where anim is a key for VDCreature (body, head,
## ring, arm_l, arm_r, tail, segment_n ...).
static func parts(id: StringName, style: StringName) -> Array:
	var key := "%s|%s" % [id, style]
	if _cache.has(key):
		return _cache[key]
	var m := VDMaterials.get_set(style)
	var out := []
	match id:
		&"slime":
			out = _slime(style, m)
		&"golem":
			out = _golem(style, m)
		&"rootstalker":
			out = _rootstalker(style, m)
		&"crystal_crawler":
			out = _crawler(style, m)
		&"eclipse_hare":
			out = _hare(style, m)
	_cache[key] = out
	return out


static func _part(b: VDMesh, mat: Material, anim: String, t := Transform3D.IDENTITY, b2: VDMesh = null, mat2: Material = null) -> Dictionary:
	var mesh := b.commit(null, mat)
	if b2:
		b2.commit(mesh, mat2)
	return {"mesh": mesh, "transform": t, "anim": anim}


static func _eye(b: VDMesh, p: Vector3, r: float, look: Vector3) -> void:
	b.blob(p, Vector3.ONE * r, 1, 0.0, [Color.html("151318"), Color.html("231f29")], 0.0, 0.0)
	b.blob(p + look * r * 0.55 + Vector3(0, r * 0.35, 0), Vector3.ONE * r * 0.32, 0, 0.0, [Color.WHITE, Color.WHITE], 0.0, 0.0, 0.6)


static func _slime(style: StringName, m: Dictionary) -> Array:
	var b := VDMesh.new(11)
	var c := VDStyle.c(style, "slime")
	b.blob(Vector3(0, 0.36, 0), Vector3(0.48, 0.4, 0.45), 3, 0.05, [c.darkened(0.25), c.lightened(0.25)], 0.0, 0.3, 0.0, -0.75)
	var f := VDMesh.new(12)
	_eye(f, Vector3(0.15, 0.48, 0.38), 0.075, Vector3(0, 0, 1))
	_eye(f, Vector3(-0.15, 0.48, 0.38), 0.075, Vector3(0, 0, 1))
	f.blob(Vector3(0, 0.36, 0.42), Vector3(0.05, 0.025, 0.02), 0, 0.0, [Color.html("2a1f26"), Color.html("2a1f26")], 0.0, 0.0)
	var leaf := VDStyle.c(style, "leaf")
	f.tube([Vector3(0, 0.74, 0), Vector3(0.03, 0.86, 0), Vector3(0.08, 0.92, 0)], 0.018, 4, leaf.darkened(0.2), leaf, true, 1.0)
	f.blob(Vector3(0.14, 0.94, 0.0), Vector3(0.09, 0.025, 0.05), 0, 0.0, [leaf, leaf.lightened(0.2)], 1.0, 0.0)
	f.blob(Vector3(-0.05, 0.92, 0.02), Vector3(0.07, 0.02, 0.04), 0, 0.0, [leaf, leaf.lightened(0.2)], 1.0, 0.0)
	var core := VDStyle.c(style, "slime_core")
	for i in 5:
		var a := TAU * i / 5.0
		f.blob(Vector3(cos(a) * 0.55, 0.04, sin(a) * 0.5), Vector3.ONE * 0.05, 0, 0.0, [c, core], 0.0, 0.0, 0.3)
	return [_part(b, gloss(style), "squash", Transform3D.IDENTITY, f, m.glow)]


static func _golem(style: StringName, m: Dictionary) -> Array:
	var abyss: bool = VDStyle.shape(style).abyss
	var rock := VDStyle.c(style, "rock")
	var dark := VDStyle.c(style, "rock_dark")
	var moss := VDStyle.c(style, "moss")
	var glow := VDStyle.c(style, "abyss_glow") if abyss else Color.html("ffb052")
	var body := VDMesh.new(21)
	body.rock(Vector3(0, 1.45, 0), Vector3(0.95, 0.85, 0.7), 2, rock, moss, 0.65, 9, 0.0)
	body.rock(Vector3(0, 0.75, 0), Vector3(0.62, 0.42, 0.5), 2, dark, rock, 0.2, 7, 0.0)
	for s in [-1.0, 1.0]:
		body.rock(Vector3(s * 0.34, 0.32, 0.05), Vector3(0.3, 0.38, 0.34), 1, dark, rock, 0.2, 6, 0.0)
		body.blob(Vector3(s * 0.62, 2.0, -0.05), Vector3(0.42, 0.16, 0.36), 1, 0.25, [moss.darkened(0.2), moss.lightened(0.1)], 0.3, 0.3)
	var core := VDMesh.new(22)
	core.box(Transform3D(Basis(Vector3.BACK, 0.3), Vector3(0.05, 1.5, 0.66)), Vector3(0.1, 0.5, 0.05), glow, 0.0, 0.0, 1.0)
	core.box(Transform3D(Basis(Vector3.BACK, -0.6), Vector3(0.18, 1.35, 0.64)), Vector3(0.07, 0.28, 0.05), glow, 0.0, 0.0, 1.0)
	core.blob(Vector3(0.0, 1.52, 0.6), Vector3(0.12, 0.12, 0.08), 1, 0.0, [glow, glow.lightened(0.3)], 0.0, 0.0, 1.0)
	var head := VDMesh.new(23)
	head.rock(Vector3(0, 0.22, 0.05), Vector3(0.36, 0.3, 0.34), 1, rock, moss, 0.5, 6, 0.0)
	head.box(Transform3D(Basis.IDENTITY, Vector3(0.12, 0.22, 0.34)), Vector3(0.1, 0.05, 0.04), glow, 0.0, 0.0, 1.0)
	head.box(Transform3D(Basis.IDENTITY, Vector3(-0.12, 0.22, 0.34)), Vector3(0.1, 0.05, 0.04), glow, 0.0, 0.0, 1.0)
	var out := [_part(body, m.lit, "breathe", Transform3D.IDENTITY, core, emissive(style, glow)), _part(head, emissive(style, glow), "head", Transform3D(Basis.IDENTITY, Vector3(0, 2.1, 0.05)))]
	for s in [-1.0, 1.0]:
		var arm := VDMesh.new(24 + int(s))
		arm.rock(Vector3(0, -0.2, 0), Vector3(0.3, 0.36, 0.3), 1, dark, rock, 0.2, 6, 0.0)
		arm.rock(Vector3(0, -0.72, 0.05), Vector3(0.26, 0.34, 0.26), 1, rock, rock, 0.1, 6, 0.0)
		arm.rock(Vector3(0, -1.18, 0.08), Vector3(0.36, 0.3, 0.36), 1, dark, moss, 0.3, 7, 0.0)
		out.append(_part(arm, m.lit, "arm_l" if s > 0 else "arm_r", Transform3D(Basis.IDENTITY, Vector3(s * 1.05, 1.85, 0))))
	return out


static func _rootstalker(style: StringName, m: Dictionary) -> Array:
	var bark := VDStyle.c(style, "bark")
	var dark := VDStyle.c(style, "bark_dark")
	var moss := VDStyle.c(style, "moss")
	var bone := Color.html("e8e0cc")
	var eye := VDStyle.c(style, "abyss_glow") if VDStyle.shape(style).abyss else Color.html("b8ff7a")
	var b := VDMesh.new(31)
	# spine and ribs of twisted roots, legs ending in claw roots
	b.tube([Vector3(0, 0.95, -0.75), Vector3(0, 1.08, -0.2), Vector3(0, 1.12, 0.3), Vector3(0, 1.0, 0.7)], [0.26, 0.32, 0.3, 0.2], 9, dark, bark, false, 0.0, 0.18)
	for i in 4:
		var z := -0.55 + i * 0.33
		for s in [-1.0, 1.0]:
			b.tube([Vector3(0, 1.15, z), Vector3(s * 0.34, 0.95, z + 0.05), Vector3(s * 0.28, 0.72, z + 0.1)], [0.06, 0.05, 0.02], 5, dark, bark, true)
	for leg in [[0.25, 0.5], [-0.25, 0.5], [0.25, -0.55], [-0.25, -0.55]]:
		var x := float(leg[0])
		var z := float(leg[1])
		b.tube([Vector3(x, 1.0, z), Vector3(x * 1.6, 0.6, z + 0.1), Vector3(x * 1.4, 0.25, z - 0.05), Vector3(x * 1.5, 0.02, z + 0.12)], [0.12, 0.09, 0.07, 0.05], 6, dark, bark, true, 0.0, 0.15)
		for k in 3:
			var a := (k - 1) * 0.5
			b.tube([Vector3(x * 1.5, 0.03, z + 0.12), Vector3(x * 1.5 + sin(a) * 0.14, 0.01, z + 0.12 + cos(a) * 0.16)], [0.03, 0.005], 4, dark, dark, true)
	for i in 5:
		b.blob(Vector3((i % 3 - 1) * 0.07, 1.3, -0.6 + i * 0.28), Vector3(0.2, 0.08, 0.16), 1, 0.3, [moss.darkened(0.15), moss.lightened(0.1)], 0.3, 0.3)
	var shroom := VDMesh.new(33)
	for i in 3:
		var q := Vector3(0.1 - i * 0.08, 1.36, -0.3 + i * 0.3)
		shroom.lathe(q, [[0, 0.0], [0.0, 0.06], [0.03, 0.055], [0.06, 0.0]], 6, eye.darkened(0.3), eye, 0.8)
	var head := VDMesh.new(32)
	head.tube([Vector3(0, 0, -0.1), Vector3(0, -0.04, 0.25), Vector3(0, -0.1, 0.45)], [0.2, 0.16, 0.09], 8, bone.darkened(0.08), bone, true)
	_eye(head, Vector3(0.1, 0.02, 0.22), 0.05, Vector3(0.3, 0, 1))
	_eye(head, Vector3(-0.1, 0.02, 0.22), 0.05, Vector3(-0.3, 0, 1))
	for s in [-1.0, 1.0]:
		head.tube([Vector3(s * 0.1, 0.12, -0.05), Vector3(s * 0.28, 0.4, -0.18), Vector3(s * 0.32, 0.62, -0.1), Vector3(s * 0.45, 0.75, -0.2)], [0.04, 0.03, 0.02, 0.01], 5, dark, bark, true)
	var glow_eyes := VDMesh.new(34)
	glow_eyes.blob(Vector3(0.1, 0.03, 0.26), Vector3.ONE * 0.028, 0, 0.0, [eye, eye], 0.0, 0.0, 1.0)
	glow_eyes.blob(Vector3(-0.1, 0.03, 0.26), Vector3.ONE * 0.028, 0, 0.0, [eye, eye], 0.0, 0.0, 1.0)
	var tail := VDMesh.new(35)
	tail.tube([Vector3.ZERO, Vector3(0.05, 0.15, -0.35), Vector3(-0.05, 0.4, -0.6), Vector3(0.0, 0.62, -0.7)], [0.09, 0.07, 0.04, 0.01], 6, dark, bark, true)
	return [_part(b, m.lit, "breathe", Transform3D.IDENTITY, shroom, emissive(style, eye)),
		_part(head, m.lit, "head", Transform3D(Basis.IDENTITY, Vector3(0, 1.08, 0.78)), glow_eyes, emissive(style, eye)),
		_part(tail, m.lit, "tail", Transform3D(Basis.IDENTITY, Vector3(0, 1.0, -0.8)))]


static func _crawler(style: StringName, m: Dictionary) -> Array:
	var shell := VDStyle.c(style, "obsidian").lightened(0.15)
	var belly := VDStyle.c(style, "stone_dark")
	var cry0 := VDStyle.c(style, "abyss")
	var cry1 := VDStyle.c(style, "abyss_glow")
	if not VDStyle.shape(style).abyss:
		cry0 = Color.html("3fa7c9")
		cry1 = Color.html("a8f0ff")
	var out := []
	var n := 6
	for i in n:
		var t := float(i) / (n - 1)
		var s := lerpf(0.42, 0.24, absf(t - 0.35) * 1.4)
		var b := VDMesh.new(41 + i)
		b.blob(Vector3.ZERO, Vector3(s * 1.1, s * 0.62, s * 0.55), 2, 0.05, [belly, shell], 0.0, 0.5, 0.0, -0.45)
		for s2 in [-1.0, 1.0]:
			b.tube([Vector3(s2 * s * 0.9, -0.05, 0), Vector3(s2 * s * 1.5, -0.05, 0.05), Vector3(s2 * s * 1.65, -0.3, 0.1)], [0.035, 0.025, 0.01], 4, belly, shell, true)
		var c := VDMesh.new(61 + i)
		if i > 0 and i < n - 1:
			for k in 2 + i % 2:
				var a := (k - 0.5) * 0.5
				var dir := Vector3(sin(a) * 0.5, 1, -0.3).normalized()
				var base := Vector3(sin(a) * s * 0.4, s * 0.45, 0)
				var len := s * (0.9 + 0.3 * (k % 2))
				c.tube([base, base + dir * len * 0.75, base + dir * len], [s * 0.16, s * 0.16, 0.0], 5, cry0, cry1, false)
				for v in range(c.vcount() - 15, c.vcount()):
					c.uv[v] = Vector2(0, 0.8)
		if i == n - 1:
			for s2 in [-1.0, 1.0]:
				c.tube([Vector3(s2 * 0.08, 0.05, s * 0.4), Vector3(s2 * 0.22, 0.12, s * 0.9), Vector3(s2 * 0.3, 0.05, s * 1.3)], [0.02, 0.015, 0.005], 4, belly, cry1, true)
		out.append(_part(b, m.lit, "segment_%d" % i, Transform3D(Basis.IDENTITY, Vector3(0, 0.32, (i - n * 0.5) * 0.34)), c, emissive(style, cry1)))
	return out


static func _hare(style: StringName, m: Dictionary) -> Array:
	var fur := Color.html("1d1a22")
	var fur2 := Color.html("2e2836")
	var mask := Color.html("f1eef4")
	var rune := VDStyle.c(style, "abyss_glow")
	var b := VDMesh.new(71)
	# sitting hare: haunches, chest, mane, paws (scale x4 of a small hare)
	b.blob(Vector3(0, 1.1, -0.5), Vector3(1.1, 1.05, 1.2), 3, 0.04, [fur, fur2], 0.0, 0.5, 0.0, -0.95)
	b.blob(Vector3(0, 1.85, 0.4), Vector3(0.8, 1.0, 0.75), 3, 0.04, [fur, fur2], 0.0, 0.4)
	for i in 9:
		var a := -0.9 + i * 0.22
		b.blob(Vector3(sin(a) * 0.62, 2.25 - absf(a) * 0.3, 0.75 + cos(a) * 0.1), Vector3(0.24, 0.32, 0.18), 1, 0.2, [mask.darkened(0.1), mask], 0.4, 0.2)
	for s in [-1.0, 1.0]:
		b.blob(Vector3(s * 0.35, 0.18, 1.05), Vector3(0.22, 0.16, 0.42), 2, 0.03, [fur, fur2], 0.0, 0.3)
		b.blob(Vector3(s * 0.85, 0.35, -0.2), Vector3(0.36, 0.3, 0.95), 2, 0.03, [fur, fur2], 0.0, 0.3)
	b.blob(Vector3(0, 0.9, -1.65), Vector3(0.35, 0.3, 0.3), 1, 0.2, [mask.darkened(0.1), mask], 0.2, 0.2)
	var r := VDMesh.new(72)
	for i in 7:
		var y := 0.6 + i * 0.28
		r.box(Transform3D(Basis(Vector3.FORWARD, 0.5 * (i % 2 - 0.5)), Vector3(0.95 + 0.04 * (i % 3), y, -0.3)), Vector3(0.05, 0.22, 0.3), rune, 0.0, 0.0, 1.0)
		r.box(Transform3D(Basis(Vector3.FORWARD, -0.5 * (i % 2 - 0.5)), Vector3(-0.95 - 0.04 * (i % 3), y, -0.3)), Vector3(0.05, 0.22, 0.3), rune, 0.0, 0.0, 1.0)
	var head := VDMesh.new(73)
	head.blob(Vector3(0, 0.0, 0.1), Vector3(0.55, 0.5, 0.6), 3, 0.03, [fur, fur2], 0.0, 0.3)
	head.blob(Vector3(0, -0.05, 0.42), Vector3(0.42, 0.33, 0.35), 2, 0.02, [mask.darkened(0.05), mask], 0.0, 0.1)
	head.blob(Vector3(0, -0.02, 0.76), Vector3(0.08, 0.06, 0.05), 0, 0.0, [Color.html("3a2a3a"), Color.html("3a2a3a")], 0.0, 0.0)
	_eye(head, Vector3(0.28, 0.1, 0.5), 0.09, Vector3(0.4, 0, 1))
	_eye(head, Vector3(-0.28, 0.1, 0.5), 0.09, Vector3(-0.4, 0, 1))
	for s in [-1.0, 1.0]:
		head.tube([Vector3(s * 0.2, 0.35, 0), Vector3(s * 0.32, 1.1, -0.1), Vector3(s * 0.38, 1.7, -0.2), Vector3(s * 0.34, 2.05, -0.25)], [0.13, 0.17, 0.12, 0.02], 8, fur, fur2, true)
		head.tube([Vector3(s * 0.22, 0.45, 0.07), Vector3(s * 0.32, 1.15, -0.0), Vector3(s * 0.36, 1.7, -0.1)], [0.05, 0.08, 0.02], 6, mask.darkened(0.2), mask.darkened(0.1), true)
	var tips := VDMesh.new(74)
	for s in [-1.0, 1.0]:
		tips.blob(Vector3(s * 0.34, 2.06, -0.25), Vector3.ONE * 0.07, 1, 0.0, [rune, rune], 0.0, 0.0, 1.0)
		tips.box(Transform3D(Basis(Vector3.FORWARD, s * 0.4), Vector3(s * 0.18, 0.28, 0.55)), Vector3(0.04, 0.16, 0.02), rune, 0.0, 0.0, 1.0)
	var ring := VDMesh.new(75)
	for i in 9:
		var a := TAU * i / 9.0
		var q := Vector3(cos(a) * 2.6, sin(a * 2.0) * 0.25, sin(a) * 2.6)
		ring.rock(q, Vector3(0.3, 0.24, 0.26) * (0.8 + 0.4 * ((i * 7) % 5) / 5.0), 1, VDStyle.c(style, "obsidian"), VDStyle.c(style, "obsidian").lightened(0.15), 0.3, 6, 0.0)
		ring.box(Transform3D(Basis(Vector3.UP, -a), q + Vector3(0, 0.08, 0)), Vector3(0.04, 0.12, 0.22), rune, 0.0, 0.0, 1.0)
	return [_part(b, m.lit, "breathe", Transform3D.IDENTITY, r, emissive(style, rune)),
		_part(head, m.lit, "head", Transform3D(Basis.IDENTITY, Vector3(0, 2.85, 0.55)), tips, emissive(style, rune)),
		_part(ring, emissive(style, rune), "ring", Transform3D(Basis.IDENTITY, Vector3(0, 1.6, -0.2)))]


static var _gloss := {}
static var _emissive := {}


## Glossy variant of the lit material (slimes).
static func gloss(style: StringName) -> ShaderMaterial:
	if not _gloss.has(style):
		var g := (VDMaterials.get_set(style).lit as ShaderMaterial).duplicate() as ShaderMaterial
		g.set_shader_parameter(&"roughness", 0.22)
		g.set_shader_parameter(&"specular", 0.7)
		g.set_shader_parameter(&"rim", 0.45)
		_gloss[style] = g
	return _gloss[style]


## Lit material whose emission mask glows in `col` (eyes, runes, crystal shards).
static func emissive(style: StringName, col: Color) -> ShaderMaterial:
	var key := "%s|%s" % [style, col.to_html()]
	if not _emissive.has(key):
		var g := (VDMaterials.get_set(style).lit as ShaderMaterial).duplicate() as ShaderMaterial
		g.set_shader_parameter(&"glow_color", col)
		g.set_shader_parameter(&"glow_strength", 2.0)
		_emissive[key] = g
	return _emissive[key]


static func clear_cache() -> void:
	_cache.clear()
	_gloss.clear()
	_emissive.clear()
