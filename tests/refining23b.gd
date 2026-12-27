extends SceneTree
# Controlled station fixtures. The route film separately sources its own ore.
const Save := preload("res://modules/core/save_slot.gd")
const Steps := preload("res://tests/production_steps.gd")
func fixture()->Save.Journey:
	var g:=Save.Journey.new("Искра",3,true)
	g.guide.configure(false)
	g.encounter.mode=1
	g.inventory.merge({"wood":6,"ore":2,"stone":1,"handle":1},true)
	g.site.add("forge",Vector2(1,1),0)
	g.site.add("furnace",Vector2(-1,1),0)
	return g

func smelt(key:String,clean:bool)->Save.Journey:
	var g:=fixture()
	assert(g.begin_order(key))
	var w:=g.workpiece
	assert(w.preview())
	for step:String in w.steps:
		if step=="wash":
			w.form.state.slag=7 if clean else 0
			w.cut_score=w.wash_grade()
		if step=="pour":g.step_order((w.ideal-w.heat)/(w.ideal*.46*(1+w.boost)))
		g.step_order(0,step)
		if step=="batch":
			g.cancel_order()
			g=Save.new().decode_text(Save.serialize(g))
			assert(g and g.begin_order(key))
			w=g.workpiece
	assert(not g.order and not g.jobs and g.inventory.wood==5)
	print(key," · clean ",clean," · ",g.finish_label)
	assert(g.inventory.stone==int(key!="flux_iron"))
	assert(g.inventory.get("ingot",0)==(0 if clean and key=="flux_iron" else (2 if key=="flux_iron" or clean and key=="batch_iron" else 1)))
	assert(g.inventory.get("fine_iron",0)==(2 if clean and key=="flux_iron" else 0))
	return Save.new().decode_text(Save.serialize(g))

func _initialize()->void:
	for key:String in ["ingot","batch_iron","flux_iron"]:
		smelt(key,false)
		var g:=smelt(key,true)
		assert(g)
		if key=="ingot":continue
		var sword:= "fine_sword" if key=="flux_iron" else "haft_sword"
		var issue:=Steps.craft(g,sword)
		assert(not issue,issue)
		assert(g.inventory.sword==1 and not g.inventory.get("ingot",0) and not g.inventory.get("fine_iron",0))
		print(sword," · ",g.finish_label)
		assert(Save.new().decode_text(Save.serialize(g)))
	quit()
