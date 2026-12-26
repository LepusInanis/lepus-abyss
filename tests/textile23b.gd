extends SceneTree
# Isolated touch regression. The workshop film separately drives a new world.
const Bench := preload("res://modules/ui/production.gd")
const Piece := preload("res://modules/game/production.gd")
const Book := preload("res://modules/game/balance.gd")
class Counter extends Control:
	signal command(key:String)
	var count:=0
	func tally(key:String)->void:
		assert(key=="work/act")
		count+=1

func pulse(b:Bench,p:Vector2,key:int,down:bool,move:=false)->void:
	b.textile.input(b,p,key,down,move)

func sew(offset:float,tap:bool)->bool:
	var b:=Bench.new()
	var c:=Counter.new()
	c.command.connect(c.tally)
	b.ui=c
	for id in ["assist","warm","correct","quality","fixes","metric","hint","tip","advice"]:
		var widget:Control=Button.new() if id in ["assist","warm","correct"] else Label.new()
		b.add_child(widget)
		b.set(id,widget)
	b.plan=Piece.new("bag.pouch",Book.RECIPES["bag.pouch"],0,0,0,0)
	b.plan.form.state.prep=1
	for step in ["cut","stitch"]:
		b.current=step
		assert(b.current==b.plan.current() and b.textile.supported(b.plan))
		b.textile.prepare(b)
		var prev:=c.count
		pulse(b,b.origin,1,true)
		pulse(b,b.goal,2,false)
		assert(b.finger==1 and not b.chosen and c.count==prev)
		if tap:
			pulse(b,b.origin,1,false)
			assert(b.chosen and c.count==prev)
			pulse(b,b.goal,1,true)
		else:
			for i in range(1,20):
				var t:=i/20.
				pulse(b,b.textile.path(b,t)+Vector2(0,offset),1,false,true)
		pulse(b,b.goal,1,false)
		pulse(b,b.goal,1,false)
		assert(c.count==prev+1 and b.finger==-9 and not b.chosen)
		assert(b.plan.act(step))
	var salvaged:=b.plan.salvage_fiber()
	print("Textile · ",offset," px · taps ",tap," · ",roundi(100.*b.plan.finish()),"% · recovered ",int(salvaged))
	b.free()
	c.free()
	return salvaged

func _initialize()->void:
	assert(sew(0,false))
	assert(sew(0,true))
	assert(not sew(45,false))
	quit()
