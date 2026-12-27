extends SceneTree
const Notices = preload("res://modules/ui/notice_queue.gd")
const Vitals = preload("res://modules/game/vitals.gd")
const Powers = preload("res://modules/game/progression.gd")
const Elixirs = preload("res://modules/game/alembic.gd")
const Skills = preload("res://modules/game/techniques.gd")
class Animal:
	extends RefCounted
	var kind := "deer"
	var fish := false
	var bird := false
	var variant := "common"
	var elite := false
	var instance := false
class Pack:
	extends RefCounted
	var writes := 0
	func sync(_stock: Dictionary, _tools: Dictionary) -> void:
		writes += 1
class Player:
	extends RefCounted
	var inventory := {"elixir.tide":1,"elixir.tide.prime":1}
	var vitals := Vitals.new()
	var elixirs := Elixirs.new()
	var skills := {"rpg":Powers.new()}
	var workshop := {"tools":{}}
	var cargo := Pack.new()
	var encounter := {"grace":0}
	var artisans := {"fed":0}
	var meals := 0
const Floaters=preload("res://modules/ui/field_numbers.gd")
var failures := 0
var total := 0
func check(ok: bool, test: String) -> void:
	total+=1
	if not ok:
		failures+=1
		printerr("FAIL "+test)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var pet := Animal.new()
	var r:=Powers.new()
	check(r.observation_radius(pet,.5,0)==4,"4 m")
	for level in [0,1]:
		r.ranks.watch=level
		for d: float in [3.9,4.0,4.1,6.0,6.9,7.0,7.1]:
			check((d<=r.observation_radius(pet,.5,0))==(d<=(7 if level else 4)), "watch "+str(d))
	r.ranks.night_eye=1
	check(r.observation_radius(pet,.01,0)==9,"night")
	r.spent.sense=1
	check(is_equal_approx(r.observation_radius(pet,.5,2),9.0+1.0/7.0),"stacked perception")
	var hero:=Player.new()
	var v:=hero.vitals
	var tech:=Skills.new()
	v.mode=1
	v.water=30.4
	var rows:=tech.effects(hero)
	print("Thirst ",rows)
	check(rows.size()==1 and rows[0][2].contains("100 %") and rows[0][2].contains("99,3 %"), "thirst")
	v.food=0
	check(is_equal_approx(v.efficiency_excluding(&"need_water"),.81),"multiple")
	v.water=0
	v.fatigue=100
	v.chill=1
	check(v.efficiency()==.5 and v.work_comparison(&"need_water").contains("предел"),"clamp")
	v.mode=0
	check(tech.effects(hero).is_empty() and v.efficiency()==1,"needs off")
	var rng:=RandomNumberGenerator.new()
	rng.seed=25004
	for i in 4096:
		v.mode=i%3
		v.water=rng.randf()*100.0
		v.food=rng.randf()*100.0
		v.fatigue=rng.randf()*100.0
		v.chill=rng.randf()
		v.heat=rng.randf()
		var base:=maxf(.50,1-.19*clampf((38-v.food)/38,0,1)-.14*clampf((32-v.water)/32,0,1)-.22*clampf((v.fatigue-60)/40,0,1)-.20*maxf(v.chill,v.heat)) if v.mode else 1.0
		check(v.efficiency()==base,"dev.3 formula")
	for i in 3:
		var subject:=Player.new()
		subject.vitals.max_stamina=106
		subject.vitals.stamina=94.0 if i==2 else 0.0
		var id: String="elixir.tide.prime" if i==1 else "elixir.tide"
		check(subject.elixirs.apply(subject,id).is_empty(),"drink")
		check(subject.vitals.stamina==[26.0,40.0,106.0][i],"recover actual")
		check(subject.cargo.writes==1 and subject.inventory[id]==0,"one charge")
	var q:=Notices.new()
	q.post("Первая")
	q.tick(0)
	q.post("Вторая")
	q.post("Вторая")
	q.post("Ошибка сохранения",true)
	q.tick(1.0)
	check(q.current()=="Первая","no interruption")
	q.tick(1.5)
	check(q.current()=="Ошибка сохранения","priority")
	q.tick(3)
	check(q.current()=="Вторая ×2","coalesce")
	q.reset()
	for i in 200:q.post(str(i))
	check(q._waiting.size()==24,"bounded")
	q.reset()
	q.post("Вей · За фонтаном к северу гильдия. Доска слева, выплаты у Сай.")
	q.tick(0.0)
	var label:=Label.new()
	var panel:=Control.new()
	var hint:=Control.new()
	var seed_button:=Button.new()
	for c:Control in [label,panel,hint,seed_button]:root.add_child(c)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",18)
	label.clip_text=true
	hint.hide()
	seed_button.hide()
	panel.size=Vector2(372,68)
	for size:Vector2 in [Vector2(1536,690),Vector2(1280,720),Vector2(1024,768)]:
		for scale_factor:float in [.9,1.,1.12]:
			panel.scale=Vector2.ONE*scale_factor
			panel.position=Vector2((size.x-panel.size.x*scale_factor)/2,size.y-panel.size.y*scale_factor-22)
			q.render(label,panel,size,hint,seed_button)
			await process_frame
			q.render(label,panel,size,hint,seed_button)
			check(label.visible and label.get_rect().end.y<panel.position.y and Rect2(Vector2.ZERO,size).encloses(label.get_rect()),"above bar")
			check(label.get_line_count()<=label.get_visible_line_count(),"fits")
	q.reset()
	q.tick(0.0)
	q.render(label,panel,Vector2(1280,720),hint,seed_button)
	check(not label.visible,"cleared")
	for c:Control in [label,panel,hint,seed_button]:c.free()
	var panes:=Control.new()
	root.add_child(panes)
	panes.size=Vector2(1536,690)
	var numbers:=Floaters.new()
	panes.add_child(numbers)
	numbers.push("attack","Удар · 17")
	numbers.push("damage","−9 ОЗ")
	numbers.push("energy","+12 энергии")
	check(numbers._labels[1].text=="−9 ОЗ","stored incoming")
	check(numbers._labels[0].text=="+12 энергии","actual recovery")
	check(numbers._labels[4].text=="Удар · 17","outgoing only")
	check(numbers._labels[0].get_rect().end.x<panes.size.x/2,"left")
	check(numbers._labels[4].position.x>panes.size.x/2,"right")
	check(Floaters.amount(0.01)=="<0,1" and Floaters.amount(12)=="12","numbers")
	for i in 200:numbers.push("attack",str(i))
	check(numbers.get_child_count()==8 and numbers._labels[4].text=="199","pool")
	numbers._paint(3)
	check(numbers._labels.all(func(l:Label)->bool:return not l.visible),"expire")
	panes.free()
	print("RESULT checked=",total," failures=",failures)
	quit(1 if failures else 0)
