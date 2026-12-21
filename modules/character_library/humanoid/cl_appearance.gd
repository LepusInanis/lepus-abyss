class_name CLAppearance
extends Resource
## Look of a humanoid (lepus traveller): fur, eyes, ears, proportions, outfit and accessories.
## Deterministic: CLAppearance.from_seed(n) always gives the same look. Every field can be
## overridden afterwards; call CLCharacter.rebuild() (or set `appearance` again) to apply.

const LEPUS_INK := Color(0.09, 0.08, 0.11)
const LEPUS_BONE := Color(0.95, 0.94, 0.97)
const LEPUS_VIOLET := Color(0.52, 0.30, 0.86)

const FURS := {
	&"snow": [Color(0.95, 0.94, 0.93), Color(1.0, 0.99, 0.98)],
	&"cream": [Color(0.93, 0.84, 0.70), Color(0.99, 0.95, 0.88)],
	&"ash": [Color(0.62, 0.62, 0.66), Color(0.86, 0.86, 0.88)],
	&"hazel": [Color(0.62, 0.45, 0.30), Color(0.90, 0.80, 0.66)],
	&"cocoa": [Color(0.38, 0.27, 0.21), Color(0.72, 0.60, 0.50)],
	&"ink": [Color(0.16, 0.15, 0.19), Color(0.42, 0.40, 0.46)],
	&"dusk": [Color(0.46, 0.42, 0.58), Color(0.80, 0.76, 0.88)],
}
const EYES := [Color(0.08, 0.07, 0.10), Color(0.30, 0.18, 0.10), Color(0.12, 0.30, 0.42), Color(0.42, 0.24, 0.70)]
const EAR_STYLES := [&"up", &"up", &"lop", &"split"]
const HEADWEAR := [&"none", &"hood", &"straw_hat", &"miner_helmet", &"bucket_hat", &"band"]

## Outfit presets: main cloth, second cloth (trousers / bag), accent (belt, trims), headwear.
const OUTFITS := {
	&"traveler": {"main": Color(0.27, 0.46, 0.52), "second": Color(0.45, 0.33, 0.24), "accent": Color(0.30, 0.20, 0.13), "head": &"none", "scarf": true, "cloak": true, "backpack": true, "pouch": true},
	&"farmer": {"main": Color(0.92, 0.86, 0.72), "second": Color(0.36, 0.52, 0.30), "accent": Color(0.55, 0.38, 0.22), "head": &"straw_hat", "scarf": false, "cloak": false, "backpack": false, "pouch": true, "overalls": true},
	&"miner": {"main": Color(0.40, 0.41, 0.44), "second": Color(0.30, 0.25, 0.22), "accent": Color(0.62, 0.42, 0.20), "head": &"miner_helmet", "scarf": false, "cloak": false, "backpack": false, "pouch": true, "apron": true},
	&"fisher": {"main": Color(0.93, 0.74, 0.22), "second": Color(0.24, 0.32, 0.45), "accent": Color(0.20, 0.24, 0.30), "head": &"bucket_hat", "scarf": false, "cloak": false, "backpack": false, "pouch": true},
	&"abyss": {"main": Color(0.12, 0.11, 0.15), "second": Color(0.20, 0.18, 0.25), "accent": Color(0.52, 0.30, 0.86), "head": &"hood", "scarf": true, "cloak": true, "backpack": false, "pouch": false},
}

@export var seed := 0
@export var fur := Color(0.95, 0.94, 0.93)
@export var fur_light := Color(1.0, 0.99, 0.98)
@export var inner_ear := Color(0.93, 0.62, 0.66)
@export var eye := Color(0.08, 0.07, 0.10)
@export var ears: StringName = &"up"
@export var outfit: StringName = &"traveler"
@export var cloth_main := Color(0.27, 0.46, 0.52)
@export var cloth_second := Color(0.45, 0.33, 0.24)
@export var cloth_accent := Color(0.30, 0.20, 0.13)
@export var headwear: StringName = &"none"
@export var scarf := true
@export var scarf_colors: Array[Color] = [LEPUS_INK, LEPUS_BONE, LEPUS_VIOLET]
@export var cloak := true
@export var backpack := true
@export var pouch := true
@export var overalls := false
@export var apron := false
@export_range(0.85, 1.15) var girth := 1.0
@export_range(0.85, 1.12) var height_scale := 1.0
@export_range(0.8, 1.2) var ear_length := 1.0


## Applies one of OUTFITS (keeps fur, ears and proportions).
func set_outfit(name: StringName) -> void:
	var o: Dictionary = OUTFITS.get(name, OUTFITS[&"traveler"])
	outfit = name
	cloth_main = o.main
	cloth_second = o.second
	cloth_accent = o.accent
	headwear = o.head
	scarf = o.scarf
	cloak = o.cloak
	backpack = o.backpack
	pouch = o.pouch
	overalls = o.get("overalls", false)
	apron = o.get("apron", false)


static func from_seed(n: int, outfit_name: StringName = &"") -> CLAppearance:
	var a := CLAppearance.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["cl_appearance", n])
	a.seed = n
	var fur_keys := FURS.keys()
	var f: Array = FURS[fur_keys[rng.randi() % fur_keys.size()]]
	a.fur = f[0]
	a.fur_light = f[1]
	a.inner_ear = Color(0.93, 0.62, 0.66).lerp(LEPUS_VIOLET, 0.35 if rng.randf() < 0.25 else 0.0)
	a.eye = EYES[rng.randi() % EYES.size()]
	a.ears = EAR_STYLES[rng.randi() % EAR_STYLES.size()]
	var names := OUTFITS.keys()
	a.set_outfit(outfit_name if outfit_name != &"" else names[rng.randi() % names.size()])
	# gentle colour variation of the outfit
	a.cloth_main = _jitter(a.cloth_main, rng)
	a.cloth_second = _jitter(a.cloth_second, rng)
	if rng.randf() < 0.3 and a.headwear == &"none":
		a.headwear = &"band"
	a.girth = rng.randf_range(0.92, 1.1)
	a.height_scale = rng.randf_range(0.93, 1.06)
	a.ear_length = rng.randf_range(0.88, 1.12)
	return a


## Hand-made looks used by the demo and as sensible defaults.
static func preset(name: StringName) -> CLAppearance:
	var a := CLAppearance.new()
	a.set_outfit(name if CLAppearance.OUTFITS.has(name) else &"traveler")
	match name:
		&"farmer":
			a.fur = FURS[&"hazel"][0]
			a.fur_light = FURS[&"hazel"][1]
			a.ears = &"lop"
		&"miner":
			a.fur = FURS[&"ash"][0]
			a.fur_light = FURS[&"ash"][1]
			a.girth = 1.08
		&"fisher":
			a.fur = FURS[&"cream"][0]
			a.fur_light = FURS[&"cream"][1]
			a.ears = &"split"
		&"abyss":
			a.fur = FURS[&"ink"][0]
			a.fur_light = FURS[&"ink"][1]
			a.eye = EYES[3]
			a.inner_ear = LEPUS_VIOLET
			a.scarf_colors = [LEPUS_BONE, LEPUS_VIOLET, LEPUS_BONE]
	return a


static func _jitter(c: Color, rng: RandomNumberGenerator) -> Color:
	return Color.from_hsv(fposmod(c.h + rng.randf_range(-0.03, 0.03), 1.0), clampf(c.s * rng.randf_range(0.85, 1.12), 0.0, 1.0), clampf(c.v * rng.randf_range(0.9, 1.08), 0.0, 1.0))


## Stable key for mesh caching.
func cache_key() -> String:
	return str([fur.to_html(), fur_light.to_html(), inner_ear.to_html(), eye.to_html(), ears, cloth_main.to_html(), cloth_second.to_html(), cloth_accent.to_html(), headwear, scarf, scarf_colors, cloak, backpack, pouch, overalls, apron, snappedf(girth, 0.01), snappedf(ear_length, 0.01)]).md5_text()
