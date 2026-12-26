extends SceneTree
# Controlled A/Bs, not an accelerated playthrough. Same inputs in each arm.
const J:=preload("res://modules/game/journey.gd")
const Schools:=J.Crafting.Schools
const G:=preload("res://modules/game/progression.gd")
const Appraisal:=preload("res://modules/game/appraisal.gd")
var g:J
var n:=0

func recipe_ab(id:String)->void:
	var r:Array=g.workshop.recipes[id]
	assert(g.craft_problem(id).begins_with("Талант · "))
	g.skills.rpg.ranks[id]=1
	assert(not g.craft_problem(id).begins_with("Талант · "))
	var w:=g.make_order(id,false,false)
	assert(id in w.perks and r[0]==w.paid and w.amount==r[3])
	for material:String in w.paid:assert(material in g.ITEMS and w.paid[material]>0)
	for action:String in w.steps:
		if action=="wash":w.form.state.slag=7
		if w.station=="lab":
			w.form.state.grain=w.profile()[0]
			w.form.state.zones[0]=w.profile()[1]
			w.form.state.mode=w.profile()[2]
		if w.heating:w.tick((w.ideal-w.heat)/(w.ideal*.46*(1+w.boost)))
		if action=="strike":assert(w.act("shape/0"))
		assert(w.current()==action and w.act(action),id+" "+action)
	assert(not w.current() and w.finish()>0)
	assert(w.output(r[2]) in g.ITEMS or w.output(r[2]) in g.Data.TOOLS)
	g.skills.rpg.ranks.clear()
	n+=1

func cast_ab(p:Dictionary,point:Vector2)->Array:
	var outcomes:=[]
	for i in 144:
		var f:=J.Angling.new()
		f.perks=p
		f.spot=point
		f.deep=bool(i%2)
		f.gulf=(i%3)==1
		f.lake=(i%3)==2
		f.casts=i
		f.layer=(i/3)%4
		var rig:String=J.Angling.RIGS[(i/8)%4]
		assert(f.cast(g.island,point,.08,1,false,2,rig))
		outcomes.append([f.delay,f.attraction,f.margin,f.fish])
	return outcomes

func fish_ab(p:Dictionary)->Array:
	var results:=[]
	for id:String in J.Angling.SPECIES:
		for depth:int in [1,3]:
			var f:=J.Angling.new()
			f.perks=p
			f.fish=id
			f.rig="spinner"
			f.layer=depth
			f.deep=depth==3
			f.elapsed=1
			f.delay=1
			f.streak=.6 if depth==1 else 1.8
			f.travel=.5
			f.approach(.27 if depth==1 else .78,false)
			results.append([f.interest(),f.pulses])
			f.phase="bite"
			f.pulses=2
			f.hook()
			results.append([f.progress,f.tension])
			f.reserve_line="an_soft" in p and id=="moonfish"
			f.surge_phase=PI/2-.03
			f.fight=.47
			f.surge_phase=PI/2-f.fight*3
			f.tension=.14
			f.step(.01,true,-1)
			results.append([f.wear,f.tension])
			f.tension=.45
			f.progress=.90
			f.step(.01,false,-1)
			results.append([f.progress,f.tension])
			f.escape=1.1 if id=="mullet" else 0
			f.step(.01,false,-1)
			results.append(f.why)
			f.escape=0
			f.fight=0
			f.surge_phase=PI/2
			f.why=""
			f.tension=.999
			f.step(.01,true,-1)
			results.append([f.why,f.progress])
			f.why=""
			f.progress=1
			f.tension=.45
			f.wear=.54
			f.pulls=3
			f.length_cm=f.LENGTH[id]
			f.step(.01,false,-1)
			results.append(f.clean)
	return results

func work_ab(p:Dictionary)->Array:
	var out:=[]
	g.skills.rpg.ranks=p
	g.elixirs.records={"hearth":100}
	for key:String in ["socket_axe","club","steel","sword","spear","pick2","maul","armor.mail","heartwood","ash_haft","board","tower","bow","axe1","armor.cloak","armor.cuirass_leather","stew","soup_trout","berry_bait","game_stew","brew_tide","brew_moon","brew_river","brew_edge","brew_sap","brew_hearth"]:
		var w:=g.make_order(key,false,false)
		var d:=w.form.state
		out.append([w.pour_error(1.3),w.simmer_tolerance(),d.mode,d.zones[0],w.has_jig(),w.purity(),w.effort("assay"),w.effort("strain"),w.effort("infuse"),w.effort("bottle")])
		if w.station=="lab":
			w.marks.assign([1.,1.,.51])
			out.append([w.purity(),w.effort("correct")])
			for i in 3:
				d.grain=i%2
				d.zones[0]=i+1
				d.mode=i
				out.append([w.test_sample("assay"),w.test_sample("infuse"),w.test_sample("strain")])
			continue
		d.slag=1
		out.append(w.wash_grade())
		d.slag=3
		d.prep=1
		out.append(w.alloy())
		if w.station=="forge":
			w.index=w.steps.find("strike")
			w.heat=w.ideal*.9
			w.heating=true
			d.air=2
			w.tick(.05)
			out.append(w.heat)
			d.air=0
			w.tick(2)
			out.append(w.heat)
			w.heat=w.ideal*.99
			w.pump()
			out.append([w.heat,w.effort("shape/0")])
			d.force=2
			w.heat=w.ideal
			w.act("shape/0")
			out.append([d.zones[0],w.contact()])
			d.stress=2
			d.mode=2
			w.act("shape/1")
			out.append(d.stress)
			w.index=w.steps.rfind("strike")
			w.act("shape/2")
			out.append(w.heat)
		for step:String in w.steps:
			w.index=w.steps.find(step)
			d.mode=0
			d.stress=0
			d.zones.assign([4,3,3,4,3])
			if w.carpentry():
				for row in 3:
					d.mode=row
					out.append(w.cut_value())
			d.joint=1
			d.prep=1
			d.cut=1
			d.grain=0
			w.heat=w.ideal*.84
			w.heating=false
			w.marks.clear()
			for i in w.index:w.marks.append(.95)
			w.cut_score=.41
			out.append([w.effort(step),w.can_correct()])
			if step=="strike" and not d.blows[int(w.turned())]:assert(w.act("shape/1"))
			assert(w.act(step))
			out.append([w.marks.back(),w.finish()])
		w.marks.fill(1)
		w.sealed_quality=1
		g.jobs[key]=w
		out.append(g.extra_product(key))
		g.jobs.clear()
	for item:String in g.vitals.NUTRITION:
		g.vitals.health=1
		g.vitals.stamina=1
		g.vitals.fatigue=50
		g.vitals.chill=.5
		g.vitals.water=1
		Schools.meal(g.vitals,item,p)
		out.append([g.vitals.health,g.vitals.stamina,g.vitals.fatigue,g.vitals.chill,g.vitals.water])
	g.skills.rpg.ranks={}
	return out

func _initialize()->void:
	g=J.new("Свет",3,true)
	assert(G.valid_graph(G.TREE))
	var point:=Vector2.ZERO
	for x in range(1,80):
		point=Vector2(x,-5)
		if g.island.ground(point)<-.12:break
	var before_cast:=cast_ab({},point)
	var before_fish:=fish_ab({})
	var before_work:=work_ab({})
	var mouse:=["sm_rim","ck_pan","ck_crust"]
	var failures:=[]
	for id:String in Schools.NODES:
		var p:={id:1}
		if id in g.workshop.recipes:
			recipe_ab(id)

		elif id.begins_with("an_"):
			if fish_ab(p)==before_fish and cast_ab(p,point)==before_cast:failures.append(id)
		elif work_ab(p)==before_work:failures.append(id)
	print("Schools · ",Schools.NODES.size()," · gated techniques ",n," · compare by gesture ",mouse," · no delta ",failures)
	assert(not failures)
	quit()
