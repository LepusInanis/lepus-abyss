class_name VDRaces
extends RefCounted
## Playable races of the visual foundation (TASK-ART-010): Lepus (anthropomorphic hare), Human,
## Draconid. Data follows the TASK-013 race_def draft: stable id, revision, skeleton profile,
## proportion ranges, appearance options, sockets. No gameplay bonuses (not approved).
##
## Model space as in the character library: 1 unit = 1 m, feet on y = 0, facing +Z, character's
## left = +X. Bone names are CLHumanoid's (root, hips, spine, chest, neck, head, eye_l/r, ear_l/r,
## upper_arm/lower_arm/hand_l/r, upper_leg/lower_leg/foot_l/r, tail) plus tail_2.. for long tails,
## so every CLHumanoidAnims clip plays on every race (see VDHeroAnims).

const IDS: Array[StringName] = [&"lepus", &"human", &"draconid"]
const REVISION := 1

## Skeleton profile (metres, at appearance height 1.0). legs: hip socket drop, thigh, shin, ankle
## height. arms: shoulder x / y above the chest bone, upper arm, forearm, hand. head: skull
## radii (x, y, z) and the skull centre above the head bone.
const RACES := {
	&"lepus": {
		"name": "Лепус", "about": "Антропоморфный заяц: длинные уши, сильные задние лапы, мягкий мех.",
		"spine": [0.09, 0.15, 0.175, 0.05], "hip_w": 0.088, "legs": [0.05, 0.36, 0.37, 0.095],
		"arms": [0.165, 0.15, 0.25, 0.23, 0.15], "skull": Vector3(0.086, 0.1, 0.098), "skull_up": 0.1,
		"muzzle": 0.06, "ears": 0.33, "tail": 1, "tail_len": 0.0, "digitigrade": true,
		"height": [0.9, 1.08], "build": [0.0, 1.0],
		"covering": "fur",
	},
	&"human": {
		"name": "Человек", "about": "Привычные пропорции, разнообразие лиц, причёсок и оттенков кожи.",
		"spine": [0.1, 0.17, 0.205, 0.048], "hip_w": 0.095, "legs": [0.05, 0.42, 0.41, 0.075],
		"arms": [0.185, 0.17, 0.29, 0.25, 0.18], "skull": Vector3(0.081, 0.117, 0.099), "skull_up": 0.112,
		"muzzle": 0.0, "ears": 0.0, "tail": 0, "tail_len": 0.0, "digitigrade": false,
		"height": [0.9, 1.1], "build": [0.0, 1.0],
		"covering": "skin",
	},
	&"draconid": {
		"name": "Драконид", "about": "Высокие, широкоплечие, в чешуе; рога, гребень и длинный хвост.",
		"spine": [0.11, 0.18, 0.21, 0.1], "hip_w": 0.11, "legs": [0.055, 0.44, 0.42, 0.11],
		"arms": [0.215, 0.175, 0.31, 0.27, 0.2], "skull": Vector3(0.086, 0.098, 0.108), "skull_up": 0.095,
		"muzzle": 0.1, "ears": 0.0, "tail": 4, "tail_len": 1.05, "digitigrade": true,
		"height": [0.94, 1.1], "build": [0.2, 1.0],
		"covering": "scales",
	},
}

## Appearance options per race (TASK-013 appearance draft). Colours are sRGB albedo.
const OPTIONS := {
	&"lepus": {
		"covering": [["Снежный", "efeae2", "fbf8f2"], ["Русак", "a9875f", "e8dcc6"], ["Лесной", "7b5d43", "d9c6a8"],
			["Пепельный", "8d8a8e", "dcd8dc"], ["Ночной", "34303a", "8f8798"], ["Рыжий", "c07a3e", "f1dcc0"]],
		"eyes": [["Янтарь", "c88a2e"], ["Орех", "6b4a2b"], ["Лёд", "8fc3d8"], ["Фиалка", "9b6cf0"], ["Лист", "6f9a48"]],
		"ears": ["Стоячие", "Висячие", "Надломленное ухо", "Короткие"],
		"face": ["Мягкое", "Узкое", "Скуластое"],
		"hair": ["Без чёлки", "Чёлка", "Грива", "Косичка"],
		"markings": ["Нет", "Маска", "Пятна", "Белый живот"],
	},
	&"human": {
		"covering": [["Светлая", "f0cfb2", "f6dcc4"], ["Тёплая", "d9a77f", "e8bd97"], ["Оливковая", "b98d62", "c9a07a"],
			["Смуглая", "8f6244", "a5765a"], ["Тёмная", "5e3d2b", "74503a"]],
		"eyes": [["Карие", "5a3a22"], ["Серые", "8a96a0"], ["Голубые", "5c8fc4"], ["Зелёные", "5f8c4a"], ["Фиалка", "8a63d6"]],
		"hair_color": [["Чёрные", "1f1b1c"], ["Каштан", "5b3a24"], ["Русые", "9c7a52"], ["Рыжие", "a8532a"], ["Пепел", "c9c3bb"], ["Белые", "eee9e2"]],
		"face": ["Овальное", "Квадратное", "Узкое"],
		"hair": ["Короткие", "Длинные", "Хвост", "Бритые"],
		"markings": ["Нет", "Веснушки", "Шрам", "Татуировка Бездны"],
	},
	&"draconid": {
		"covering": [["Бронзовая", "8a6a3e", "d7b27a"], ["Изумрудная", "3f6b4c", "a8c48a"], ["Пепельная", "5b5a60", "b9b3a8"],
			["Лазурная", "3e5f86", "a9c3d8"], ["Обсидиан", "2a2530", "7d6a92"], ["Охра", "a7652f", "e5bf86"]],
		"eyes": [["Золото", "e0b23a"], ["Медь", "c46a2a"], ["Изумруд", "4fb36a"], ["Лёд", "a8d8ea"], ["Фиалка", "a77cf6"]],
		"horns": ["Изогнутые", "Прямые", "Короны", "Сломанный рог"],
		"face": ["Широкая морда", "Узкая морда", "Тупая морда"],
		"crest": ["Гребень", "Шипы", "Гладкий"],
		"markings": ["Нет", "Полосы", "Светлое брюхо", "Руны"],
	},
}

## Clothing palettes shared by all races (demo outfits until the gear stage).
const OUTFITS := [
	["Путник", "6d5a42", "3e4a3a", "4a3a2c", "c9b48a"],   # tunic, trousers, boots, trim
	["Лесничий", "4f6a3e", "5a4a36", "3a2e24", "b49a5a"],
	["Ремесленник", "8a5a3a", "4a4846", "2e2a28", "d8c49a"],
	["Мистик", "3a3148", "2c2836", "1f1b24", "9b6cf0"],
]

## Sockets (TASK-013 bone profile): bone + local offset. Gear stage attaches models here.
const SOCKETS := {
	&"hand_r": [&"hand_r", Vector3(0, -0.07, 0.01)], &"hand_l": [&"hand_l", Vector3(0, -0.07, 0.01)],
	&"back": [&"chest", Vector3(0, 0.04, -0.15)], &"belt_l": [&"hips", Vector3(0.14, 0.02, 0.03)],
	&"belt_r": [&"hips", Vector3(-0.14, 0.02, 0.03)], &"belt_back": [&"hips", Vector3(0, 0.03, -0.13)],
	&"head": [&"head", Vector3(0, 0.2, 0.0)],
}

static var _rigs := {}


static func get_def(id: StringName) -> Dictionary:
	return RACES.get(id, RACES[&"human"])


## Default appearance (TASK-013 appearance draft keys). All indices are option indices.
static func default_appearance(id: StringName) -> Dictionary:
	return {"race": id, "height": 1.0, "build": 0.5, "face": 0, "eyes": 0, "covering": 1 if id != &"human" else 1,
		"hair": 0, "hair_color": 1, "ears": 0, "horns": 0, "crest": 0, "markings": 0, "outfit": 0, "seed": 7}


## A varied appearance for galleries (deterministic from seed).
static func random_appearance(id: StringName, seed_value: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var a := default_appearance(id)
	var o: Dictionary = OPTIONS[id]
	var hr: Array = (RACES[id] as Dictionary).height
	a.height = snappedf(r.randf_range(hr[0], hr[1]), 0.01)
	a.build = snappedf(r.randf(), 0.05)
	for k in ["face", "eyes", "covering", "hair", "hair_color", "ears", "horns", "crest", "markings"]:
		if o.has(k):
			a[k] = r.randi() % (o[k] as Array).size()
	a.outfit = r.randi() % OUTFITS.size()
	a.seed = seed_value
	return a


## Shared rig per race (bone offsets at height 1.0; height scales the node).
static func rig(id: StringName) -> CLRig:
	if _rigs.has(id):
		return _rigs[id]
	var d := get_def(id)
	var sp: Array = d.spine
	var lg: Array = d.legs
	var ar: Array = d.arms
	var hips := float(lg[0]) + float(lg[1]) + float(lg[2]) + float(lg[3])
	var r := CLRig.new(StringName("hero_%s" % id))
	r.add(&"root", &"", Vector3.ZERO)
	r.add(&"hips", &"root", Vector3(0, hips, 0))
	r.add(&"spine", &"hips", Vector3(0, sp[0], 0))
	r.add(&"chest", &"spine", Vector3(0, sp[1], 0))
	r.add(&"neck", &"chest", Vector3(0, sp[2], 0.0 if id == &"human" else 0.01))
	r.add(&"head", &"neck", Vector3(0, sp[3], 0.01 if id == &"draconid" else 0.0))
	var sk: Vector3 = d.skull
	var cy: float = d.skull_up
	# eyes on the skull front; blink scales these bones
	var ex := sk.x * 0.42
	var ey := cy + sk.y * 0.05
	var ez := sk.z * 0.86
	if id == &"lepus":
		ex = sk.x * 0.6
		ez = sk.z * 0.74
	elif id == &"draconid":
		ex = sk.x * 0.56
		ey = cy + sk.y * 0.12
		ez = sk.z * 0.8
	r.add(&"eye_l", &"head", Vector3(ex, ey, ez))
	r.add(&"eye_r", &"head", Vector3(-ex, ey, ez))
	r.add(&"ear_l", &"head", Vector3(sk.x * 0.42, cy + sk.y * 0.82, -sk.z * 0.25))
	r.add(&"ear_r", &"head", Vector3(-sk.x * 0.42, cy + sk.y * 0.82, -sk.z * 0.25))
	for s in [["l", 1.0], ["r", -1.0]]:
		var n: String = s[0]
		var x: float = s[1]
		r.add(StringName("upper_arm_" + n), &"chest", Vector3(float(ar[0]) * x, ar[1], -0.01))
		r.add(StringName("lower_arm_" + n), StringName("upper_arm_" + n), Vector3(0, -float(ar[2]), 0))
		r.add(StringName("hand_" + n), StringName("lower_arm_" + n), Vector3(0, -float(ar[3]), 0))
		r.add(StringName("upper_leg_" + n), &"hips", Vector3(float(d.hip_w) * x, -float(lg[0]), 0))
		r.add(StringName("lower_leg_" + n), StringName("upper_leg_" + n), Vector3(0, -float(lg[1]), 0.0))
		r.add(StringName("foot_" + n), StringName("lower_leg_" + n), Vector3(0, -float(lg[2]), -0.02 if d.digitigrade else 0.0))
	var tl: float = d.tail_len
	var tn: int = d.tail
	r.add(&"tail", &"hips", Vector3(0, -0.02, -0.12))
	var droop := [0.0, -0.13, -0.16, -0.1, -0.06, -0.04]
	for i in range(1, tn):
		var seg := tl / tn
		var dy: float = droop[mini(i, droop.size() - 1)]
		r.add(StringName("tail_%d" % (i + 1)), &"tail" if i == 1 else StringName("tail_%d" % i), Vector3(0, dy, -sqrt(maxf(seg * seg - dy * dy, 0.01))))
	r.meta = {"hips": hips, "race": id, "skull": sk, "skull_up": cy}
	_rigs[id] = r
	return r


## Hip height of the race rig (animation retargeting scale = hips / CLHumanoid hips 0.5).
static func hips_height(id: StringName) -> float:
	return float(rig(id).meta.hips)


static func top_height(id: StringName) -> float:
	var r := rig(id)
	var d := get_def(id)
	return r.pos(&"head").y + float(d.skull_up) + (d.skull as Vector3).y + float(d.ears) * 0.9


## TASK-013 race_def view of a race (for Codex / save data).
static func race_def(id: StringName) -> Dictionary:
	var d := get_def(id)
	var r := rig(id)
	return {"id": String(id), "revision": REVISION, "name": d.name, "skeleton": String(r.id), "bones": r.names.size(),
		"height_range": d.height, "build_range": d.build, "covering": d.covering,
		"options": (OPTIONS[id] as Dictionary).keys(), "sockets": SOCKETS.keys(), "bonuses": "not approved"}
