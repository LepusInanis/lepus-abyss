extends RefCounted

# Simulate actual input and heat control, never bypass production in fixtures.
static func drive(app: Node) -> void:
	assert(app.screen=="working" and app.game.order)
	for i in 20:
		var w: RefCounted = app.game.workpiece
		if w.heating:
			app._physics_process((w.ideal-w.heat)/(w.ideal*0.46*(1+w.boost)))
		app.command("work/act")
		if not app.game.order:
			return
	assert(false,"incomplete UI order")

static func craft(g: RefCounted, key: String) -> String:
	if not g.begin_order(key):
		return g.craft_problem(key)
	var note := ""
	for i in 20:
		var w: RefCounted = g.workpiece
		if w.heating:
			g.step_order((w.ideal-w.heat)/(w.ideal*0.46*(1+w.boost)))
		note = g.step_order(0,w.current() if w.current() else "claim")
		if not g.order:
			return note
	return "Незаконченная работа"
