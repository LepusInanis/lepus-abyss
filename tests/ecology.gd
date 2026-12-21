extends SceneTree
const Slot := preload("res://modules/core/save_slot.gd")
const Ecology := Slot.Journey.Ecology
var checks := 0
var failures := 0

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for version in [1,2]:
		var g := Slot.Journey.new("Лагуна",version)
		var e := g.ecology
		var total := e.animals.size()
		var species := {}
		for a in e.animals:
			species[a.kind] = true
		check(species.size()==9 and total==39,"nine species and population bound")
		check(e.encode()==Slot.Journey.new("Лагуна",version).ecology.encode(),"seeded")
		var a := e.animals[0]
		var before := a.pos
		e.advance(0.2,0.45,a.pos,g.site)
		check(a.state=="flee" and a.pos!=before,"flight")
		a.thirst = 0
		a.hunger = 0
		e.think(a,0.2,0.92,Vector2(25,25),g.site,false)
		check(a.state=="sleep","night sleep")
		a.pos = e.water_source(a.pos)
		a.thirst = 0.9
		e.think(a,0.2,0.42,Vector2(25,25),g.site,false)
		check(a.state=="drink" and a.thirst<0.9,"find water")
		var fox := e.animals[15]
		fox.pos = a.pos
		fox.hunger = 0.9
		e.think(fox,0.2,0.92,Vector2(25,25),g.site,true)
		check(a.absent>0 and fox.state=="eat","predation")
		var valid := true
		var modes := {}
		var cheap := 0
		var began := Time.get_ticks_msec()
		for step in 1250:
			var hero := Vector2.RIGHT.rotated(step*0.007)*(8 if version==1 else 23)
			e.advance(0.2,fposmod(step/1250.0,1.0),hero,g.site)
			cheap += e.far_count
			for animal in e.animals:
				modes[animal.state] = true
				if not e.allowed(animal,animal.pos,g.site):
					valid = false
		print("generator ",version," 250s simulation, ms=",Time.get_ticks_msec()-began," distant decisions=",cheap," states=",modes.keys())
		check(valid and total==e.animals.size(),"stable limits and habitat")
		check(cheap>0 and cheap<total*126,"staggered remote updates")
		check(modes.has_all(["flee","eat","drink","flock","rest","sleep"]),"behavior coverage")
		var slot := Slot.new()
		var saved := Slot.serialize(g)
		var restored := slot.decode_text(saved)
		check(restored!=null and Slot.serialize(restored)==saved,"lossless restore")
		if restored:
			for i in 30:
				e.advance(0.2,0.3,Vector2.ZERO,g.site)
				restored.ecology.advance(0.2,0.3,Vector2.ZERO,restored.site)
			check(e.encode()==restored.ecology.encode(),"deterministic continuation")
		var data := JSON.parse_string(saved) as Dictionary
		data.wildlife.rows[0][1] = 999
		check(not slot.decode_text(JSON.stringify(data)),"reject out of range")
		data.wildlife.rows.pop_back()
		check(not slot.decode_text(JSON.stringify(data)),"reject changed population")
	print("%d ecology checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
