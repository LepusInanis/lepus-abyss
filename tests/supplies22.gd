extends SceneTree
## Independent world clocks, no reload/revisit rerolls or repeated rare sales.
const Market:=preload("res://modules/game/market.gd")

func _initialize()->void:
	var m:=Market.new()
	m.setup("Чайки")
	var arrivals:={}
	for id:String in m.stalls:
		arrivals[m.stalls[id].arrival]=true
		var shop:Dictionary=m.stalls[id]
		if id!="square":assert(shop.items.keys()==m.STORES[id])
		for key:String in shop.items:assert(key in Market.Data.ITEMS or m.base(key) in Market.Data.TOOLS)
	assert(arrivals.size()>=6)
	m.stalls.pilot.items.bait=0
	m.stalls.pilot.funds=12
	m.stalls.pilot.items.moonfish=3
	m.stalls.seller.items.heart_shard=2
	assert(m.stalls.herbalist.items.bait==18 and m.funds("herbalist")==180)
	m.advance(255.5)
	for i in 12:
		var decoded:Dictionary=JSON.parse_string(JSON.stringify(m.encode()))
		var other:=Market.new()
		other.setup("Чайки")
		assert(other.restore(decoded,false,true))
		assert(other.encode()==m.encode())
		m=other
	assert(m.stalls.pilot.items.bait==0 and m.funds("pilot")==12)
	var copy:=Market.new()
	copy.setup("Чайки")
	assert(copy.restore(JSON.parse_string(JSON.stringify(m.encode())),false,true))
	m.advance(220.)
	assert(m.stalls.pilot.items.bait>0 and m.funds("pilot")==180 and m.stalls.pilot.items.moonfish==1)
	var first:Dictionary=m.stalls.smith.items.duplicate()
	m.advance(500.)
	assert(m.stalls.pilot.items.moonfish==0 and m.stalls.seller.items.heart_shard==0)
	for step in 720:copy.advance(1.)
	assert(m.encode()==copy.encode() and m.stalls.smith.items!=first)
	m.advance(480.*60)
	for id:String in m.stalls:
		for key:String in ["moonfish","heart_shard","moonstone","white_hide"]:
			assert(not m.stalls[id].items.get(key,0))
	for bad in [0.,-1.,INF,481.,null]:
		var encoded:Dictionary=JSON.parse_string(JSON.stringify(m.encode()))
		encoded.routes.host["in"]=bad
		assert(not copy.restore(encoded,false,true))
	var prev:Dictionary=JSON.parse_string(JSON.stringify(m.encode()))
	prev.erase("routes")
	assert(not copy.restore(prev,false,true))
	print("Supplies22 · 8 independent ledgers, deterministic totals, rotating specialties, resale drain, 12 reloads and malformed records OK")
	quit()
