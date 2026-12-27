extends SceneTree

const Save := preload("res://modules/core/save_slot.gd")

func _initialize() -> void:
	var g := Save.Journey.new("Сеть",2)
	g.guide.configure(false)
	g.workshop.tools.rod = {"grade":0,"left":40}
	assert(g.equip("rod"))
	g.position = Vector2(4,-3)
	assert(not g.cast_error(false))
	var q := g.line.spot
	var summary := {}
	for strategy in ["plain","bait","berry","spinner","retrieve","hold"]:
		var rig: String = "spinner" if strategy in ["retrieve","hold"] else strategy
		var attempts := {}
		var strikes := {}
		var total := 0
		g.line.casts = 0
		g.inventory.bait = 200
		g.inventory.berry = 200
		g.inventory.spinner = 1
		for cast_no in 200:
			assert(not g.cast(rig=="bait",q,0,rig))
			assert(g.line.rig==rig)
			assert(g.line.delay>=3.5)
			var species := g.line.fish
			attempts[species] = attempts.get(species,0)+1
			for i in 300:
				var pulling: bool = strategy=="hold" or (strategy=="retrieve" and i%32<17)
				if g.reel(.05,pulling)!=0: break
				if g.line.phase=="bite":
					total += 1
					strikes[species] = strikes.get(species,0)+1
					break
			g.cancel_fishing()
		summary[strategy] = total
		print("F10 ",strategy," · ",total,"/200 · ",strikes," / ",attempts)
		assert(g.inventory.spinner==1 and g.workshop.tools.rod.left==40)
		assert(g.inventory.bait==(0 if rig=="bait" else 200))
		assert(g.inventory.berry==(0 if rig=="berry" else 200))
	assert(summary.plain<70 and summary.berry>summary.plain and summary.bait>summary.berry+45)
	assert(summary.retrieve>summary.spinner+90 and summary.retrieve>summary.hold+32)
	var r := g.skills.rpg
	# Test the third unlock at the actual apprenticeship boundary.
	r.earn("angler",r.threshold(3,"angler")-1)
	assert(r.available("angler")==2)
	r.earn("angler",1)
	assert(r.available("angler")==3)
	assert(r.invest("line") and r.invest("release") and r.invest("twitch"))
	assert(g.cast(false,q,0,"spinner")=="")
	for i in 56: g.reel(.05,i%32<17)
	assert(g.line.pulses>0)
	var before := g.line.interest()
	r.ranks.erase("twitch")
	assert(is_equal_approx(before-g.line.interest(),.12))
	print("Line20 OK · stationary, bait, berry and three retrieve strategies")
	quit()
