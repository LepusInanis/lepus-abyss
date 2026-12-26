extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Save := preload("res://modules/core/save_slot.gd")
func _initialize() -> void:
	for grade in 3:
		var g := Save.Journey.new("Ясень",3,true)
		assert(g.gather()=="twig-a" and g.inventory.wood==2)
		g.gather()
		g.position = Vector2(-3,1)
		if grade>0:
			g.site.add("forge" if grade==2 else "bench",Vector2(-2,-1),0)
			g.inventory.board = 2
		var recipe := "axe"+str(grade)
		if grade==2:
			g.inventory.ingot = 1
			g.inventory.wood = 10
			g.inventory.stone = 10
			assert(Steps.craft(g,"axe0")=="" and Steps.craft(g,"pick0")=="")
			assert(Steps.craft(g,recipe)=="")
		else:
			assert(Steps.craft(g,recipe)=="")
		assert(g.hand=="fists")
		assert(g.gather()=="" and not g.hit and g.uses==0)
		assert(g.equip("axe"))
		var n := 0
		var life: int = g.workshop.tools.axe.left
		for i in life:
			g.advance_time(1,false)
			var chopped := g.gather()
			assert(g.hit)
			var left: int = g.workshop.tools.axe.left
			assert(g.gather()=="" and g.workshop.tools.axe.left==left)
			if chopped:
				n += 1
				g.island.insert("test","tree",Vector2(-4.4,1),0.55)
		assert(n>=[10,28,72][grade] and g.hand=="fists" and not g.equip("axe") and g.warning!="")
		var old := g.inventory.duplicate()
		assert(g.workshop.repair("axe",{})!="" and g.workshop.tools.axe.left==0)
		g.inventory.stone = 2
		assert(g.workshop.repair("axe",g.inventory)=="" and g.workshop.tools.axe.left==life)
		assert(g.inventory!=old and g.workshop.repair("axe",g.inventory)!="")
		var before := g.inventory.duplicate()
		for step in 60:
			assert(g.equip("fists") and g.equip("axe"))
		assert(g.inventory==before and g.workshop.tools.size()==(2 if grade==2 else 1))
		print("tier ",grade," · ",n," trees · ",life," valid strikes")
	var a := Save.Journey.new("Тест",3,true)
	a.inventory.wood = 7
	for key in a.Data.TOOLS:
		assert(Steps.craft(a,key+"0")=="")
	assert(a.equip("pick"))
	assert(a.farm("till","radish")!="" and a.cast(false)!="" and a.uses==0)
	assert(a.equip("hoe") and a.farm("till","radish")=="" and a.uses==1)
	assert(a.farm("till","radish")!="" and a.uses==1)
	var b := Save.new().decode_text(Save.serialize(a))
	assert(b!=null and b.hand=="hoe" and a.workshop.tools==b.workshop.tools)
	print("manual hands, repair, invalid actions, persistence OK")
	quit()
