extends Control
## Two equivalent gestures: bring the highlighted part to its socket, or touch
## the two in order. Outside moves never commit a batch. All hit areas live in
## this one local coordinate space, independently of stretch or display cutouts.
const Journey := preload("res://modules/game/journey.gd")
const Surface := preload("res://modules/ui/work_surface.gd")
const Emblem := preload("res://modules/ui/emblem.gd")
const Tannery := preload("res://modules/ui/tannery.gd")
const Still := preload("res://modules/ui/still.gd")
const PAIRS := {
	"load":[91,262,230,252],"wash":[230,252,350,236],"batch":[350,236,130,116],
	"fuel":[74,304,136,181],"heat":[321,77,136,160],"pour":[130,116,480,214],
	"cool":[573,79,478,214],"mold":[487,208,366,286],
	"move":[130,116,410,180],"strike":[545,98,367,180],"flip":[375,178,528,205],
	"quench":[410,181,578,290],"grind":[375,178,550,73],
	"clamp":[106,254,320,173],"mark":[147,72,406,172],
	"saw":[545,81,426,167],"split":[308,66,313,180],"fit":[523,92,402,183],
	"staff":[145,65,408,183],"haft":[124,74,380,180],"carve":[509,90,414,177],
	"knap":[482,70,425,188],"bind":[323,284,410,180],"wind":[342,284,440,175],
	"seat":[202,278,388,180],"join":[343,299,397,179],
	"strip":[149,168,385,173],"twist":[398,174,244,268],
	"cut":[173,69,333,188],"stitch":[230,163,383,178],
	"slice":[99,79,226,221],"mix":[222,220,463,189],"pot":[222,223,461,122],
	"simmer":[466,126,462,228],"serve":[460,216,240,272],
	"claim":[304,171,525,260]
}
var plan: Journey.Production
var recipe := ""
var warm: Button
var correct: Button
var hint: Label
var metric: Label
var step: Label
var quality: Label
var advice: Label
var tip: Label
var fixes: Label
var stamp := ""
var beat := 0.0
var flash := 0.0
var current := ""
var origin: Vector2
var goal: Vector2
var finger := -9
var held := false
var from_tool := false
var cursor := Vector2.ZERO
var chosen := false
var ui: Control
var surface := Surface.new()
var textile:=preload("res://modules/ui/textile.gd").new()
var motion:=preload("res://modules/ui/work_motion.gd").new()
var detail := preload("res://modules/ui/handwork.gd").new()
var help := false
var jig := preload("res://modules/ui/jig.gd").new()
var assist: Button

func toggle_assist() -> void:
	plan.assisted = not plan.assisted
	ui.set_meta("jig_assist",plan.assisted)
	stamp=""
	refresh()
var success_at: Vector2

func open(menu: Control, game: Journey) -> void:
	ui = menu
	plan = game.workpiece
	recipe = game.order
	var r: Array = game.workshop.recipes[recipe]
	var card: Panel = ui.dialog("",574)
	card.position.x -= 284
	card.size.x = 1032
	ui.place(card,self,Vector2.ZERO,Rect2(20,87,660,348))
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	focus_mode = FOCUS_ALL
	plan.assisted=ui.get_meta("jig_assist",false)
	assist=ui.button(card,"","work/assist",Rect2(214,13,103,58))
	ui.text(card,plan.craft_type,Rect2(22,12,190,60),18,Color("d1b1ff")).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	step = ui.text(card,"",Rect2(311,10,366,60),20)
	ui.button(card,"?","work/help",Rect2(698,13,64,58))
	ui.button(card,"Отложить","back",Rect2(773,13,239,58))
	var sheet := Panel.new()
	sheet.add_theme_stylebox_override("panel",ui.style(Color("24212d")))
	ui.place(card,sheet,Vector2.ZERO,Rect2(696,87,316,348))
	ui.place(sheet,Emblem.new(r[2]),Vector2.ZERO,Rect2(17,13,61,61))
	var name_tag: Label = ui.text(sheet,game.workshop.label(recipe),Rect2(80,10,227,72),19)
	name_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var n := 0
	# Late armour patterns can require five distinct materials. Reserve
	# a separate area for the quality and repair controls below the list.
	var stride:=minf(39.,117./maxi(1,r[0].size()))
	var icon:=stride-3.
	for key: String in r[0]:
		var y:=82.+stride*n
		ui.place(sheet,Emblem.new(key),Vector2.ZERO,Rect2(38.-icon*.5,y,icon,icon))
		var row: Label = ui.text(sheet,"%s ×%d"%[Journey.ITEMS[key],r[0][key]],Rect2(64,y,242,stride-1.),17)
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		n += 1
	quality = ui.text(sheet,"",Rect2(10,197,296,43),19,Color("acf2d6"))
	fixes = ui.text(sheet,"",Rect2(10,232,296,36),16,Color("d9ccf4"))
	correct = ui.button(sheet,"Убрать дефект","work/correct",Rect2(14,272,288,58))
	metric = ui.text(sheet,"",Rect2(8,271,300,63),17)
	metric.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint = ui.text(card,"",Rect2(20,439,660,63),19)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip = ui.text(card,"",Rect2(20,505,660,53),17,Color("bcaadd"))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warm = ui.button(card,"","work/warm",Rect2(696,465,316,76),true)
	advice = ui.text(card,"",Rect2(696,445,316,110),17,Color("dbd2ea"))
	advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	surface.board = self
	refresh()

func explain() -> void:
	help = not help
	stamp = ""
	refresh()

func refresh() -> void:
	motion.observe(self)
	var id := plan.current() if plan.current() else "claim"
	if current!=id:
		current = id
		step.text = "%d / %d    ·    %s"%[mini(plan.index+1,plan.steps.size()),plan.steps.size(),plan.STEPS[id][0]]
		flash = 1
		stamp = ""
		held = false
		chosen = false
		finger = -9
		var pair: Array = PAIRS.get(id,[120,144,548,289])
		origin = Vector2(pair[0],pair[1])
		goal = Vector2(pair[2],pair[3])
		if id=="strike" and plan.steps.slice(0,plan.index).has("flip"):
			goal.x = 449
		if plan.station=="forge":
			if id in ["haft","staff","seat"]:
				origin = Vector2(258,278)
				goal = Vector2(373,182)
			if id=="join":
				origin = Vector2(318,275)
				goal = Vector2(388,181)
		if id=="load" and "ore" not in plan.paid and "copper_ore" not in plan.paid:
			goal = Vector2(130,116)
		if textile.supported(plan):textile.prepare(self)
		detail.setup(self)
		jig.finger=-9
	var state := str([id,plan.heating,plan.ready(),plan.corrected,plan.second_fix,help,chosen,plan.form.state.stress])
	if state!=stamp:
		stamp = state
		assist.text="Точно ✓" if plan.assisted else "Точно"
		# Never display a passing percentage before reaching its threshold.
		var result := floori(plan.finish()*100)
		quality.text = "Качество · %d%%"%result if plan.index else "Материалы в сумке"
		fixes.text=plan.reason()
		warm.visible = plan.hot_step()
		advice.visible = not warm.visible
		correct.visible = plan.can_correct()
		metric.visible = not correct.visible
		warm.text = "Убрать огонь" if plan.heating else "Подогреть"
		advice.text = "Материалы остаются у станка до завершения." if plan.station!="fire" else "Котелок готовит на углях. Подготовьте продукты перед нагревом."
		hint.text = plan.STEPS[id][1]
		tip.text = "Коснитесь мятной отметки" if chosen else "Перенесите предмет к мятной отметке или коснитесь обеих меток по очереди."
		if detail.active():
			hint.text = detail.HELP[id][0]
			tip.text = detail.HELP[id][1]
		if plan.carpentry():
			hint.text="Проведите рубанком по чистой полосе вдоль волокон. Или выберите её и нажмите «Снять стружку»."
			tip.text="Ясень строгайте рубанком влево, древесину — вправо. Скол экономит силы, но повреждает сучки."
			advice.text="Срез · %d%% до учёта волокон"%roundi(100*plan.cut_value())
			fixes.text="Сучок в разрезе" if plan.knot(plan.form.state.mode) else "Чистая полоса"
		elif plan.station=="lab":Still.instructions(self)
		elif plan.leather():Tannery.instructions(self)
		else:jig.instructions(self)
		if textile.supported(plan):textile.instructions(self)
		if not plan.ready():
			hint.text = "Дождитесь нагрева и действуйте в светлой зоне." if plan.heating else "Слишком холодно. Подогрейте заготовку."
		if help and plan.station=="lab":
			hint.text="Попадите в цель каждой пробы. Ошибки оставляют осадок. Перед разливом уберите одну примесь за 2 силы."
			tip.text="Густая доза сильнее. Первое смешивание закрепляет сырьё. Можно прерваться и продолжить на другой своей станции."
		elif help and plan.leather():
			hint.text="Уплотните жёсткую деталь или разомните мягкую. Раскрой спишет шкуру."
			tip.text="Золотые кольца задают места трёх креплений. Коснитесь отверстий под ними и выберите крест."
		elif help and plan.station in ["forge","furnace"]:
			hint.text="Мехи сжимают воздух и раздувают угли. Тигель держит расплав перед разливом в форму."
			tip.text="Закалка в воде держит остроту, мягкий отпуск снимает часть заломов. «Точно» удерживает жар у цели."
		elif help:
			hint.text = "«Точно» удерживает жар и даёт замену сложному жесту. Сырьё списывается один раз. Выберите тот же рецепт для продолжения."
			tip.text = "При угрозе работа прервётся. Время мира идёт. Четыре места в мастерских. «?» вернёт подсказку."
	metric.text = "%d °C    /    цель %d °C"%[int(plan.heat),int(plan.ideal)] if plan.hot_step() else ("Практика и талант  +%d%%"%roundi(plan.skill*100) if plan.station=="forge" else "Прогресс сохранится при выходе")
	if not plan.hot_step():metric.text = "%.1f c · %.1f сил"%[plan.form.state.elapsed,plan.form.state.effort]
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var idx := -2
	var at := Vector2.ZERO
	var down := false
	var move := false
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		idx = event.index
		at = event.position
		move = event is InputEventScreenDrag
		down = not move and event.pressed
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:
			return
		at = event.position
		move = event is InputEventMouseMotion
		down = not move and event.pressed
	else:
		return
	accept_event()
	if plan.hot_step() and not detail.active() and at.distance_to(Vector2(93,273))<=44 and not move:
		if down and finger==-9:
			finger=idx
			from_tool=false
		elif not down and finger==idx:
			finger=-9
			held=false
			if motion.pump>.5:
				motion.pump=0.
				plan.pump()
		return
	if jig.consume(self,at,idx,down,move) or plan.station=="lab" or plan.carpentry() or plan.leather():return
	if textile.supported(plan):
		textile.input(self,at,idx,down,move)
		return
	if detail.active():
		detail.input(self,at,idx,down,move)
		return
	if move:
		if finger==idx:
			cursor = at
			held = true
			queue_redraw()
		return
	if down:
		if finger!=-9:
			return
		from_tool = at.distance_to(origin)<=56
		if from_tool or (chosen and at.distance_to(goal)<=56):
			finger = idx
			cursor = at
		return
	if finger!=idx:
		return
	finger = -9
	held = false
	if at.distance_to(goal)<=54 and plan.ready():
		plan.cut_score = clampf(1-maxf(0,at.distance_to(goal)-plan.precision)/48.0,0.25,1.0)
		success_at = goal
		chosen = false
		ui.command.emit("work/act")
		return
	chosen = from_tool and at.distance_to(origin)<=56
	refresh()

func _process(dt: float) -> void:
	beat += dt
	detail.tick(self,dt)
	if motion.tick(dt):queue_redraw()
	flash = maxf(0,flash-dt*3.6)
	if plan.station=="lab" or flash>0 or plan.hot_step() or held or plan.station in ["fire","forge","furnace"]:
		queue_redraw()

func _draw() -> void:
	if textile.supported(plan):
		textile.draw(self)
		return
	if plan.leather():
		Tannery.paint(self)
		motion.lace_pin(self)
		return
	if plan.carpentry():
		jig.lanes(self)
		return
	if plan.station=="lab":
		Still.paint(self)
		return
	surface.paint()
	motion.cut_end(self)
	jig.paint(self)
