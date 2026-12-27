extends SceneTree

const Save := preload("res://modules/core/save_slot.gd")

func _initialize() -> void:
	var g := Save.Journey.new("Посвящение",3,true)
	g.guide.configure(false)
	g.vitals.mode = 1
	g.position = Vector2(-3.38,1)
	g.workshop.tools.axe = {"grade":0,"left":40}
	assert(g.equip("axe"))
	assert(g.nearest()=="oak")
	var base := g.swing_cost("oak")
	for i in 3:
		var before := g.vitals.stamina
		g.gather()
		assert(g.hit and is_equal_approx(before-g.vitals.stamina,base))
		g.advance_time(1,false)
		assert(is_equal_approx(before-g.vitals.stamina,base))
	g.vitals.stamina = 0
	g.gather()
	assert(not g.hit and "энергии" in g.reason and g.workshop.tools.axe.left==37)
	g.advance_time(4,false)
	assert(g.vitals.stamina>0)
	g.position = Vector2(0.2,-3.49)
	g.vitals.recover(true)
	var top := g.vitals.stamina
	g.gather()
	assert(not g.hit and g.vitals.stamina==top)
	g.workshop.tools.pick = {"grade":0,"left":40}
	assert(g.equip("pick") and g.nearest()=="boulder")
	var stone := g.swing_cost("boulder")
	g.gather()
	assert(g.hit and is_equal_approx(top-g.vitals.stamina,stone) and stone>base)
	g.gather()
	assert(not g.hit and is_equal_approx(top-g.vitals.stamina,stone))
	print("Pick I ",stone," · wrong tool and repeat 0")
	assert(g.equip("axe"))
	g.position = Vector2(-3.38,1)
	g.workshop.tools.axe.grade = 2
	var high := g.swing_cost("oak")
	assert(high<base)
	g.skills.award("logging",g.skills.rpg.threshold(8))
	var r := g.skills.rpg
	var before := g.swing_cost("oak")
	assert(before<high and not r.spent)
	var capacity := r.capacity(40000)
	assert(r.assign({"strength":1,"vitality":2,"endurance":2,"aim":1}))
	g.apply_stats()
	# Swing costs round to tenths. The new curve grants more practice at
	# hero level 9, so a single point can land on the same rounded cost.
	var first := g.swing_cost("oak")
	assert(g.vitals.max_health>100 and g.vitals.max_stamina>100)
	assert(first<=before and r.capacity(40000)>capacity)
	assert(r.assign({"strength":2}))
	g.apply_stats()
	assert(g.swing_cost("oak")<before and g.swing_cost("oak")<=first)
	g.vitals.recover(true)
	var saved := Save.new().decode_text(Save.serialize(g))
	assert(saved and saved.skills.rpg.spent==r.spent and saved.vitals.stamina==g.vitals.stamina)
	print("Labor20 OK · oak I ",base," → III ",high," → trained ",before," → +1 strength ",first," → +3 strength ",g.swing_cost("oak")," · kg ",g.cargo.limit*0.001," · health ",g.vitals.max_health," · energy ",g.vitals.max_stamina)
	quit()
