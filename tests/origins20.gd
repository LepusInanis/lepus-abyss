extends SceneTree
const Save := preload("res://modules/core/save_slot.gd")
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
		print(key," ",g.position," ",g.inventory," ",g.guide.step)
		count+=1
	var options:={}
	for i in 10:
		var g:=Save.Journey.new("Шторм"+str(i))
		var p:=g.origin.road(g)
		assert(p==g.origin.road(g) and g.island.clear_at(p,g.RADIUS))
		options[p]=true
	assert(options.size()>=4)
	print("ORIGIN_OK ",count," • independent road positions ",options.size())
	quit()
