extends SceneTree

const Save := preload("res://modules/core/save_slot.gd")
const Journey := Save.Journey
var failures := 0
var checks := 0

func check(ok: bool, info: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(info)

func run_grade(grade: int, size_id: int, tree: bool) -> void:
	var g := Journey.new("Побережье",2)
	g.gather()
	g.gather()
	var tool := "axe" if tree else "pick"
	var cost := "wood" if tree else "stone"
	var expected: int = g.Balance.WORK[size_id]
	if grade>=0:
		g.workshop.tools[tool] = {"grade":grade,"left":g.Data.GRADES[grade].uses}
		g.equip(tool)
	g.island.insert("sample","tree" if tree else "stone",Vector2.RIGHT,0.5 if size_id==1 else 0.84)
	var before: int = g.inventory[cost]
	if grade<0:
		check(g.gather()=="" and not g.hit and not g.work and g.inventory[cost]==before,"hands cannot mine or chop")
		return
	var clicks := 0
	var elapsed := 0.0
	while clicks<100 and g.nearest()=="sample":
		g.gather()
		if g.hit:
			clicks += 1
		elapsed += 0.05
		g.advance_time(0.05,false)
		if elapsed>30:
			break
	check(g.inventory[cost]==before and g.pickup(g.drop_near())=="","manual loot")
	var amount: int = g.inventory[cost]-before
	check(clicks==ceili(float(expected)/g.Balance.POWER[grade+1]),"hits %d"%grade)
	check(amount==(1 if grade<0 else g.Balance.YIELD[size_id]),"amount")
	check(g.skills.xp["logging" if tree else "mining"]==g.Balance.XP[size_id],"XP once")
	if grade>=0:
		check(g.workshop.tools[tool].left==g.Data.GRADES[grade].uses-clicks,"wear per strike")
	if tree:
		print("size=",size_id," grade=",grade," hits=",clicks," count=",amount," seconds to last hit=",snappedf(elapsed-0.05,0.01))

func _initialize() -> void:
	for grade in range(-1,3):
		for size_id in [1,2]:
			run_grade(grade,size_id,true)
			run_grade(grade,size_id,false)
	var g := Journey.new("Побережье",2)
	g.guide.configure(true)
	g.gather()
	g.gather()
	g.work = {"absent":3}
	check(Save.new().decode_text(Save.serialize(g))==null,"reject nonexistent work")
	g.work.clear()
	var steps: Array = []
	for key: String in g.guide.MODULES:
		if key!="intro":
			check(g.guide.offer(key,1,2),"offer "+key)
		while g.guide.active and steps.size()<=g.guide.STEPS.size():
			steps.append(g.guide.step)
			g.guide.explaining = false
			g.guide.event(g.guide.step,1,2)
	check(steps==g.guide.STEPS.keys() and not g.guide.active,"full guide order")
	g.guide.seen.assign(["intro"])
	check(not g.guide.offer("survival",0,1) and not g.guide.offer("combat",1,0),"skip inactive rules")
	print("%d balance checks, %d failures"%[checks,failures])
	quit(int(failures>0))
