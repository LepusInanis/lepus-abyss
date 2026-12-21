extends RefCounted

const Island := preload("res://modules/world/island.gd")
const HABITATS := {"perch":"залив","trout":"чаще в заливе","mullet":"открытый берег","moonfish":"ночью у любого берега"}
const SPECIES := {
	"perch":["Окунь","обычный",2],
	"mullet":["Кефаль","обычная",3],
	"trout":["Форель","необычная",6],
	"moonfish":["Лунник","редкий",15]
}
var spot := Vector2.ZERO
var fish := ""
var tension := 0.28
var target := 0.42
var margin := 0.16
var progress := 0.12
var elapsed := 0.0
var held := false
var pulls := 0
var casts := 0
var gulf := false

func near_water(world: Island, p: Vector2) -> bool:
	for step in range(2, 9):
		for i in 16:
			var q := p + Vector2.RIGHT.rotated(TAU * i / 16) * step * 0.5
			if world.ground(q) < -0.08:
				spot = q
				gulf = q.distance_to(Vector2(12,-5)) < 9
				return true
	return false

func cast(world: Island, p: Vector2, clock: float, grade: int, bait: bool) -> bool:
	if grade < 0 or not near_water(world,p):
		return false
	casts += 1
	var roll := world.sample(int(spot.x * 10),int(spot.y * 10),casts + 43)
	var night := clock < 0.25 or clock > 0.75
	var rare := 0.02 + 0.02 * grade + (0.12 if bait else 0.0)
	if night and roll < rare:
		fish = "moonfish"
	elif roll < rare + (0.35 if gulf else 0.14):
		fish = "trout"
	else:
		fish = "perch" if gulf else "mullet"
	margin = 0.14 + grade * 0.025 + (0.025 if bait else 0.0)
	elapsed = 0
	tension = 0.28
	target = 0.42
	progress = 0.12
	pulls = 0
	held = false
	return true

# Return 1 for a landed fish, -1 for escape, 0 while the line is live.
func step(delta: float, reel: bool) -> int:
	if reel and not held:
		pulls += 1
	held = reel
	elapsed += delta
	var speed: float = 1.43 + SPECIES[fish][2] * 0.035
	target = 0.5 + 0.255 * sin(elapsed * speed) + 0.085 * sin(elapsed * 3.7)
	tension = clampf(tension + delta * (0.68 if held else -0.52),0,1)
	var inside := absf(tension - target) <= margin
	progress = clampf(progress + delta * (0.235 if inside else -0.078),0,1)
	if progress >= 1.0 and pulls >= 2:
		return 1
	if elapsed >= 14.0 or tension >= 1.0:
		return -1
	return 0
