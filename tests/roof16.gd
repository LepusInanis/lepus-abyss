extends SceneTree
const Site=preload("res://modules/game/settlement.gd")
func _initialize() -> void:
	var island:=Site.Island.new("Посвящение",3,true)
	var site:=Site.new()
	var bag:={"wood":100,"stone":100}
	var hero:=Vector2(0,0.77)
	# Empty clearing fixture. No walls below any internal section.
	for x in range(-2,3,2):
		for z in range(-2,3,2):
			site.add("base",Vector2(x,z),0)
	assert(site.problem(island,hero,"roof",Vector2.ZERO,0)!="")
	for axis: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		for n in range(-2,3,2):
			site.add("wall",axis*3+axis.orthogonal()*n,int(axis.x!=0))
	for x in range(-2,3,2):
		for z in range(-2,3,2):
			assert(not site.place(island,hero,bag,"roof",Vector2(x,z),int(x!=0)))
	var reload:=Site.new()
	var rows: Array=JSON.parse_string(JSON.stringify(site.encode()))
	rows.reverse()
	assert(reload.restore(rows,island,hero))
	assert(reload.supported())
	var span:=Site.new()
	span.add("wall",Vector2.LEFT,1)
	for i in 5:
		span.add("floor",Vector2.RIGHT*i*2,0)
		if i<4: span.add("roof",Vector2.RIGHT*i*2,0)
	assert(span.supported() and not span.supported(Vector2(8,0)))
	assert(span.dismantle(0,bag)!="" and span.dismantle(4,bag)!="")
	span.add("post",Vector2(6,0),0)
	assert(span.supported(Vector2(8,0)))
	span.add("roof",Vector2(8,0),0)
	assert(not span.dismantle(0,bag))
	assert(span.dismantle(span.parts.size()-2,bag)!="")
	print("Roof 3x3, reversed load, span, second support and demolition OK")
	quit()
