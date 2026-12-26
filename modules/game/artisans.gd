extends RefCounted
## A commission reserves materials on acceptance. The receipt is the source
## of truth until handover, independent of NPC scene lifetime and retail stock.
const Folio:=preload("res://modules/game/folio.gd")
const Parcel:=preload("res://modules/game/parcel.gd")
# [name of workshop, first hour, last hour (exclusive), products]
const HOUSES:={
	"smith":["Кузница",6,22,["pick1","axe2","sabre","armor.mail"]],
	"joiner":["Столярная",7,20,["bow","rim_shield","longbow"]],
	"tailor":["Дом портной",8,21,["armor.gambeson","bag.satchel","armor.scout"]],
	"herbalist":["Дом травника",6,20,["elixir.tide","elixir.hearth","elixir.focus"]],
	"pilot":["Рыбный дом",4,19,["rod1","rod2","bag.creel"]],
	"host":["Трактир",0,24,["stew","broth"]]}
# [labour, material provision, time in simulation seconds, minimum quality,
#  input reserve, output units, arrival cadence for specialist commissions].
# Labour exceeds the best salvage bid even for a customer-supplied workpiece.
const TERMS:={
	"pick1":[20,16,28,63,{"stone":3,"wood":2,"fiber":1},1,1],
	"axe2":[56,37,54,70,{"fine_iron":1,"handle":1,"wood":1},1,2],
	"sabre":[42,31,48,69,{"ingot":2,"handle":1},1,1],
	"armor.mail":[50,44,78,68,{"ingot":3,"fiber":2},1,2],
	"bow":[23,15,29,60,{"ash":1,"fiber":3},1,1],
	"rim_shield":[40,19,38,64,{"board":2,"fiber":2},1,1],
	"longbow":[103,54,69,71,{"ash":3,"sinew":2,"heartwood":1},1,2],
	"armor.gambeson":[17,22,36,64,{"fiber":5,"hide":1},1,1],
	"bag.satchel":[15,19,30,0,{"board":1,"fiber":5},1,1],
	"armor.scout":[35,32,49,71,{"hide":2,"sinew":1},1,2],
	"elixir.tide":[14,17,20,0,{"berry":1,"wheat":1},1,1],
	"elixir.hearth":[17,16,24,0,{"radish":1,"resin":1},1,1],
	"elixir.focus":[23,24,42,0,{"resin":1,"berry":2,"scale":1},1,2],
	"rod1":[20,15,25,60,{"wood":1,"fiber":3,"stone":1},1,1],
	"rod2":[56,48,51,70,{"moonstone":1,"copper_ring":1,"ash":1},1,2],
	"bag.creel":[14,17,27,0,{"fiber":4,"wood":1},1,1],
	"stew":[6,8,14,0,{"radish":1,"wheat":1},2,1],
	"broth":[11,19,24,0,{"radish":1,"wheat":1,"perch":1},1,1]}
const MAX_SERIAL:=100000000
var known:={}
var pending:={}
var route:=""
var used:={}
var serial:=0
var collected:={}
var notices:Array[String]=[]
var fed:=0.

func listing(g:RefCounted)->Array[Dictionary]:
	var list:Array[Dictionary]=[]
	for master:String in pending:
		var r:Dictionary=pending[master]
		var item:String=g.market.base(r.key)
		var status:="Принят" if r.left==r.eta else ("Готов" if not r.left else "В работе")
		list.append({"id":r.id,"master":master,"item":item,"name":g.Cargo.label(item),"at":g.contracts.address(master),
			"status":status,"ready":not r.left,"seconds":ceili(r.left)})
	return list

func offers(g:RefCounted,master:String,own:=false)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if master not in HOUSES:return out
	var turn:int=g.market.stalls[master].turn
	for key:String in HOUSES[master][3]:
		var data:Array=TERMS[key]
		var stamp:="%s-%s-%d-%d-%d"%[master,key,turn,int(own),serial+1]
		var fee:int=data[0]+(0 if own else data[1])
		var q:int=data[3]+(absi((stamp+g.market.origin).hash())%10 if data[3] else 0)
		var row:={"id":key,"token":stamp,"fee":fee,"eta":float(data[2]),"quality":q,"min_quality":data[3],"materials":data[4].duplicate(),"n":data[5],"own":own}
		row.issue=reason(g,master,row,turn)
		out.append(row)
	return out

func reason(g:RefCounted,master:String,r:Dictionary,turn:int)->String:
	var house:Array=HOUSES[master]
	if g.visit or g.contracts.neighbor(g)!=master:return "Подойдите к мастеру"
	if master in pending:return "Сначала заберите предыдущий заказ"
	if pending.size()>=3:return "Уже размещено три заказа"
	if serial>=MAX_SERIAL:return "Книга заказов заполнена"
	if g.clock*24.<house[1] or g.clock*24.>=house[2]:return "Приём с %02d до %02d ч"%[house[1],house[2]]
	if r.id in g.Data.Arsenal.LIFE and not g.encounter.mode:return "В мире нет охоты"
	if preload("res://modules/game/appraisal.gd").locked(g):return "Завершите действие"
	if r.own:
		for key:String in r.materials:
			if g.inventory.get(key,0)<r.materials[key]:return "Не хватает · "+g.Cargo.label(key)
	elif used.get(master,-1)==turn or (turn+absi((master+r.id+g.market.origin).hash()))%TERMS[r.id][6]:
		return "Нет сырья у мастера · принесите своё"
	if g.market.purse<r.fee:return "Не хватает монет"
	if g.market.stalls[master].funds>100000000-r.fee:return "Касса заполнена"
	return ""

func place(g:RefCounted,master:String,token:String)->String:
	var own:=token.get_slice("-",3)=="1"
	for r:Dictionary in offers(g,master,own):
		if token!=r.token:continue
		if r.issue:return r.issue
		var till:Dictionary=g.market.stalls[master]
		if own:
			for id:String in r.materials:g.inventory[id]-=r.materials[id]
			g.cargo.sync(g.inventory,g.workshop.tools)
		else:used[master]=till.turn
		g.market.purse-=r.fee
		till.funds+=r.fee
		serial+=1
		pending[master]={"key":r.id,"id":serial,"fee":r.fee,"materials":r.materials,"own":own,"left":r.eta,"eta":r.eta,"quality":r.quality}
		return ""
	return "Предложение изменилось · выберите заново"

func advance(g:RefCounted,delta:float)->void:
	if delta<=0:return
	fed=maxf(0,fed-delta)
	for master:String in pending:
		var r:Dictionary=pending[master]
		if r.left<=0:continue
		r.left=maxf(0,r.left-delta)
		if not r.left:notices.append(master)

func packet(g:RefCounted,key:String,q:int)->Dictionary:
	var p:Dictionary=g.market.sample(key)
	p.n=TERMS[key][5]
	if p.has("grade"):
		p.form={"trim":0,"quality":q}
		p.left=roundi(p.left*(.65+.0035*q))
	elif p.has("left"):
		p.temper=q
		p.left=roundi(p.left*(.65+.0035*q))
	return p

func collect(g:RefCounted,master:String,id:int)->String:
	if master not in pending or pending[master].id!=id:return "Нет такого заказа"
	if g.visit or g.contracts.neighbor(g)!=master:return "Получение только у мастера"
	if preload("res://modules/game/appraisal.gd").locked(g):return "Завершите действие"
	var r:Dictionary=pending[master]
	if r.left:return "Ещё в работе"
	var p:=packet(g,r.key,r.quality)
	var txn:=Parcel.new(g)
	if "grade" in p:
		txn.reserved+=1
		if txn.reserved>1000000000:return "Нет свободного номера"
		p.serial=txn.reserved
	var issue:=txn.receive(p)
	if not issue:issue=txn.commit(g,true)
	if issue:return issue+" · заказ сохранён"
	if "grade" in p:g.offer_slot(p.id)
	collected[master]=r
	pending.erase(master)
	if route==master:route=""
	notices.erase(master)
	return ""

func encode()->Dictionary:
	return {"learned":known.keys(),"orders":pending,"route":route,"claimed":collected,"batches":used,"serial":serial,"meal":fed}

func restore(g:RefCounted,data:Variant)->bool:
	if not data is Dictionary or not data.get("learned") is Array or not data.get("batches") is Dictionary:return false
	if not g.market.valid(data.get("serial"),MAX_SERIAL):return false
	if not data.get("meal") is float or not is_finite(data.meal) or data.meal<0 or data.meal>90:return false
	serial=int(data.serial)
	fed=data.meal
	for key:Variant in data.learned:
		if not key is String or key not in Folio.SHEETS or key in known:return false
		known[key]=true
	for key:String in g.jobs:
		if key in Folio.SHEETS and key not in known:return false
	for master:String in data.batches:
		if master not in HOUSES or not g.market.valid(data.batches[master],g.market.stalls[master].turn):return false
		used[master]=int(data.batches[master])
	var seen:={}
	for phase:String in ["claimed","orders"]:
		if not data.get(phase) is Dictionary or phase=="orders" and data[phase].size()>3:return false
		var target:=collected if phase=="claimed" else pending
		for master:String in data[phase]:
			var r:Variant=data[phase][master]
			if master not in HOUSES or not r is Dictionary or not r.get("key") is String or r.key not in HOUSES[master][3]:return false
			if not r.get("own") is bool or not g.market.valid(r.get("id"),serial) or not r.id or int(r.id) in seen:return false
			if not r.own and master not in used:return false
			if phase=="orders" and master in collected and collected[master].id>=r.id:return false
			var data_row:Array=TERMS[r.key]
			if r.get("fee")!=data_row[0]+(0 if r.own else data_row[1]) or r.get("eta")!=data_row[2]:return false
			if not g.market.valid(r.get("quality"),data_row[3]+(9 if data_row[3] else 0)) or r.quality<data_row[3]:return false
			if not r.get("left") is float or not is_finite(r.left) or r.left<0 or r.left>r.eta or (phase=="claimed" and r.left):return false
			if not r.get("materials") is Dictionary or r.materials.size()!=data_row[4].size():return false
			for item:String in data_row[4]:
				if r.materials.get(item)!=data_row[4][item]:return false
			target[master]={"id":int(r.id),"key":r.key,"fee":int(r.fee),"eta":r.eta,"left":r.left,"own":r.own,"materials":data_row[4].duplicate(),"quality":int(r.quality)}
			seen[int(r.id)]=true
	if not data.get("route","") is String:return false
	route=data.get("route","")
	if route and not route in pending:return false
	return not serial or serial in seen

# Paid maintenance is immediate and per physical copy. An old dialog may
# neither repair a replacement nor charge twice for the same missing uses.
const REPAIRS:={"smith":"forge","joiner":"bench","pilot":"bench"}
func mending(g:RefCounted,master:String)->Array[Dictionary]:
	var list:Array[Dictionary]=[]
	if master not in REPAIRS or g.visit or g.contracts.neighbor(g)!=master:return list
	g.cargo.sync(g.inventory,g.workshop.tools)
	for row:Array in g.cargo.cells.values():
		var key:String=row[0]
		if key not in g.Data.TOOLS:continue
		if master=="pilot" and key!="rod":continue
		var t:Dictionary=g.workshop.instance(row)
		if not t or (master=="joiner" and t.grade>1):continue
		var cap:int=g.Crafting.capacity(t)
		var loss:int=cap-t.left
		if loss<=0:continue
		var fee:int=g.Yard.repair_fee(g,REPAIRS[master],t.grade,loss)
		var no:int=t.get("serial",0)
		list.append({"tool":key,"id":no,"left":t.left,"cap":cap,"grade":t.grade,"fee":fee,"row":row,
			"token":"%s-%s-%d-%d-%d"%[master,key,no,loss,fee]})
	return list

func mend(g:RefCounted,master:String,token:String)->String:
	if g.techniques.Card.locked(g):return "Завершите действие"
	for offer:Dictionary in mending(g,master):
		if token!=offer.token:continue
		if g.market.purse<offer.fee:return "Не хватает монет"
		if g.market.stalls[master].funds>100000000-offer.fee:return "Касса заполнена"
		var t:Dictionary=g.workshop.instance(offer.row)
		g.market.purse-=offer.fee
		g.market.stalls[master].funds+=offer.fee
		t.left=offer.cap
		return ""
	return "Этот экземпляр больше не нуждается в ремонте"
