extends SceneTree

const Main := preload("res://main.gd")
const Steps := preload("res://tests/production_steps.gd")
const Save := Main.SaveSlot

func load_copy(g: Main.Journey) -> Main.Journey:
	var copy := Save.new().decode_text(Save.serialize(g))
	assert(copy!=null)
	return copy

func _initialize() -> void:
	var g := Main.Journey.new("Ясень",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.inventory.merge({"wood":12,"stone":3,"ash":3,"copper_ore":1,"moonstone":1,"ore":3},true)
	g.site.add("forge",Vector2(1,1),0)
	g.site.add("furnace",Vector2(-1,1),0)
	g.site.add("bench",Vector2(0,-1),0)
	assert(Steps.craft(g,"axe0")=="")
	g.workshop.wear("axe")
	assert(Steps.craft(g,"axe0")=="")
	g = load_copy(g)
	assert(g.workshop.tools.axe.left==40 and g.workshop.tools.axe.spares[0].left==39)
	var cells := []
	for row: Array in g.cargo.cells.values():
		if row[0]=="axe":
			cells.append(row)
	assert(cells.size()==2 and cells[0][2]!=cells[1][2])
	for row: Array in cells:
		if row[2]==1:
			assert(g.workshop.choose(row))
	assert(g.workshop.tools.axe.left==39)
	g.workshop.wear("axe")
	g = load_copy(g)
	assert(g.workshop.tools.axe.left==38 and g.workshop.tools.axe.spares[0].left==40)
	assert(g.begin_order("copper"))
	assert(g.step_order(0,"load")=="В работе" and g.inventory.copper_ore==0)
	assert(g.step_order(0,"load")!="В работе" and g.workpiece.index==1)
	var broken: Dictionary = JSON.parse_string(JSON.stringify(g.encode_jobs()))
	broken.rows.copper.marks[0] = -0.1
	assert(not Main.Journey.new("t").restore_jobs(broken))
	g = load_copy(g)
	assert(g.jobs.copper.index==1 and not g.order)
	assert(g.begin_order("copper"))
	for s in ["wash","batch","fuel","heat"]:
		assert(g.step_order(0,s)=="В работе")
	g.step_order(1.95)
	assert(g.workpiece.ready())
	var hot := g.workpiece.heat
	g.cancel_order()
	g.advance_time(1.0,false)
	g = load_copy(g)
	assert(absf(g.jobs.copper.heat-hot)<0.01 and not g.jobs.copper.heating)
	assert(g.begin_order("copper"))
	for s in ["pour","cool"]:
		assert(g.step_order(0,s)=="В работе")
	g.cargo.limit = 1
	assert("Перегруз" in g.step_order(0,"mold"))
	assert(not g.jobs.copper.current() and not g.inventory.get("copper",0))
	g = load_copy(g)
	assert(Steps.craft(g,"copper")=="" and g.inventory.copper==1)
	assert(not g.begin_order("copper") and not g.jobs.has("copper"))
	assert(Steps.craft(g,"copper_ring")=="" and g.inventory.copper_ring==2)
	assert(Steps.craft(g,"handle")=="" and g.inventory.handle==2)
	assert(Steps.craft(g,"bronze_pick")=="" and g.workshop.grade("pick")==2)
	assert(Steps.craft(g,"moon_rod")=="" and g.workshop.grade("rod")==2)
	assert(g.inventory.moonstone==0 and g.inventory.copper_ring==0)
	for i in 2:
		assert(Steps.craft(g,"ingot")=="")
	assert(g.begin_order("haft_sword"))
	for s in ["fuel","heat"]:
		assert(g.step_order(0,s)=="В работе")
	g.cancel_order()
	g = load_copy(g)
	assert(g.begin_order("haft_sword") and g.step_order(0,"reheat")=="В работе")
	g.step_order(1.9)
	g.workpiece.cut_score = 0.3
	for s in ["move","shape/0","strike","flip","shape/4","strike","quench","grind","seat","correct"]:
		assert(g.step_order(0,s)=="В работе",s)
	assert(g.workpiece.corrected and g.step_order(0,"correct")!="В работе")
	assert(g.step_order(0,"join")=="" and g.inventory.sword==1 and not g.jobs)
	assert(g.workshop.tools.axe.left==38 and g.workshop.tools.axe.spares[0].left==40)
	g = load_copy(g)
	assert(g.inventory.sword==1 and g.workshop.tools.axe.left==38)
	print("Work16 · physical copies, escrow resume, heat, capacity, copper, wood, moonstone, forged blade and finish OK")
	quit()
