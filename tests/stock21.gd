extends SceneTree
const Save := preload("res://modules/core/save_slot.gd")
const Steps := preload("res://tests/production_steps.gd")

func _initialize() -> void:
	var g := Save.Journey.new("Ткань",3,true)
	g.guide.configure(false)
	g.inventory.merge({"fiber":3,"wheat":2,"radish":2,"wood":5,"handle":1,"ingot":1,"stone":4,"board":2},true)
	g.site.add("fire",Vector2(1,1),0)
	g.site.add("forge",Vector2(-1,1),0)
	g.site.parts[0].lit=true
	g.site.parts[0].fuel=30
	assert(g.begin_order("bag.pouch"))
	g.workpiece.form.state.prep=1
	assert(g.step_order(.2,"cut")=="В работе" and g.inventory.fiber==0)
	g.cancel_order()
	assert(not Steps.craft(g,"bag.pouch") and g.inventory.fiber==1)
	assert(g.inventory["bag.pouch"]==1 and not g.begin_order("bag.pouch"))
	for i in [0,1]:
		assert(g.begin_order("stew"))
		g.workpiece.form.state.grain=i
		for step: String in g.workpiece.steps:g.step_order(.1,step)
		assert(g.inventory.stew==(1 if i==0 else 3))
	g.skills.award("craft",640,"smith")
	g.skills.rpg.ranks["temper"]=1 # test fixture requires 15% smithing skill
	assert(g.begin_order("socket_axe"))
	var w:=g.workpiece

	for step: String in w.steps:
		if step=="move":g.step_order((w.ideal-w.heat)/(w.ideal*.46*(1+w.boost)))
		if step=="strike":
			var off:=w.form.error()
			assert(g.step_order(.22,"fixture")=="В работе" and w.form.error()==off-2)
		if step=="join":w.form.state.joint=1
		g.step_order(.1,step)
	assert(not g.order)
	var axe: Dictionary=g.workshop.tools.axe
	var cap:=g.Crafting.capacity(axe)
	assert(cap==133)
	axe.left=0
	assert(not g.workshop.repair("axe",g.inventory) and axe.left==cap)
	assert(g.workshop.repair("axe",g.inventory) and g.inventory.board==1)
	g.cargo.sync(g.inventory,g.workshop.tools)
	var saved:=Save.new().decode_text(Save.serialize(g))
	assert(saved and saved.workshop.tools.axe==axe)
	print("Stock21 OK · nested pouch −2 fiber · soup ×1 / ×2 · two zones per jig · repaired ",cap,"/144")
	quit()
