extends SceneTree
const Save := preload("res://modules/core/save_slot.gd")
const Steps := preload("res://tests/production_steps.gd")
const Origin := preload("res://modules/game/origin.gd")

func _initialize() -> void:
	var count:=0
	var cases := OS.get_cmdline_user_args()
	for key:String in Origin.CARDS:
		if "coast" in cases and key in ["haven","apprentice"]:continue
		var g:=Save.Journey.new("Завет",Save.Journey.Island.VERSION,key=="wayfarer")
		g.guide.configure(true)
		assert(g.origin.begin(g,key),key)
		assert(not g.origin.begin(g,key))
		var bare:=key in ["haven","lost"]
		assert(g.cargo.slots().size()==(4 if bare else 20))
		assert(g.island.clear_at(g.position,g.RADIUS))
		if bare:
			assert(g.cargo.mass(g.inventory,g.workshop.tools)==0 and not g.cargo.worn and not g.market.purse)
			g.inventory.wood=2
			g.cargo.sync(g.inventory,g.workshop.tools)
			assert(not g.cargo.move("hands:0","hands:1",1))
		if key=="apprentice":
			assert(g.workshop.tools.axe.left==40)
			g.market.purse=1
			g.workshop.tools.axe.left=15
		var slot:=Save.new("user://origin-"+key+".json")
		assert(slot.write(g)==OK)
		var restored:=slot.read_game()
		assert(restored!=null and not slot.recovered,key)
		assert(restored.cargo.cells==g.cargo.cells and restored.cargo.worn==g.cargo.worn)
		assert(restored.origin.spawn==g.position and restored.position==g.position and restored.origin.id==key)
		assert(restored.inventory==g.inventory and restored.workshop.tools==g.workshop.tools)
		assert(restored.market.purse==g.market.purse and restored.guide.step==g.guide.step)
		assert(not restored.origin.begin(restored,"apprentice"))
		print(key," ",g.position," ",g.inventory," ",g.guide.step)
		count+=1
	var options:={}
	for i in 10:
		var g:=Save.Journey.new("Шторм"+str(i))
		var p:=g.origin.road(g)
		assert(p==g.origin.road(g) and g.island.clear_at(p,g.RADIUS))
		assert(g.origin.begin(g,"lost") and g.position==p)
		var x:=clampf(roundf((p.x+68.)/7.),-2.,0.)*7.-68.
		for step in 100:
			if absf(g.position.x-x)<.09:break
			var aim:=Vector2(x,1.25*sin((x+96)*.16))-g.position
			g.walk(aim.normalized().rotated(PI/4),minf(.05,aim.length()/3.7))
		var id:=g.gather()
		assert(id and g.inventory.wood==1,str(p))
		assert(not Steps.craft(g,"axe0") and g.workshop.tools.axe.left>0)
		var again:=Save.new().decode_text(Save.serialize(g))
		assert(again and id in again.removed and not again.island.objects.has(id))
		options[p]=true
	assert(options.size()>=4)
	print("ORIGIN_OK ",count," • independent road positions ",options.size())
	quit()
