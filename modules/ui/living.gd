extends "res://modules/ui/compendium.gd"

const LOOK_NAMES := [
	["Путник","Фермер","Шахтёр","Рыболов","Бездна"],
	["Снежный","Кремовый","Пепельный","Ореховый","Какао","Чернильный","Сумерки"],
	["Прямые","Висячие","Раздвоенные"]
]

func profile(look: Array) -> void:
	clear()
	var card := Panel.new()
	card.add_theme_stylebox_override("panel",style(GLASS,24))
	place(frame,card,Vector2(1,0.5),Rect2(-474,-240,448,480))
	button(frame,"?","help",Rect2(28,28,64,64))
	text(card,"Путник",Rect2(16,18,416,52),30,GOLD)
	for i in 3:
		var prefix: String = ["Наряд","Мех","Уши"][i]
		button(card,prefix+"    ‹   "+LOOK_NAMES[i][look[i]]+"   ›","look/"+str(i),Rect2(24,88+78*i,400,64))
	button(card,"Сохранить","look/apply",Rect2(24,372,204,68),true)
	button(card,"Отмена","back",Rect2(240,372,184,68))

func break_menu(game: Journey, note: String, section: String="stats") -> void:
	page = section
	selected = ""
	book_shell()
	var v := game.vitals
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(panel,card,Vector2.ZERO,Rect2(90,12,856,550))
	match page:
		"talents":
			progression(game,"tree",note)
			return
		"statistics":
			var counts := {"Работа инструментом":game.uses,"Забросы":game.line.casts,"Посещённые участки":game.skills.visited.size(),"Изученные виды":game.observed.size(),"Рекорд числа построек":game.skills.record}
			var y := 120
			for name_id: String in counts:
				text(card,name_id,Rect2(70,y,490,60),22)
				text(card,str(counts[name_id]),Rect2(590,y,174,60),24,GOLD)
				y += 72
			return
		"effects":
			effect_cards(card,game)
			return
	overview(game,note)

const HeroModel := preload("res://modules/ui/hero_model.gd")
const JADE := Color("a2e8d2")
var proposed := {}
var focused_stat := "strength"
var stat_rows := {}
var stat_note: Label
var stat_help: Panel
const ABILITY := {
	"strength":"Поднимайте больше груза. Тяжёлая работа, в том числе рубка, стройка и добыча, расходует меньше энергии.",
	"agility":"Разделка занимает меньше времени. После уклона можно быстрее уйти от следующего удара.",
	"endurance":"Повышает запас энергии и ускоряет её восстановление, когда стоите на месте после работы.",
	"vitality":"Повышает запас здоровья. Еда и завершённый отдых восстанавливают больше здоровья.",
	"mind":"Ускоряет нагрев в горне и печи. Допускает большее отклонение от рабочей метки в мастерской.",
	"sense":"Замечайте зверей и доставайте природные ресурсы чуть дальше. Для сбора нужен свободный подход.",
	"aim":"Снижает риск обрыва лески. Повышает допуск при точной работе, в том числе ударе и резе."
}
var stat_points: Label
var commit_stats: Button
var reset_stats: Button
var path_id := "gather"

func small_button(host: Control, caption: String, action: String, box: Rect2, strong: bool=false) -> Button:
	var b := button(host,caption,action,box,strong)
	b.add_theme_font_size_override("font_size",17)
	return b

func tile(parent: Control, bounds: Rect2) -> Panel:
	var sheet := Panel.new()
	sheet.add_theme_stylebox_override("panel",style(Color("252230"),15))
	place(parent,sheet,Vector2.ZERO,bounds)
	return sheet

func loadout(sheet: Panel, game: Journey) -> void:
	var outfit:=small_button(sheet,"","loadout/shirt",Rect2(317,9,45,46))
	var cloth:=Emblem.new("shirt")
	place(outfit,cloth,Vector2.ZERO,Rect2(4,4,36,36))
	if not game.cargo.worn.has("outfit"):cloth.modulate.a=.33
	var slots := ["head","chest","shoulders","arms","legs","feet","cloak","hand","back","belt_l","extra","profession"]
	var hints := ["armor.hood","armor.cuirass_leather","armor.pauldrons_leather","armor.bracers","armor.greaves_iron","boots","armor.cloak","axe","bag.field","bag.pouch","bag.satchel","bag.creel"]
	for i in slots.size():
		var piece: String = game.hand if slots[i]=="hand" and game.hand!="fists" else game.cargo.worn.get(slots[i],"")
		var id: String = piece if piece else hints[i]
		var x := 8+(i%2)*54+(304 if i>=6 else 0)
		var slot := small_button(sheet,"","loadout/"+id,Rect2(x,62+(i%6)/2*49,49,46))
		slot.tooltip_text = Journey.Cargo.label(id)
		var emblem := Emblem.new(id)
		if id in game.workshop.tools:
			emblem.grade = game.workshop.tools[id].grade
		if not piece:
			emblem.modulate.a = .25
		place(slot,emblem,Vector2.ZERO,Rect2(6,4,37,37))

func overview(game: Journey, note: String) -> void:
	var r := game.skills.rpg
	var v := game.vitals
	proposed.clear()
	stat_rows.clear()
	stat_help = null
	var who := "%s   ·   %s"%[game.identity.hero_name,VDRaces.get_def(StringName(game.identity.race)).name]
	text(panel,who,Rect2(22,82,427,42),20,GOLD)
	text(panel,"Ур. %d   ·   %d / %d опыта"%[r.level(),r.experience,r.threshold(r.level())],Rect2(453,82,277,42),17)
	stat_points = text(panel,"",Rect2(729,82,284,42),17,JADE)
	var sheet := tile(panel,Rect2(22,128,428,254))
	var actor := HeroModel.new()
	place(sheet,actor,Vector2.ZERO,Rect2(0,0,428,254))
	actor.dress(game)
	loadout(sheet,game)
	var equip := small_button(sheet,"Надето","hero/gear",Rect2(10,9,103,50))
	equip.tooltip_text = "Снаряжение и сумки"
	text(sheet,"%d °C"%roundi(v.temperature),Rect2(363,9,64,45),15,JADE)
	var mode: String = "Укрытие" if game.sheltered() else v.MODES[v.mode]
	text(sheet,mode,Rect2(282,209,142,37),15,Color("c7bccf"))
	text(sheet,"↔ Поворот",Rect2(7,209,112,37),15,Color("c7bccf"))
	var labels := ["Здоровье","Энергия","Сытость","Вода","Бодрость"]
	var values := [v.health,v.stamina,v.food,v.water,100-v.fatigue]
	for i in 5:
		var x := 22+86*i
		var value: float = values[i]
		text(panel,labels[i],Rect2(x,387,82,27),15)
		var bar := VDBar.new(Color("e3797f") if i==0 or value<20 else JADE,74,7)
		place(panel,bar,Vector2.ZERO,Rect2(x+4,418,74,7))
		bar.set_value(value*100/[v.max_health,v.max_stamina,100,100,100][i])
		text(panel,str(roundi(value)),Rect2(x,426,82,27),16)
	text(panel,note if note else ("Потребности отключены" if not v.mode else "Пейте у берега. Спите в укрытии."),Rect2(19,456,434,43),16,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 5:
		small_button(panel,["Пить","Поесть","Отдых","Сон","Лечить"][i],"break/"+["water","eat","rest","sleep","wrap"][i],Rect2(22+i*87,506,83,50))
	var y := 127
	for id: String in r.STATS:
		var entry := {}
		entry.name = small_button(panel,r.STATS[id][0],"stat/"+id,Rect2(464,y,166,44))
		entry.value = text(panel,"",Rect2(630,y,277,44),16)
		entry.minus = small_button(panel,"−","sub/"+id,Rect2(907,y,49,44))
		entry.plus = small_button(panel,"+","add/"+id,Rect2(962,y,51,44))
		stat_rows[id] = entry
		y += 47
	stat_note = text(panel,"",Rect2(450,454,574,51),15,GOLD)
	reset_stats = small_button(panel,"Отменить","reset_stats",Rect2(464,506,221,50))
	commit_stats = small_button(panel,"Применить","apply_stats",Rect2(692,506,321,50),true)
	show_stats(game)

func draft_cost() -> int:
	var n := 0
	for value: int in proposed.values():
		n += value
	return n

func draft_stat(game: Journey, action: String) -> void:
	var key := action.get_slice("/",1)
	if action=="reset_stats":
		proposed.clear()
	elif key in game.skills.rpg.STATS:
		var toggle := action.begins_with("stat/")
		var details := is_instance_valid(stat_help)
		if details:
			stat_help.hide()
			stat_help.queue_free()
			stat_help = null
		if (details and not toggle) or (toggle and (not details or focused_stat!=key)):
			var r := game.skills.rpg
			stat_help = tile(panel,Rect2(22,128,428,254))
			text(stat_help,r.STATS[key][0],Rect2(51,7,326,49),22,JADE)
			small_button(stat_help,"×","stat/"+key,Rect2(369,6,52,51))
			text(stat_help,ABILITY[key],Rect2(16,59,396,109),18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var paths := PackedStringArray()
			for id: String in r.TRAINING[key]:
				paths.append(r.TRACKS[id])
			text(stat_help,"Практика\n"+"  ·  ".join(paths),Rect2(10,177,408,63),16,GOLD)
		focused_stat = key
		if action.begins_with("add/") and draft_cost()<game.skills.rpg.available():
			proposed[key] = proposed.get(key,0)+1
		if action.begins_with("sub/") and proposed.get(key,0)>0:
			proposed[key] -= 1
	show_stats(game)

func show_stats(game: Journey) -> void:
	var r := game.skills.rpg
	var n := draft_cost()
	stat_points.text = "Свободно очков   %d"%[r.available()-n]
	for key: String in stat_rows:
		var entry: Dictionary = stat_rows[key]
		var add: int = proposed.get(key,0)
		entry.name.modulate = JADE if key==focused_stat else CREAM
		entry.minus.disabled = add==0
		entry.plus.disabled = n>=r.available()
		var total := str(r.total(key))
		if add:
			total += " → %d"%r.total(key,add)
		entry.value.text = "%s   ·   %s"%[total,r.STATS[key][1]]
		entry.value.modulate = JADE if add else CREAM
	var id := focused_stat
	var delta := maxi(1,proposed.get(id,0))
	var breakdown := "База %d  ·  практика %d  ·  очки %d  ·  вещи %d  ·  эффекты %d"%[r.BASE,r.training(id),r.spent.get(id,0),r.gear.get(id,0),r.temporary.get(id,0)]
	stat_note.text = "%s\n%s (%+d)   %s  →  %s"%[breakdown,r.STATS[id][1],delta,r.preview(id,0),r.preview(id,delta)]
	commit_stats.disabled = not n
	reset_stats.disabled = not n
	commit_stats.text = "Применить   ·   %d"%n if n else "Применить"

func resting(sleeping: bool) -> void:
	clear()
	var message_text := "Сон у огня" if sleeping else "Передышка"
	var caption := text(frame,message_text,Rect2(-144,35,288,56),22,GOLD,Vector2(0.5,0))
	caption.add_theme_stylebox_override("normal",style(GLASS))
	button(frame,"?","help",Rect2(-90,22,64,64),false,Vector2.RIGHT)
	button(frame,"Встать","back",Rect2(-124,-100,248,68),true,Vector2(0.5,1))

func progression(game: Journey, section: String, note: String="") -> void:
	if section=="stats":
		break_menu(game,note)
		return
	page = "talents" if section=="tree" else section
	book_shell()
	if page=="talents":
		talent_page(game,note)
		return
	var r := game.skills.rpg
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(panel,scroll,Vector2.ZERO,Rect2(22,92,476,460) if page=="tracks" else Rect2(22,92,992,460))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",7)
	scroll.add_child(content)
	scroll.add_child(Swipe.new())
	if page=="standing":
		if not r.standing:
			text(panel,"Пока нет знакомств с фракциями.",Rect2(90,146,860,78),22)
		for key: String in r.standing:
			var label := Label.new()
			label.text = key+"   ·   "+str(r.standing[key])
			label.custom_minimum_size = Vector2(944,52)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			content.add_child(label)
		return
	if not game.encounter.mode and path_id in ["hunt","process"]:
		path_id = "gather"
	for key: String in r.SOURCES:
		if not game.encounter.mode and key in ["hunt","process"]:
			continue
		var level := r.level(key)
		var xp: int = r.tracks[key]
		var row := button(content,"","track/"+key,Rect2())
		row.custom_minimum_size = Vector2(451,84)
		place(row,Emblem.new(TRACK_ICONS[key]),Vector2.ZERO,Rect2(12,13,57,57))
		var title := text(row,r.TRACKS[key],Rect2(84,4,266,30),18)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		text(row,"Ур. %d"%level,Rect2(344,4,94,30),18,GOLD)
		var bar := VDBar.new(VDUI.ACCENT,346,8)
		place(row,bar,Vector2.ZERO,Rect2(84,39,346,8))
		var start := r.threshold(level-1,key)
		bar.set_value(100.0*(xp-start)/(r.threshold(level,key)-start))
		text(row,"%d / %d опыта    ·    Очков %d"%[xp,r.threshold(level,key),r.available(key)],Rect2(80,48,359,32),16,JADE)
		if key==path_id:
			scroll.call_deferred("ensure_control_visible",row)
	show_path(game,path_id)

var path_panel: Panel

func show_path(game: Journey, id: String) -> void:
	var r := game.skills.rpg
	if id not in r.SOURCES or (not game.encounter.mode and id in ["hunt","process"]):
		return
	path_id = id
	if is_instance_valid(path_panel):
		path_panel.hide()
		path_panel.queue_free()
	path_panel = tile(panel,Rect2(508,92,506,460))
	for b: Button in panel.find_children("*","Button",true,false):
		var action: String = b.get_meta("action","")
		if action.begins_with("track/"):
			b.modulate = Color("c2fce9") if action=="track/"+id else Color("cebdd2")
	text(path_panel,"%s   ·   Ур. %d"%[r.TRACKS[id],r.level(id)],Rect2(10,9,486,40),23,GOLD)
	text(path_panel,r.SOURCES[id],Rect2(16,49,474,47),17).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text(path_panel,"ПРАКТИКА",Rect2(10,99,486,29),14,JADE)
	var y := 130
	var practice: Array = r.PRACTICES.get(id,[])
	if practice:
		for key: String in practice:
			var mastery := game.skills
			var line := "%s  ·  ур. %d  ·  %d / %d опыта"%[mastery.SKILLS[key][0],mastery.level(key),mastery.xp[key],mastery.next(key)]
			text(path_panel,line,Rect2(12,y,482,30),17)
			text(path_panel,mastery.benefit(key),Rect2(12,y+29,482,30),16,VDUI.TEXT_DIM)
			y += 64
	else:
		text(path_panel,"%d / %d опыта направления"%[r.tracks[id],r.threshold(r.level(id),id)],Rect2(10,135,486,42),19)
		var source := {"nature":"Изучено видов · %d"%game.observed.size(),"hunt":"Опыт за победу, не за каждый удар.","merchant":"Для роста нужны завершённые сделки."}
		text(path_panel,source.get(id,""),Rect2(10,179,486,52),17,VDUI.TEXT_DIM)
	text(path_panel,"ПРИЁМЫ    ·    ОЧКОВ %d"%r.available(id),Rect2(14,262,478,32),15,JADE)
	y = 297
	if id in r.last:
		text(path_panel,"За результат · "+r.last[id],Rect2(10,y,486,40),16,GOLD)
		y += 43
	for key: String in r.TREE:
		if r.TREE[key].track==id and y<380:
			text(path_panel,"%s    %d / %d"%[r.TREE[key].name,r.rank(key),r.TREE[key].cap],Rect2(10,y,486,40),18)
			y += 43
	small_button(path_panel,"К улучшениям  →","tree_for/"+id,Rect2(20,388,466,55),true)

func focus_path(game: Journey, key: String) -> void:
	var r := game.skills.rpg
	talent_query = ""
	filter_state = -1
	filter_type = ""
	talent_id = ""
	path_id = key
	progression(game,"tree")

const TRACK_ICONS := {"gather":"pick","smith":"tool_hammer","nature":"berry","logistics":"bag.field","engineer":"bench",
	"adventure":"sword","process":"hide_deer","hunt":"bow","builder":"camp","farmer":"radish","angler":"rod",
	"mage":"quartz","alchemist":"potion_heal","merchant":"chest","cook":"fire"}
# Use stable perk IDs. Only the textures of the selected graph load.
const FIRST_ART := {
	# gather
	"pack":"bag_field","stroke":"need_stamina","timber":"wood","streak":"ore_iron",
	"splitter":"tool_axe_2","geode":"quartz","bark":"fiber","wedge":"tool_pick_2",
	# smith
	"temper":"ingot_iron","jig":"nails","flux":"gem_ruby","hammer":"tool_hammer",
	"tongs":"handle","harden":"weapon_sword_iron","draft":"piece_fire","salvage":"weapon_hammer_stone",
	# angler
	"line":"bag_creel","twitch":"tool_rod_1","release":"trout","strike_time":"action_fish",
	"baitsave":"bait","slack":"rope","current":"perch","night_line":"moonfish",
	# merchant
	"bargain":"action_quest","fresh":"mullet","ore_trade":"ore_copper","harvest_fair":"radish",
	"foundry":"ingot_copper","furrier":"pelt_fox","account":"piece_chest","auction":"gem_moonstone",
	# engineer
	"joinery":"board","fixture":"piece_bench","fiberwork":"thread","truing":"action_settings",
	"axle":"nails","dowel":"handle","sawyer":"tool_axe_1","brace":"armor_bracers",
	# farmer
	"soil":"radish","mulch":"fiber","irrigate":"tool_watering_can","seeds":"seed_wheat",
	"furrow":"tool_hoe_1","sprout":"seed_radish","sickle":"wheat","berries":"berry",
	# builder
	"scaffold":"piece_floor","mason":"stone","survey":"action_map","stud":"piece_wall",
	"crane":"rope","beam":"board","hearth":"piece_fire","yard":"piece_bench",
	# cook
	"simmer":"piece_fire","stock":"bone","snack":"roast_meat","fish_broth":"perch",
	"ration":"bag_pouch","stewpot":"stew","tea":"potion_heal","carbs":"wheat",
	# adventure
	"wind":"potion_heal","stride":"action_sit","spring":"action_evade","camping":"action_sleep",
	"olympus":"need_health","forage":"berry","breathe":"need_stamina","scout":"action_map",
	# nature
	"watch":"skill_explore","steps":"armor_cloak","night_eye":"gear_lantern","caution":"outfit_traveler",
	"study":"action_recipes","birdsong":"action_talk","plume":"feather","recognise":"antler",
	# hunt
	"parry":"action_evade","archery":"weapon_bow_wood","shield":"weapon_shield_iron","tracking":"action_shoot",
	"opening":"action_attack","spearwork":"weapon_spear_iron","riposte":"weapon_sword_iron","heavy":"weapon_axe_iron",
	# process
	"carve":"hide_deer","quickcut":"weapon_dagger_copper","sinew":"sinew","anatomy":"bone",
	"pelt":"pelt_fox","marrow":"armor_greaves_iron","paring":"ingot_iron","tallow":"meat",
	# adventure
	"cork":"potion_heal","linen":"cloth","tread":"armor_greaves_iron","brink":"need_health",
	"restitch":"thread","bivouac":"action_camp","knots":"rope","ascent":"skill_explore",
	# alchemist
	"clarify":"shell","decant":"potion_heal","macerate":"berry","essence":"mushroom_glow",
	"conserve":"bag_herbalist","distill":"need_temperature","catalyst":"ore_crystal","bloom":"seed_berry",
	"water":"need_water","oiling":"resin","quicksilver":"ore_silver","sparks":"piece_fire",
	"cask":"piece_chest","herb":"fiber","reserve":"bag_pouch","moonrise":"gem_moonstone",
	# angler
	"castline":"tool_rod_1","spoon":"bait","surge":"need_stamina","gill":"perch",
	"floorline":"shell","silk":"thread","longfight":"catfish","beacon":"piece_lantern",
	# builder
	"lintel":"piece_door","rack":"piece_chest","lath":"board","stove":"piece_fire",
	"joints":"nails","walling":"piece_wall_stone","glass":"piece_window","screw":"tool_hammer",
	# cook
	"porridge":"seed_wheat","sorbet":"berry","salt":"shell","ember":"piece_fire",
	"bouillon":"stew","potluck":"supper","pickle":"carp","smoke":"roast_meat",
	# engineer
	"vise":"tool_hammer","bladeguide":"weapon_sword_iron","glueline":"resin","stitcher":"thread",
	"bending":"weapon_bow_wood","lathe":"handle","warp":"cloth","mortise":"nails",
	# farmer
	"roots":"tool_hoe_1","dew":"need_water","grain":"seed_wheat","canopy":"piece_roof",
	"soilbed":"action_till","coast":"shell","winter":"need_temperature","perennial":"seed_berry",
	# gather
	"kindling":"piece_fire","seam":"ore_iron","shale":"stone","sapwood":"resin",
	"vein":"ore_silver","wedges":"handle","coldrock":"ore_crystal","logger":"skill_logging",
	# hunt
	"buckler":"weapon_shield_wood","sidestep":"action_evade","haft":"handle","pivot":"action_rotate",
	"skewer":"weapon_spear_iron","quiver":"bag_quiver","cleave":"weapon_axe_iron","blade":"weapon_sword_iron",
	# merchant
	"bales":"cloth","ironprice":"ingot_iron","apothecary":"potion_heal","wholesale":"piece_chest",
	"stickers":"action_quest","carter":"bag_frame","firstaid":"armor_bracers","relics":"gem_abyssite",
	# nature
	"den":"action_camp","banks":"action_fish","dawn":"piece_lantern","dusk":"gem_moonstone",
	"scars":"need_health","burrows":"action_dig","bough":"fiber","oldstone":"stone",
	# process
	"brush":"pelt_fox","lard":"meat","awl":"thread","hound":"bone",
	"hare":"hide_deer","antler":"antler","fillet":"carp","sole":"leather",
	# smith
	"banked":"ore_coal","crucible":"ingot_copper","evenheat":"piece_fire","apron":"armor_cuirass_leather",
	"anvil":"tool_hammer","mandrel":"handle","pattern":"action_recipes","ladle":"ingot_iron",
}
const TalentView := preload("res://modules/visual_direction/menus/vd_talent_view.gd")
var graph: TalentView
var talent_id := ""
var talent_pane: Panel
const Comparison:=preload("res://modules/ui/reel25.gd")
var player25:Comparison
var shown_rank:=0
func watching()->bool:
	return is_instance_valid(player25) and player25.is_inside_tree()

func reel_action(action:String)->void:
	if watching():
		if action=="close":
			player25.get_parent().remove_child(player25)
			player25.queue_free()
			player25=null
			panel.show()
			if is_instance_valid(talent_pane):
				var back:=talent_pane.get_node_or_null("Compare") as Button
				if back:back.grab_focus()
		else:player25.control(action)
	elif action=="open" and is_instance_valid(talent_pane) and talent_pane.is_visible_in_tree() and talent_id in Comparison.DATA:
		var talent:Dictionary=Comparison.R.TREE[talent_id]
		panel.hide()
		player25=Comparison.new()
		place(frame,player25,Vector2(.5,.5),Rect2(-518,-286,1036,572))
		player25.configure(self,talent_id,shown_rank,PERK_ART.get(talent_id,TRACK_ICONS[talent.track]))

var talent_query := ""
var graph_cameras:={}
var filter_state := -1
var filter_type := ""

static var PERK_ART:=FIRST_ART.merged(preload("res://modules/game/home_schools.gd").ART).merged(
	preload("res://modules/game/field_schools.gd").ART).merged(
	preload("res://modules/game/trade_schools.gd").ART).merged(
	preload("res://modules/game/hunt_schools.gd").ART)

# Columns are topological depth. Preserve sibling order and bias toward the
# branch that leads to the node. Cross-track alternatives stay in the card.
static func arrange_path(nodes:Array,r:RefCounted)->Dictionary:
	var placed:={}
	var layer:={}
	var columns:=[]
	var todo:=nodes.duplicate()
	while todo:
		var before:=todo.size()
		for row:Dictionary in todo.duplicate():
			var depth:=0
			for route:Array in r.TREE[row.id].routes:
				for key:String in route:
					if r.TREE[key].track!=row.topic:continue
					if not layer.has(key):
						depth=-1
						break
					depth=maxi(depth,layer[key]+1)
				if depth<0:break
			if depth<0:continue
			layer[row.id]=depth
			while columns.size()<=depth:columns.append([])
			columns[depth].append(row.id)
			todo.erase(row)
		if todo.size()==before:return {}
	for j in columns.size():
		var column:Array=columns[j]
		var sort_key:={}
		for key:String in column:
			var bary:=0.
			var count:=0
			for route:Array in r.TREE[key].routes:
				for parent:String in route:
					if parent in placed:
						bary+=placed[parent][1]
						count+=1
			sort_key[key]=bary/maxi(1,count)+.01*column.find(key)
		column.sort_custom(func(a:String,b:String)->bool:return sort_key[a]<sort_key[b])
		for i in column.size():
			placed[column[i]]=[(j-(columns.size()-1)*.5)*118.,(i-(column.size()-1)*.5)*90.]
	return placed

const INK := {"smith":"f2b074","nature":"86dcb6","angler":"7bd4ee","gather":"a2d580",
	"engineer":"efba96","builder":"edca8d","cook":"f4937e","merchant":"f8d887",
	"process":"ed927e","hunt":"e48fa3","farmer":"c7d680","adventure":"a7afff","alchemist":"ce9ff7"}

func talent_page(g: Journey, note: String) -> void:
	var r := g.skills.rpg
	var rows := []
	var positions := {}
	var topics := []
	# Each visit constructs only this path. Other professions contribute
	# alternative requirements, never invisible vertices in the active graph.
	if path_id not in r.SOURCES or (not g.encounter.mode and path_id in ["hunt","process"]):
		path_id = "gather"
	var themes := []
	for id: String in r.TREE:
		var t: Dictionary = r.TREE[id]
		if not g.encounter.mode and t.track in ["hunt","process"]:
			continue
		if t.track not in themes:
			themes.append(t.track)
			if t.track==path_id:
				topics.append({"id":t.track,"color":INK.get(path_id,"bda5ff"),"title":r.TRACKS[t.track]})
		if t.track!=path_id:
			continue
		var links := []
		for route in t.routes:
			for parent in route:
				if r.TREE[parent].track==path_id and {"talent":parent} not in links:
					links.append({"talent":parent})
		var ranks := []
		for n in t.cap:
			ranks.append({"cost":1,"requires":{"all":links} if t.routes.size()==1 else {"any":links}})
		rows.append({"id":id,"title":t.name,"tags":["keystone" if t.type=="key" else t.type],"topic":t.track,"ranks":ranks,"icon_id":PERK_ART.get(id,TRACK_ICONS.get(t.track,""))})
	positions=arrange_path(rows,r)
	graph = TalentView.new()
	graph.rpg = r
	place(panel,graph,Vector2.ZERO,Rect2(20,153,652,385))
	graph.load_track({"talents":rows,"layout":{"topics":topics,"positions":positions},"progress":r.ranks})
	graph.tree_exiting.connect(store_graph.bind(graph,path_id))
	if path_id in graph_cameras:graph.call_deferred("resume_camera",graph_cameras[path_id])
	var search := LineEdit.new()
	search.placeholder_text = "Поиск талантов"
	search.text = talent_query
	place(panel,search,Vector2.ZERO,Rect2(20,93,204,49))
	var jobs := OptionButton.new()
	for track in themes:
		jobs.add_item(r.TRACKS[track])
	jobs.selected = themes.find(path_id)
	place(panel,jobs,Vector2.ZERO,Rect2(234,93,232,49))
	var filters := MenuButton.new()
	filters.text = "Фильтры ▾"
	var pop := filters.get_popup()
	for label in ["Все таланты","Доступные","Изученные","Закрытые","Активные","Пассивные","Ключевые"]:
		pop.add_item(label)
	pop.add_theme_constant_override("v_separation",28)
	place(panel,filters,Vector2.ZERO,Rect2(470,93,135,49))
	var center := VDUI.button("⊙")
	place(panel,center,Vector2.ZERO,Rect2(610,93,60,49))
	center.pressed.connect(graph.fit_all)
	var matches := text(panel,"",Rect2(22,532,644,32),15,VDUI.TEXT_DIM)
	graph.matches_changed.connect(func(count: int) -> void:
		if not graph.filtering():
			matches.text = "Коснитесь узла   ·   Масштаб двумя пальцами или колесом"
			return
		matches.text = "Найдено %d   ·   Перетаскивайте карту и меняйте масштаб"%count if count else "Совпадений нет. Измените запрос или фильтры.")
	graph.set_filter("type",filter_type)
	graph.set_filter("state",filter_state)
	graph.set_search(talent_query)
	jobs.item_selected.connect(func(i: int) -> void:
		focus_path(g,themes[i]))
	search.text_changed.connect(func(s: String) -> void:
		talent_query = s
		graph.set_search(s)
		graph.next_match())
	search.text_submitted.connect(func(_s: String) -> void: graph.next_match())
	pop.id_pressed.connect(func(i: int) -> void:
		filter_state = [-1,1,2,0,-1,-1,-1][i]
		filter_type = ["","","","","active","passive","keystone"][i]
		graph.set_filter("type",filter_type)
		graph.set_filter("state",filter_state)
		graph.next_match())
	graph.node_selected.connect(func(i: int) -> void: talent_detail(g,i,""))
	var selected_i := maxi(0,graph.ids.find(talent_id))
	graph.select(selected_i)
	# Programmatic preselection must not complete the discovery lesson.
	graph.node_selected.connect(func(_i: int) -> void: command.emit("talent_selected"))
	if note:
		talent_detail(g,selected_i,note)
	button(panel,"Сбросить все деревья","refund",Rect2(684,500,330,54)).disabled = r.ranks.is_empty()

func store_graph(view:TalentView,key:String)->void:
	if is_instance_valid(view):graph_cameras[key]=[view.zoom,view.offset]

func talent_detail(g: Journey, i: int, note: String) -> void:
	if is_instance_valid(talent_pane):
		talent_pane.hide()
		talent_pane.queue_free()
	talent_pane = Panel.new()
	talent_pane.add_theme_stylebox_override("panel",style(VDUI.PANEL_2))
	place(panel,talent_pane,Vector2.ZERO,Rect2(684,92,330,398))
	if i<0:
		return
	talent_id = graph.ids[i]
	var r := g.skills.rpg
	var node: Dictionary = r.TREE[talent_id]
	var rank := r.rank(talent_id)
	shown_rank=rank
	var category: String = {"active":"Активный","passive":"Пассивный","key":"Ключевой"}[node.type]
	text(talent_pane,node.name,Rect2(8,8,314,42),23,GOLD)
	text(talent_pane,"%s  ·  %d/%d"%[category,rank,node.cap],Rect2(8,49,314,33),17)
	text(talent_pane,r.TRACKS[node.track]+"  ·  Очки "+str(r.available(node.track)),Rect2(6,84,318,38),16,GOLD)
	text(talent_pane,g.watch_description() if talent_id=="watch" else node.effect,Rect2(14,125,302,93),17).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var req := "Требуется "+r.requires(talent_id) if node.routes else "Без предварительных талантов"
	text(talent_pane,req,Rect2(12,212,306,57),15,VDUI.TEXT_DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var compare:=small_button(talent_pane,"▶  Сравнить","reel/open",Rect2(12,272,306 if not note else 149,52))
	compare.name="Compare"
	if note:text(talent_pane,note,Rect2(164,270,157,58),14,GOLD).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if talent_id in g.techniques.ARTS and rank:
		button(talent_pane,"%d с"%ceili(r.cooldown) if r.cooldown else "Применить","invoke/"+talent_id,Rect2(12,333,149,54),true).disabled = r.cooldown>0
		button(talent_pane,"На панель","belt/"+str(maxi(0,g.techniques.slots.find(""))),Rect2(169,333,149,54))
	else:
		button(talent_pane,"Изучено" if rank==node.cap else "Изучить · 1 очко","invest/"+talent_id,Rect2(12,333,306,54),true).disabled = not graph.can_learn(i)

var art_index:=0
var read_effect:=""

func ledger_list(parent:Control,box:Rect2,extent:int)->Control:
	var area:=ScrollContainer.new()
	area.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	place(parent,area,Vector2.ZERO,box)
	var contents:=Control.new()
	contents.custom_minimum_size=Vector2(box.size.x-22,extent)
	area.add_child(contents)
	area.add_child(Swipe.new())
	return contents

func effect_cards(card:Control,g:Journey)->void:
	var v:=g.vitals
	var t:=g.techniques
	var list:=t.effects(g)
	var keys:=t.candidates(g)
	text(card,"Состояние",Rect2(0,84,480,39),23,GOLD)
	text(card,"Энергия %d/%d   ·   %.0f °C"%[roundi(v.stamina),roundi(v.max_stamina),v.temperature],Rect2(0,119,480,22),17)
	text(card,"Эффективность работы %s   ·   Восстановление %s"%[v.ratio_label(v.efficiency()),v.ratio_label(v.regen())],Rect2(0,142,480,24),15)
	var extent:=0
	for row:Array in list:extent+=132 if row[2].count("\n")>1 else 96
	var effects_layer:=ledger_list(card,Rect2(-22,170,506,361),maxi(335,extent))
	if not list:
		text(effects_layer,"Нет временных эффектов",Rect2(10,52,454,44),20,VDUI.TEXT_DIM)
		text(effects_layer,"Выпейте состав или приготовьте горячую еду.\nЗначки появятся под полосой энергии.",Rect2(6,103,463,82),17)
	var order:=[]
	for row:Array in list:
		if row[0]==read_effect:order.push_front(row)
		else:order.append(row)
	read_effect=""
	var y:=0
	for i in order.size():
		var row:Array=order[i]
		var height:=124 if row[2].count("\n")>1 else 88
		var tile_row:=tile(effects_layer,Rect2(0,y,480,height))
		y+=height+8
		var ink:=Color("ff988a") if row[4] else Color("79e5c4")
		var badge:=VDMenu.icon_rect(row[0],38)
		badge.mouse_filter=MOUSE_FILTER_IGNORE
		place(tile_row,badge,Vector2.ZERO,Rect2(11,22,40,40))
		text(tile_row,row[1],Rect2(64,5,270,34),19,ink).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		text(tile_row,row[3],Rect2(337,6,138,32),16,ink)
		text(tile_row,row[2],Rect2(64,36,408,height-40),16).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text(card,"Быстрые действия",Rect2(492,84,410,39),23,GOLD)
	for i in t.slots.size():
		var id:=t.slots[i]
		var picker:=button(card,"F%d"%[i+1],"belt/"+str(i),Rect2(487+i*141,130,135,58),art_index==i)
		picker.alignment=HORIZONTAL_ALIGNMENT_LEFT
		picker.add_theme_font_size_override("font_size",18)
		var art:Control=VDMenu.icon_rect(t.ARTS[id],40) if id in t.ARTS else (preload("res://modules/ui/emblem.gd").new(id) if id else Label.new())
		if not id:
			art.text="+"
			art.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			art.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		art.mouse_filter=MOUSE_FILTER_IGNORE
		place(picker,art,Vector2.ZERO,Rect2(62,6,46,46))
		picker.tooltip_text=t.title(g,id) if id else "Свободно"
	text(card,"Выберите ячейку, затем приём или припас",Rect2(490,190,420,39),16,VDUI.TEXT_DIM)
	var choices:=ledger_list(card,Rect2(493,235,427,297),maxi(284,keys.size()*73+67))
	for i in keys.size():
		var key:=keys[i]
		var action:=button(choices,"","bind/"+key,Rect2(0,i*73,400,68),key==t.slots[art_index])
		for style_id in ["normal","hover","pressed"]:(action.get_theme_stylebox(style_id) as StyleBoxFlat).set_corner_radius_all(13)
		var art:=key in t.ARTS
		var icon:Control=VDMenu.icon_rect(t.ARTS[key],40) if art else preload("res://modules/ui/emblem.gd").new(key)
		icon.mouse_filter=MOUSE_FILTER_IGNORE
		place(action,icon,Vector2.ZERO,Rect2(8,12,44,44))
		text(action,t.title(g,key),Rect2(55,4,335,32),18).mouse_filter=MOUSE_FILTER_IGNORE
		text(action,("Приём   ·   " if art else "В сумке   ·   ")+t.cost(g,key),Rect2(55,32,335,29),15,Color("90ead1")).mouse_filter=MOUSE_FILTER_IGNORE
	if not keys:text(choices,"Изучите «Второе дыхание» или\nположите в сумку лечебный предмет.",Rect2(5,90,390,98),18)
	button(choices,"Очистить ячейку","bind/",Rect2(0,keys.size()*73,400,58)).disabled=not t.slots[art_index]
