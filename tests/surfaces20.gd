extends SceneTree
## A weak placement or a cold strike must not produce a perfect workpiece.
const Save := preload("res://modules/core/save_slot.gd")
const Steps := preload("res://tests/production_steps.gd")

func axe(g: Save.Journey, error: float) -> int:
	assert(g.begin_order("axe0"))
	for step: String in ["haft","carve","bind"]:
		if step=="bind":
			g.workpiece.cut_score = clampf(1-maxf(0,error-g.workpiece.precision)/82.0,.28,1)
		g.step_order(0,step)
	assert(not g.order)
	return g.workshop.tools.axe.left

func _initialize() -> void:
	var g := Save.Journey.new("Стружка",3,true)
	g.guide.configure(false)
	g.inventory.wood = 18
	g.inventory.stone = 2
	g.inventory.ore = 1
	var rough := axe(g,45)
	var fitted := axe(g,0)
	assert(fitted==40 and fitted>rough)
	var r := g.skills.rpg
	var base := g.make_order("sword",false,false)
	g.skills.award("craft",640,"smith")
	assert(r.invest("temper") and r.invest("jig") and r.invest("flux") and r.invest("tongs") and r.invest("draft"))
	var master := g.make_order("sword",false,false)
	assert(master.precision>base.precision and master.boost>base.boost)
	var trained := axe(g,45)
	assert(trained>rough and trained<fitted)
	g.site.add("furnace",Vector2(-1,1),0)
	assert(g.begin_order("ingot") and g.step_order(0,"load")=="В работе")
	var copy := Save.new().decode_text(Save.serialize(g))
	assert(copy and copy.inventory.ore==0 and copy.jobs.ingot.index==1)
	assert(not Steps.craft(copy,"ingot") and copy.inventory.ingot==1 and copy.inventory.ore==0)
	assert(not copy.begin_order("ingot"))
	print("Surfaces20 OK · rough ",rough," trained ",trained," fitted ",fitted," · forge precision ",base.precision," → ",master.precision," · heat ",1+base.boost," → ",1+master.boost)
	quit()
