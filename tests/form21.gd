extends SceneTree
const Save := preload("res://modules/core/save_slot.gd")
const Steps := preload("res://tests/production_steps.gd")
const Parcel := preload("res://modules/game/parcel.gd")

func fixture() -> Save.Journey:
	var g := Save.Journey.new("Стружка",3,true)
	g.guide.configure(false)
	g.vitals.mode=1
	g.inventory.merge({"wood":12,"ash":2,"ore":4},true)
	g.site.add("forge",Vector2(1,1),0)
	g.site.add("furnace",Vector2(-1,1),0)
	g.site.add("bench",Vector2(0,-1),0)
	return g

func batch(ash: bool, trained: bool, light: bool, rough: bool) -> Dictionary:
	var g:=fixture()
	if trained:g.skills.award("craft",640,"smith")
	var xp:=int(g.skills.xp.craft)
	var saved := Save.new()
	assert(g.begin_order("batch_iron"))
	var metal := g.workpiece
	for step: String in metal.steps:
		if step=="wash" and rough:metal.cut_score=.36
		if step=="pour":g.step_order((metal.ideal-metal.heat)/(metal.ideal*.46*(1+metal.boost)))
		g.step_order(.2,step)
	assert(g.inventory.ingot==(1 if rough else 2))
	var key:="ash_haft" if ash else "wood_handle"
	assert(g.begin_order(key))
	var wood := g.workpiece
	wood.form.state.grain=int(not ash)
	for step: String in wood.steps:
		if wood.carpentry():
			for lane in [1,0,2]:
				if not wood.knot(lane):
					wood.form.state.mode=lane
					break
		g.step_order(.3,step)
	assert(not g.order)
	key="ash_axe" if ash else "socket_axe"
	assert(g.begin_order(key))
	var w := g.workpiece
	w.assisted=true
	for step: String in w.steps:
		if step=="move":g.step_order((w.ideal-w.heat)/(w.ideal*.46*(1+w.boost)))
		if step=="strike":
			w.form.state.mode=int(w.turned())
			var hits: Array = [4,2] if w.turned() else [3,4,4]
			if rough:hits=[0]
			for i: int in hits:
				var before:=w.form.error()
				assert(g.step_order(.52,"shape/"+str(i))=="В работе")
				assert(rough or w.form.error()<before)
			if not w.turned():
				var serial:=w.serial
				g.cancel_order()
				g=saved.decode_text(Save.serialize(g))
				assert(g and g.begin_order(key))
				assert(g.workpiece.serial==serial)
				for k: String in w.form.state:
					if k in ["fuel","elapsed","effort"]:assert(is_equal_approx(w.form.state[k],g.workpiece.form.state[k]),k)
					else:assert(w.form.state[k]==g.workpiece.form.state[k],k)
				w=g.workpiece
				w.assisted=true
		if step=="join":w.form.state.joint=int(light)
		g.step_order(.35,step)
	assert(not g.order and g.equip("axe"))
	var tool: Dictionary=g.workshop.tools.axe
	assert(g.inventory.get("handle",0)==0 and g.inventory.get("ash_haft",0)==int(ash))
	var cost:=g.swing_cost("oak")
	var mass:=g.cargo.mass({},g.workshop.tools)
	var faults:int=w.form.error()+w.form.state.stress
	g.cargo.sync(g.inventory,g.workshop.tools)
	for addr: String in g.cargo.cells:
		if g.cargo.cells[addr][0]=="axe":
			var p:=Parcel.packet(g,addr)
			assert(Parcel.decode(JSON.parse_string(JSON.stringify(p))).form==tool.form)
			p.form=p.form.duplicate()
			p.form.trim=500
			assert(not Parcel.decode(p))
	var copy:=saved.decode_text(Save.serialize(g))
	assert(copy and copy.workshop.tools.axe==tool and copy.swing_cost("oak")==cost)
	print(key," trained ",trained," light ",light," rough ",rough," · seconds ",snappedf(metal.form.state.elapsed+wood.form.state.elapsed+w.form.state.elapsed,.01)," effort ",snappedf(100-g.vitals.stamina,.1)," flaws ",faults," grade ",tool.form.quality," life ",tool.left," grams ",mass," swing ",cost," XP ",g.skills.xp.craft-xp)
	return {"cost":cost,"mass":mass,"life":tool.left,"q":tool.form.quality,"spent":100-g.vitals.stamina}

func _initialize() -> void:
	var base:=batch(false,false,false,false)
	var light:=batch(false,false,true,false)
	var robust:=batch(true,false,false,false)
	var trained:=batch(false,true,false,false)
	var rough:=batch(false,false,false,true)
	assert(base.q>rough.q and base.life>rough.life and base.cost<rough.cost)
	assert(robust.mass>base.mass and robust.life>base.life and robust.cost>base.cost)
	assert(light.mass<base.mass and light.life<base.life and light.cost<base.cost)
	assert(trained.spent<base.spent)
	var g:=fixture()
	assert(g.begin_order("ash_haft"))
	for step: String in g.workpiece.steps:g.step_order(0,step)
	assert(g.inventory.ash_haft==1)
	assert(g.begin_order("batch_iron"))
	g.step_order(0,"load")
	g.cancel_order()
	var raw: Dictionary=JSON.parse_string(Save.serialize(g))
	var data:Dictionary=g.jobs.batch_iron.encode()
	data.profile.zones[0]=12
	assert(not g.make_order("batch_iron",false,false).restore(JSON.parse_string(JSON.stringify(data))))
	assert(raw.skills.rpg.schema==4 and g.skills.rpg.apprenticeship)
	print("Form21 · two charges · two woods · interruption · 5-zone profiles · damage · ownership OK")
	quit()
