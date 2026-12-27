extends SceneTree
# One fresh game for each arm. These controls are NOT progression evidence.
const J:=preload("res://modules/game/journey.gd")
const R:=preload("res://modules/game/progression.gd")
const Log25:=preload("res://tests/trace25.gd")
var g:J
var key:String
var rank_id:int
var item:=""
var label:=""
func v(value:Variant,metric:String,subject:String="")->Variant:
	label=metric
	if subject:item=subject
	return value

func measure(n:int)->Variant:
	g=J.new("Парус",7,true)
	var r:=g.skills.rpg
	if n:r.ranks[key]=n
	g.guide.configure(false)
	g.position=Vector2.ZERO
	g.encounter.mode=2
	g.vitals.mode=1
	g.apply_stats()
	g.encounter.perks=r.ranks
	g.ecology.perks=r.ranks
	g.garden.perks=r.ranks
	g.line.perks=r.ranks
	var h:=g.vitals
	item=""
	var t:String=r.CORE[key].track
	if t in ["cook","engineer","smith","alchemist"]:return work(n)
	if t=="hunt":return battle()
	if t=="angler":return fish()
	if t=="nature":
		var a:=J.Ecology.Creature.new()
		a.kind={"steps":"rabbit","burrows":"rabbit","plume":"gull","birdsong":"gull","banks":"perch","den":"wolf","caution":"boar","oldstone":"sentinel"}.get(key,"deer")
		item=a.kind
		a.variant="regional" if key=="recognise" else "common"
		a.elite=key=="scars"
		a.instance=key=="oldstone"
		a.bird=a.kind=="gull"
		a.fish=a.kind=="perch"
		a.pos=Vector2.RIGHT*4.5
		g.clock={"dawn":.27,"dusk":.77,"night_eye":.1}.get(key,.5)
		if key in ["steps","burrows","bough","birdsong"]:return v(g.ecology.flight_limit(a),"Бегство, м")
		if key=="caution":return v(g.ecology.hostile(a,g.position,2),"Атака с 4,5 м")
		if key=="study":
			g.discover(a.kind,"seen",a.pos)
			return v(r.tracks.get("nature",0),"Опыт")
		return v(g.study_reach(a),"Дальность, м")
	if t=="merchant":
		if key in ["ironprice","relics"]:
			var ware:="steel_sword" if key=="ironprice" else "amber_maul"
			g.inventory[ware]=1
			g.cargo.sync(g.inventory,g.workshop.tools)
			return v(g.market.price(g,ware,false),"Продажа",ware)
		if key=="account":return v(g.market.experience(g,1,6),"Опыт")
		for buy in [true,false]:
			for goods:String in g.market.goods:
				var p:=g.market.price(g,goods,buy)
				# Choose the first unlocked basket with an actual whole-coin change.
				r.ranks[key]=1 if not n else 0
				if n:r.ranks.erase(key)
				var q:=g.market.price(g,goods,buy)
				if n:r.ranks[key]=n
				else:r.ranks.erase(key)
				if p!=q:return v(p,"Покупка" if buy else "Продажа",goods)
	if t=="builder":
		if key=="survey":return v(g.build_range(),"Дальность, м")
		if key=="hearth":
			g.site.add("fire",Vector2.ZERO,0)
			g.site.parts[0].fuel=0
			g.inventory.wood=1
			g.tend("fuel")
			return v(g.site.parts[0].fuel,"Топливо, с","fire")
		if key in ["crane","scaffold"]:
			item="roof" if key=="crane" else "base"
			return v(g.effort_at(item,g.position),"Цена энергии")
		item={"mason":"base","yard":"forge","beam":"post","stud":"wall","lath":"roof","lintel":"door","walling":"fence","rack":"chest","glass":"lab","screw":"press","stove":"furnace","joints":"bench"}[key]
		return v(g.build_cost(item),"Расход")
	if t=="gather":
		if key=="pack":return v(r.capacity(35000)*.001,"Предел, кг")
		if key=="wedge":return v(g.wear_saving("pick")*100,"Без износа, %","pick")
		item={"seam":"copper_ore","shale":"stone","geode":"stone","vein":"ore","bark":"ash","sapwood":"ash","streak":"ore","coldrock":"stone"}.get(key,"wood")
		var tree:=item in ["wood","ash"]
		if key in ["logger","stroke","coldrock"]:
			g.clock=.04
			g.meals=1
			return v(g.labor("logging" if tree else "mining","axe" if tree else "pick",6),"Цена энергии")
		if key in ["streak","splitter"]:
			g.island.objects.test={"kind":"tree" if tree else "stone","at":Vector2.ZERO,"style":.9,"resource":item}
			return v(g.power("test"),"Удар")
		var drops:={item:4}
		g.resource_bonus(drops,item,tree,1 if key in ["kindling","shale"] else 2)
		return v(drops,"Добыча")
	if t=="farmer":
		if key=="furrow":return v(g.labor("farm","hoe",4),"Цена энергии")
		var bed:=g.garden
		bed.forecast_mode=1
		var point:=Vector2(45,28) if key=="coast" else Vector2.ZERO
		bed.till(point,3 if key=="grain" else 1)
		bed.till(point+Vector2.RIGHT,1)
		item="wheat" if key in ["sickle","grain"] else ("berry" if key in ["berries","perennial","canopy"] else "radish")
		var plot:=bed.plots[0]
		if key in ["mulch","winter"]:return v(plot.water*100,"Влага, %")
		if key=="irrigate":
			g.farm("water","")
			return v(bed.plots[1].water*100,"Влага рядом, %")
		if key=="soilbed":return v(plot.traits.vigor,"Плодородие")
		bed.plant(0,item)
		plot.water=.72
		if key=="sprout":return v(plot.growth*100,"Рост, %")
		if key in ["soil","canopy","coast","dew"]:
			g.clock=.08
			g.advance_time(3.,false)
			if key in ["coast","dew"]:return v(plot.water*100,"Влага, %")
			return v(plot.growth*100,"Рост, %")
		plot.growth=1
		if key=="perennial":plot.water=.1
		var bag:={}
		bed.harvest(0,bag)
		if key in ["grain","seeds"]:return v(bed.seeds[item],"Семена")
		if key=="perennial":return v(plot.water*100,"Влага, %")
		return v(bag[item],"Урожай")
	if t=="process":
		if key in ["quickcut","paring"]:return v(g.cut_duration(),"Время, с")
		item={"marrow":"wolf","hound":"wolf","hare":"rabbit","brush":"fox","antler":"deer","fillet":"rabbit","sinew":"deer"}.get(key,"boar")
		var c:=g.encounter
		g.inventory={"dagger":2}
		g.hand="dagger"
		c.loot.carcass(g.position,item,"albino" if key=="pelt" else "common",false)
		var stage:="skin" if key in ["carve","pelt","brush","hare","awl","sole"] else "meat"
		assert(not g.cut("1",stage,true))
		return v(c.loot.sources["1"].items,"Добыча")
	h.stamina=10
	h.health=16
	h.fatigue=75
	match key:
		"wind","spring","brink","ascent","olympus":
			if key!="wind":r.ranks.wind=1
			g.second_wind()
			if key=="olympus":return v(r.cooldown,"Ожидание, с")
			if key=="ascent":return v(h.fatigue,"Усталость")
			return v(h.stamina,"Энергия")
		"camping","forage":
			g.finish_rest(false)
			return v(h.health,"ОЗ") if key=="forage" else v(h.fatigue,"Усталость")
		"cork":
			g.inventory.spring=1
			h.water=2
			g.drink()
			return v(h.water,"Вода","spring")
		"knots","linen","restitch":
			g.inventory.wrap=1
			g.bandage()
			return v([h.health,h.treatment,h.stamina],"ОЗ|Ожидание, с|Энергия","wrap")
		"scout":
			g.skills.visited.clear()
			g.skills.explore(Vector2.ZERO)
			g.skills.explore(Vector2.RIGHT*12.)
			return v(g.skills.xp.explore,"Опыт")
		"breathe":
			h.stamina=70
			g.encounter.dodge(Vector2.LEFT,Vector2.RIGHT,h)
			return v(h.stamina,"Энергия")
		"stride","tread","bivouac":
			if key=="bivouac":g.depths.active="mine"
			g.advance_time(.8,false)
			return v(h.stamina,"Энергия")
	return 0

func work(_n:int)->Variant:
	var r:=g.skills.rpg
	var h:=g.vitals
	h.health=2
	h.stamina=2
	h.food=3
	h.water=3
	h.chill=.7
	h.heat=.7
	h.fatigue=67
	if key in ["oiling","quicksilver","sparks","herb","reserve","moonrise","catalyst","distill"]:
		var brew:String={"quicksilver":"tide","moonrise":"tide","sparks":"hearth","reserve":"hearth","herb":"moon"}.get(key,"edge")
		item="elixir."+brew
		g.inventory[item]=1
		assert(not g.drink_elixir(item))
		return v([h.health,h.stamina,h.fatigue,h.chill*100,g.elixirs.cooldown,g.elixirs.power(brew),g.elixirs.active.get(brew,[0])[0]],"ОЗ|Энергия|Усталость|Холод, %|Пауза, с|Сила зелья|Действие, с")
	if r.TREE[key].track=="cook" and not key in ["simmer","ember","potluck"]:
		item={"tea":"berry","sorbet":"berry","smoke":"supper","fish_broth":"supper","salt":"supper","snack":"radish","pickle":"radish","porridge":"stew"}.get(key,"broth")
		g.inventory[item]=1
		assert(g.eat(item))
		return v([h.health,h.food,h.water,h.stamina,h.fatigue,h.chill*100,h.heat*100,g.meals],"ОЗ|Еда|Вода|Энергия|Усталость|Холод, %|Жара, %|Сытость")
	match key:
		"brace":return v(g.wear_saving("axe")*100,"Без износа, %","axe")
		"axle":return v(g.durability_allowance("hand",true),"Запас ресурса","axe")
		"harden":return v(g.durability_allowance("forge",false),"Запас ресурса","sword")
		"fiberwork":return v(g.extra_product("fiber"),"Добавка","fiber")
	var bench:="board"
	var recipe:String={"apron":"armor.mail","ladle":"steel","crucible":"ingot","flux":"ingot","bending":"bow","lathe":"ash_haft","glueline":"glue","warp":"armor.cloak","truing":"tower","mortise":"tower","stitcher":"armor.cuirass_leather","cask":"armor.cuirass_leather","water":"brew_river","bloom":"brew_tide"}.get(key,{"cook":"stew","smith":"sword","engineer":bench,"alchemist":"brew_edge"}[r.TREE[key].track])
	item=recipe
	var w:=g.make_order(recipe,r.rank("joinery")>0,r.rank("simmer")>0)
	var d:=w.form.state
	match key:
		"joinery":return v(w.steps.size(),"Операции")
		"simmer":return v(w.amount,"Порции")
		"jig","fixture":return v([w.precision,w.simmer_tolerance(),w.steps.size()],"Допуск, пикс.|Зона жара|Этапы")
		"dowel":return v(w.fitting_tolerance(w.precision),"Допуск")
		"sawyer":
			w.index=w.steps.size()
			w.sealed_quality=.96
			g.jobs[recipe]=w
			return v(g.extra_product(recipe),"Добавка")
		"warp":
			w.index=w.steps.size()
			d.prep=1
			w.sealed_quality=.85
			return v(w.salvage_fiber(),"Возврат шнура")
		"glueline","potluck","ladle","lathe":return v(w.yield_floor()*100,"Порог, %")
		"truing","salvage":
			w.corrected=true
			w.marks.assign([.51])
			for i in w.steps.size():
				w.index=i
				if w.can_correct():return v(true,"Правка")
			return v(false,"Правка")
		"cask","stitcher","ember","mortise":
			var act:="simmer" if key=="ember" else ("join" if key=="mortise" else "stitch")
			w.index=w.steps.find(act)
			d.joint=int(not "hide" in w.paid)
			d.prep=int(not ("meat" in w.paid or "berry" in w.paid))
			w.cut_score=.25
			if w.index>=0 and w.act(act):return v(w.marks.back()*100.,"Точность, %")
			return 0
		"evenheat","anvil","vise","bladeguide","bending","mandrel","conserve":
			d.force=2
			return v(w.effort({"evenheat":"reheat","vise":"fixture","anvil":"shape/0","bladeguide":"saw","bending":"haft","mandrel":"correct","conserve":"assay"}[key]),"Цена энергии")
		"draft","temper","banked","crucible","tongs","hammer":
			w.index=w.steps.find("strike" if w.station=="forge" else "pour")
			w.heat=w.ideal*.74
			w.heating=key!="banked"
			if key=="draft":w.pump()
			elif key=="tongs":return v(w.ready(),"Удар при 74 %")
			elif key=="hammer":
				w.heat=w.ideal
				w.act("shape/0")
			else:w.tick(3 if key=="crucible" else .25)
			return v(w.heat,"Жар, °")
		"flux":
			d.slag=1
			return v(w.wash_grade()*100,"Чистота, %")
		"pattern","apron":
			d.zones.assign([5,2,1,1,1])
			return v(w.profile_penalty()*100,"Потеря, %")
		"macerate":
			var free:=0
			for i in 3:
				d.stress=i
				free+=int(w.effort("correct")==0)
			return v(free,"Бесплатно")
		"clarify","bloom","water":return v(w.purity(),"Чистота")
		"essence":return v(w.threshold()*100,"Порог, %")
		"decant":
			w.sealed_quality=.99
			w.seal()
			return v(w.extra_vial,"Добавка")
	return 0

func battle()->Variant:
	var e:=g.ecology
	var c:=g.encounter
	var h:=g.vitals
	var a:=J.Ecology.Creature.new()
	a.pos=Vector2.RIGHT
	a.kind="boar"
	a.health=a.max_health()
	e.animals.clear()
	e.animals.append(a)
	item={"opening":"maul","sidestep":"dagger","shield":"shield","buckler":"shield","skewer":"spear","haft":"spear","spearwork":"spear","tracking":"bow","archery":"bow","quiver":"bow","heavy":"maul","cleave":"maul"}.get(key,"sword")
	c.weapon=item
	g.inventory[item]=1
	if key=="sidestep":
		c.dodge(Vector2.LEFT,Vector2.RIGHT,h)
		return v(h.stamina,"Энергия")
	if key in ["parry","shield","riposte","buckler","pivot"]:
		c.block(h,false,Vector2.RIGHT)
		if key=="pivot":
			c.cooldown=.7
			c.announce(a,g.position)
			c.impact(c.pending[0],e,g.site,g.position,h,g.inventory)
			return v(c.cooldown,"Ожидание, с")
		return v([c.guard,c.parry_time,c.guard_wait],"Блок, с|Парирование, с|Ожидание, с")
	if key=="skewer":a.pos=Vector2(2.56,0)
	if key=="blade":a.health=2
	if item=="bow":a.pos=Vector2(5.2,0)
	if key=="opening":
		c.opening=.5
		c.counter_target=a.id
	var why:=c.strike(e,g.site,g.position,h,Vector2.RIGHT)
	if why:return why
	c.resolve(e,g.site,g.position,g.inventory,h)
	return v([c.reach,h.stamina,c.damage,c.recovery],"Дальность, м|Энергия|Урон|Возврат, с")

func fish()->Variant:
	var f:=g.line
	f.rig="spinner"
	item={"current":"mullet","gill":"mullet","longfight":"moonfish"}.get(key,"trout")
	f.fish=item
	f.elapsed=1
	f.delay=2
	match key:
		"line","baitsave":
			f.casts=3
			g.inventory.bait=3
			g.cast_bonus("bait")
			return v([f.margin*100,g.inventory.bait],"Допуск, %|Наживка")
		"night_line":return v(f.night_chance(1,true)*100,"Лунник, %","moonfish")
		"castline":return v(f.reach(1),"Заброс, м")
		"release":
			f.phase="landed"
			f.length_cm=24
			g.hand="rod"
			g.workshop.tools.rod={"grade":1,"left":35}
			g.decide_catch(false)
			return v(g.workshop.tools.rod.left,"Прочность")
		"twitch":
			f.pulses=1
			f.travel=.5
			return v(f.interest()*100,"Интерес, %")
		"strike_time":
			f.phase="bite"
			f.elapsed=f.delay+2.6
			return v(not f.step(.01,false),"Подсечка")
		"spoon","floorline","beacon":
			f.streak=.25 if key=="spoon" else .62
			f.deep=key=="floorline"
			f.layer=3 if f.deep else 1
			f.threshold=0
			f.approach(.48,false)
			return v([f.pulses,f.trailing],"Импульсы|Погоня")
	f.phase="fight"
	f.escape=.42
	f.progress=.5
	f.surge_phase=PI/2-.3
	f.fight=18.2 if key=="longfight" else 0
	f.slack=1.7 if key=="slack" else 0
	f.tension=0 if key=="slack" else .24
	var result:=f.step(.1,false,-1 if key=="gill" else 0)
	return v([result!=-1,f.tension*100,f.escape*100,f.progress*100],"Улов на леске|Натяжение, %|Уход, %|Путь, %")

func _initialize()->void:
	var failed:=[]
	var start:=Time.get_ticks_msec()
	for k:String in R.CORE:
		if OS.get_cmdline_user_args() and not k in OS.get_cmdline_user_args() and not R.CORE[k].track in OS.get_cmdline_user_args():continue
		key=k
		label=""
		var base:Variant=measure(0)
		var prev:Variant=base
		for n in range(1,R.CORE[k].cap+1):
			var result:Variant=measure(n)
			if result==prev or result==base:
				print("UNRESOLVED ",k," ",n," ",item," ",result)
				failed.append(k)
			else:Log25.delta(k,base,result,label,item,n)
			prev=result
	print("Core25 ",Time.get_ticks_msec()-start," ms · ",failed)
	quit(int(not failed.is_empty()))
