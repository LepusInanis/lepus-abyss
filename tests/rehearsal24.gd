extends SceneTree
# Controlled comparison: same material, workbench, elapsed time and tool path.
const Main:=preload("res://main.gd")
const Save:=Main.SaveSlot
const Demo:=preload("res://modules/ui/rehearsal.gd")
var app:=Main.new()

func _initialize()->void:
	run.call_deferred()

func run()->void:
	app.slot=Save.new("user://rehearsal.json")
	root.add_child(app)
	app.set_physics_process(false)
	var g:=Main.Journey.new("Пример",3,true)
	g.guide.configure(false)
	g.encounter.mode=1
	g.inventory.merge({"wood":6,"ingot":2},true)
	g.skills.award("craft",12,"smith")
	g.site.add("forge",Vector2(1,1),0)
	app.start(g)
	app.ui.set_meta("jig_assist",true)
	app.start_work("sword")
	assert(not app.ui.has_meta("jig_assist"))
	var board:=app.production
	var w:=g.workpiece
	for i in 2:
		var before:=Save.serialize(g)
		var score:=w.cut_score
		var stage:=w.index
		for action in ["work/help","work/assist","work/act","work/shape0","work/fixture"]:
			app.command(action)
		assert(w.index==stage and w.cut_score==score and Save.serialize(g)==before)
		for point:Vector2 in [board.origin,board.goal]:
			var e:=InputEventScreenTouch.new()
			e.position=point
			e.pressed=point==board.origin
			board._gui_input(e)
		assert(w.index==stage+1)
	assert(w.heating)
	if not board.help:app.command("work/help")
	g.step_order(5.)
	assert(w.heat>w.ideal*1.1 and g.step_order(0,"move")=="В работе")
	assert(g.step_order(0,"strike")!="В работе")
	var heat:=w.heat
	g.step_order(10.)
	assert(w.heat<heat)
	for key:String in ["sword","flux_iron","handle","bag.pouch","stew","brew_tide","armor.mantle"]:
		var trials:=[]
		for show:bool in [false,true]:
			var piece:=g.make_order(key,false,false)
			board.motion=preload("res://modules/ui/work_motion.gd").new()
			board.plan=piece
			board.help=show
			for action:String in piece.steps:
				if piece.heating:piece.tick((piece.ideal-piece.heat)/(.46*piece.ideal*(1.+piece.boost)))
				board.refresh()
				var before:=JSON.stringify(piece.encode())
				if show:
					for t:float in [.05,.4,.7,.95]:
						assert(Demo.cursor(board,t).is_finite() and Demo.explain(board))
				assert(before==JSON.stringify(piece.encode()))
				piece.cut_score=.81
				if action=="strike":assert(piece.act("shape/1"))
				assert(piece.act(action),key+action)
			trials.append([piece.encode(),piece.finish(),piece.cut_score])
		assert(trials[0]==trials[1],key)
	# A real correction removes sediment and costs effort. Neither opening
	# the trace nor skipping the corrective operation confers this benefit.
	var yields:=[]
	for mend:bool in [false,true]:
		var potion:=g.make_order("brew_tide",false,false)
		assert(potion.act("assay"))
		potion.form.state.zones[0]=3
		assert(potion.act("infuse") and potion.act("strain"))
		assert(potion.bad_samples()==1 and potion.can_correct())
		if mend:
			assert(potion.effort("correct")>0 and potion.act("correct"))
			assert(not potion.can_correct() and not potion.bad_samples())
		assert(potion.act("bottle"))
		yields.append(potion.output("elixir.tide"))
	assert(yields==["elixir.tide","elixir.tide.prime"])
	print("Rehearsal24 · gestures, legacy help, rejected raw commands, heat, blank, score and 7 independent comparisons OK")
	quit()
