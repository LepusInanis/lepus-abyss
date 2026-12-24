extends RefCounted
## A portable stack has one owner. Chest slots and dropped tools store their
## condition inline. Bag rows reference the old workshop/inventory counters.
const Cargo := preload("res://modules/game/cargo.gd")
const Data := Cargo.Data
const SLOTS := 24
const PREFIX := "box:"

static func valid_integer(value: Variant, lo: int, hi: int) -> bool:
	return (value is int or value is float) and value>=lo and value<=hi and floorf(value)==value

static func decode(v: Variant) -> Dictionary:
	if not v is Dictionary or not v.get("id") is String:
		return {}
	var id: String = v.id
	if id not in Data.TOOLS and id not in Data.ITEMS or not valid_integer(v.get("n"),1,Cargo.stack(id)):
		return {}
	var p := {"id":id,"n":int(v.n)}
	if id in Data.TOOLS:
		if not valid_integer(v.get("grade"),0,Data.GRADES.size()-1) or not valid_integer(v.get("serial"),1,1_000_000_000):
			return {}
		p.grade = int(v.grade)
		p.serial = int(v.serial)
		if not valid_integer(v.get("left"),0,Data.GRADES[p.grade].uses):
			return {}
		p.left = int(v.left)
		if not preload("res://modules/game/profile.gd").valid_finish(v):return {}
		if p.left>preload("res://modules/game/crafting.gd").capacity(v):return {}
		if v.has("form"):p.form={"quality":int(v.form.quality),"trim":int(v.form.trim)}
	elif id in Data.Arsenal.LIFE:
		if not valid_integer(v.get("left"),1,Data.Arsenal.LIFE[id]):
			return {}
		p.left = int(v.left)
		if v.has("temper"):
			if not valid_integer(v.temper,0,100):return {}
			p.temper=int(v.temper)
	return p if v.size()==p.size() else {}

static func valid_box(addr: String) -> bool:
	var slot := addr.trim_prefix(PREFIX).to_int()
	return addr==PREFIX+str(slot) and slot>=0 and slot<SLOTS

static func chest(g: RefCounted, source: String) -> Dictionary:
	if g.visit or g.town.walk.room or g.town.walk.climbing or not source.begins_with("chest/"):
		return {}
	var i: int = g.site.closest(g.position,["chest"])
	if i<0 or source!="chest/"+str(i):
		return {}
	var part: Dictionary = g.site.parts[i]
	if not part.has("box"):
		part.box = {}
	# Legacy unlimited wood/stone stocks drain into free slots without loss.
	for key: String in part.stock.keys():
		for slot in SLOTS:
			var addr := PREFIX+str(slot)
			if addr in part.box:
				continue
			var n := mini(part.stock[key],Cargo.stack(key))
			part.box[addr] = {"id":key,"n":n}
			part.stock[key] -= n
			if part.stock[key]==0:
				part.stock.erase(key)
				break
	return part

# Reject aliased instance IDs across *all* owners on load. A historical
# singleton without serial implicitly owned number one of its tool type.
static func validate(g: RefCounted, high: Variant) -> bool:
	if not valid_integer(high,0,1_000_000_000):
		return false
	g.workshop.counter = int(high)
	var used := {}
	for key: String in g.workshop.tools:
		var tool: Dictionary = g.workshop.tools[key]
		for t: Dictionary in [tool]+tool.get("spares",[]):
			var uid: int = t.get("serial",1)
			used[key+str(uid)] = true
			if t.has("serial"):
				g.workshop.counter = maxi(g.workshop.counter,uid)
	var entries := []
	for part: Dictionary in g.site.parts:
		entries.append_array(part.get("box",{}).values())
	for s: Dictionary in g.encounter.loot.sources.values():
		if s.has("parcel"):
			entries.append(s.parcel)
	for p: Dictionary in entries:
		if not p.has("serial"):
			continue
		if used.has(p.id+str(p.serial)):
			return false
		used[p.id+str(p.serial)] = true
		g.workshop.counter = maxi(g.workshop.counter,p.serial)
	return true

static func packet(g: RefCounted, addr: String) -> Dictionary:
	if not addr in g.cargo.cells:
		return {}
	var row: Array = g.cargo.cells[addr]
	var key: String = row[0]
	var p := {"id":key,"n":row[1]}
	if key in Data.TOOLS:
		var piece: Dictionary = g.workshop.instance(row)
		if not piece:
			return {}
		if piece.has("form"):p.form=piece.form
		p.merge({"grade":piece.grade,"left":piece.left,"serial":piece.get("serial",1)})
	elif key in Data.Arsenal.LIFE:
		p.left = Data.Arsenal.LIFE[key]
		# The old arsenal stores only one worn weapon per kind, always first.
		for a: String in g.cargo.cells:
			if g.cargo.cells[a][0]==key:
				if a==addr:
					p.left = g.encounter.remaining(key)
					if key in g.encounter.temper:p.temper=g.encounter.temper[key]
				break
	return p

var tools: Dictionary
var inventory: Dictionary
var temper: Dictionary
var life: Dictionary
var cells: Dictionary
var cancel := ""
var reserved := 0

func _init(g: RefCounted) -> void:
	tools = g.workshop.tools.duplicate(true)
	inventory = g.inventory.duplicate()
	life = g.encounter.durability.duplicate()
	temper = g.encounter.temper.duplicate()
	cells = g.cargo.cells.duplicate(true)
	reserved = g.workshop.counter

func remove(addr: String, p: Dictionary) -> bool:
	var id: String = p.id
	if p.n<=0 or p.n>cells[addr][1]:
		return false
	if id in tools:
		var active: Dictionary = tools[id]
		var more: Array = active.get("spares",[])
		if active.get("serial",1)==p.serial:
			cancel = id
			if more:
				active = more.pop_front()
				tools[id] = active
			else:
				tools.erase(id)
		else:
			var found := false
			for spare: Dictionary in more:
				if spare.serial==p.serial:
					more.erase(spare)
					found = true
					break
			if not found:
				return false
		if more:
			active.spares = more
		else:
			active.erase("spares")
		reserved = maxi(reserved,p.serial)
	else:
		if inventory.get(id,0)<p.n:
			return false
		inventory[id] -= p.n
		if id in Data.Arsenal.LIFE and (p.has("temper") or p.left<Data.Arsenal.LIFE[id] or inventory[id]==0):
			cancel = id
			life.erase(id)
			temper.erase(id)
	cells[addr][1] -= p.n
	if cells[addr][1]==0:
		cells.erase(addr)
	return true

func receive(p: Dictionary, addr: String="") -> String:
	var key: String = p.id
	if key in Data.TOOLS:
		var t := {"grade":p.grade,"left":p.left,"serial":p.serial}
		if p.has("form"):t.form=p.form
		if key not in tools:
			tools[key] = t
		else:
			var old: Dictionary = tools[key]
			var more: Array = old.get("spares",[])
			if more.size()>=40:
				return "Нет места для ещё одной копии"
			old.serial = old.get("serial",1)
			for other: Dictionary in [old]+more:
				if other.serial==t.serial:
					return "Экземпляр уже в сумке"
			# Keep references to the resident singleton when a second copy arrives.
			for row: Array in cells.values():
				if row[0]==key and row.size()==2:
					row.append(old.serial)
			more.append(t)
			old.spares = more
	else:
		if key in Data.Arsenal.LIFE and (p.has("temper") or p.left<Data.Arsenal.LIFE[key]):
			if key in temper or life.get(key,0) and life[key]<Data.Arsenal.LIFE[key]:
				return "Уже есть изношенное оружие этого вида. Уберите его в сундук."
			if p.has("temper"):temper[key] = p.temper
			if p.left<Data.Arsenal.LIFE[key]:life[key] = p.left
		inventory[key] = inventory.get(key,0)+p.n
		if inventory[key]>100000:
			return "Достигнут предел запаса"
	if addr:
		if cells.has(addr):
			cells[addr][1] += p.n
		else:
			cells[addr] = [key,p.n,p.serial] if key in Data.TOOLS else [key,p.n]
	return ""

func commit(g: RefCounted, gaining: bool) -> String:
	if cancel and g.hand==cancel and (g.encounter.target>=0 or g.encounter.guard>0 or g.line.fish!=""):
		return "Сначала завершите действие"
	if gaining:
		var reason: String = g.cargo.problem(inventory,tools)
		if reason:
			return reason
	var plan: Dictionary = g.cargo.pack(inventory,tools,cells)
	if cancel:
		if g.hand==cancel:
			g.equip("fists")
		g.assign_slot(g.hotbar.find(cancel),"")
	g.inventory = inventory
	g.encounter.durability = life
	g.encounter.temper = temper
	g.workshop.tools = tools
	g.workshop.counter = reserved
	g.cargo.cells = plan.cells
	g.cargo.excess = plan.excess
	return ""

func discard(g: RefCounted, addr: String, amount: int) -> String:
	if g.town.walk.room or g.town.walk.climbing:return "Выбросить вещь можно на улице"
	var p := packet(g,addr)
	if not p or g.visit or g.encounter.loot.sources.size()>=8192:
		return "Сейчас нельзя оставить вещи"
	var at := Vector2.INF
	for i in 9:
		var q: Vector2 = g.position+g.direction.normalized().rotated(TAU*i/8)*(.65 if i<8 else 0.0)
		if g.island.clear_at(q,.18) and g.loot_reachable(g.position,q) and not g.site.blocked(q,.18):
			at = q
			break
	if not at.is_finite():
		return "Нужно свободное место"
	p.n = amount
	if not remove(addr,p):
		return "Недоступная стопка"
	var why := commit(g,false)
	if why:
		return why
	var loot: RefCounted = g.encounter.loot
	loot.drop(at,{p.id:p.n})
	if p.has("left"):
		loot.sources[str(loot.serial)].parcel = p
	return ""

func exchange(g: RefCounted, source: String, src: String, dst: String, n: int) -> String:
	var part := chest(g,source)
	if not part:
		return "Сундук недоступен"
	var slots: Array = g.cargo.slots()
	for a: String in [src,dst]:
		if not valid_box(a) and not a in slots:
			return "Ячейка недоступна"
	var from_box := valid_box(src)
	var to_box := valid_box(dst)
	if not from_box and not to_box:
		return g.cargo.move(src,dst,n)
	var box: Dictionary = part.box.duplicate(true)
	var p: Dictionary = box.get(src,{}) if from_box else packet(g,src)
	var q: Dictionary = box.get(dst,{}) if to_box else packet(g,dst)
	if not p or dst==src or n<1 or n>p.n:
		return "Выберите предмет и количество"
	var swap: bool = q and (p.id!=q.id or Cargo.stack(p.id)==1)
	if swap and n<p.n:
		return "Для обмена выберите всю стопку"
	if q and not swap:
		n = mini(n,Cargo.stack(p.id)-q.n)
		if n<=0:
			return "Стопка заполнена"
	var outbound := p.duplicate()
	outbound.n = n
	if not to_box and not g.cargo.accepts(dst,p.id) or swap and not from_box and not g.cargo.accepts(src,q.id):
		return "Не подходит этой сумке"
	if from_box:
		p.n -= n
		if not p.n:
			box.erase(src)
	elif not remove(src,outbound):
		return "Предмет недоступен"
	var reason := ""
	if swap:
		if not to_box and not remove(dst,q):
			return "Обмен недоступен"
		if from_box:
			box[src] = q
		else:
			reason = receive(q,src)
	if not reason:
		if to_box:
			if q and not swap:
				q.n += n
			else:
				box[dst] = outbound
		else:
			reason = receive(outbound,dst)
	if not reason:
		reason = commit(g,not to_box or swap and not from_box)
	if not reason:
		part.box = box
	return reason
