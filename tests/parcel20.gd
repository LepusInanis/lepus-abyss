extends SceneTree

const Save := preload("res://modules/core/save_slot.gd")
const Parcel := Save.Journey.Parcel
const Steps := preload("res://tests/production_steps.gd")

func restored(g: Save.Journey) -> Save.Journey:
	var copy := Save.new().decode_text(Save.serialize(g))
	assert(copy)
	return copy

func where(g: Save.Journey, key: String, uid: int=0) -> String:
	g.cargo.sync(g.inventory,g.workshop.tools)
	for addr: String in g.cargo.cells:
		var p := Parcel.packet(g,addr)
		if p.id==key and (not uid or p.serial==uid):
			return addr
	return ""

func full_pack() -> void:
	var g := Save.Journey.new("Свет",3,true)
	g.guide.configure(false)
	g.inventory.wood = 21
	g.cargo.sync(g.inventory,g.workshop.tools)
	const SRC := "bag.field:0"
	for i in range(2,20):
		assert(g.cargo.move(SRC,"bag.field:"+str(i),1)=="")
	assert(g.cargo.cells.size()==20 and g.room("ore",1)!="")
	assert(Parcel.new(g).discard(g,SRC,1)=="" and g.inventory.wood==20)
	g = restored(g)
	assert(g.pickup_near("1")=="" and g.inventory.wood==21)
	assert(g.pickup_near("1")!="" and g.cargo.cells.size()==20)

func _initialize() -> void:
	full_pack()
	var g := Save.Journey.new("Свет",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.inventory.merge({"wood":13,"stone":3,"ingot":1,"board":1,"boots":1,"sword":1},true)
	g.encounter.durability.sword = 13
	g.site.add("chest",Vector2.RIGHT,0)
	g.site.add("forge",Vector2(-1,1),0)
	g.skills.award("craft",6)
	const ID := "chest/0"
	assert(Steps.craft(g,"axe0")=="")
	g.workshop.tools.axe.left = 11
	assert(g.equip("axe"))
	var addr := where(g,"axe")
	assert(Parcel.new(g).exchange(g,ID,addr,"box:0",1)=="")
	assert(not g.workshop.tools and "axe" not in g.hotbar and g.hand=="fists")
	assert(Steps.craft(g,"axe2")=="" and g.workshop.grade("axe")==2)
	assert(g.site.dismantle(0,g.inventory)!="")
	assert(Parcel.new(g).exchange(g,ID,where(g,"boots"),"box:3",1)=="")
	assert(Parcel.new(g).exchange(g,ID,where(g,"wood"),"box:1",4)=="")
	assert(Parcel.new(g).exchange(g,ID,where(g,"wood"),"box:1",2)=="")
	assert(Parcel.new(g).exchange(g,ID,"box:1","box:2",2)=="")
	assert(Parcel.new(g).exchange(g,ID,where(g,"sword"),"box:2",1)=="")
	assert(g.site.parts[0].box["box:2"].left==13)
	g = restored(g)
	assert(Parcel.new(g).exchange(g,ID,"box:2","bag.field:14",1)=="")
	assert(g.encounter.remaining("sword")==13)
	assert(Parcel.new(g).exchange(g,ID,"box:0","bag.field:15",1)=="")
	assert(where(g,"axe",1)=="bag.field:15")
	assert(g.workshop.tools.axe.grade==2 and g.workshop.tools.axe.spares[0].left==11)
	var low := where(g,"axe",1)
	assert(Parcel.new(g).discard(g,low,1)=="")
	assert(not g.workshop.tools.axe.has("spares"))
	g = restored(g)
	assert(g.pickup_near("1")=="" and g.pickup_near("1")!="")
	assert(g.workshop.tools.axe.spares[0].left==11 and g.workshop.tools.axe.serial==2)
	assert(Parcel.new(g).discard(g,where(g,"wood"),1)=="")
	var original: int = g.inventory.wood
	var loot := g.encounter.loot
	loot.drop(g.position,{"wood":3})
	loot.drop(g.position,{"wood":3})
	loot.drop(g.position,{"ore":7})
	loot.drop(g.position,{"meat":1},"corpse","fox")
	loot.drop(g.position+Vector2.RIGHT*6,{"ore":18})
	var rows := g.nearby_rows("3")
	assert(rows.size()==2 and rows.wood.n==7 and rows.ore.n==7)
	assert(g.pickup_near("3","wood",4)=="" and g.inventory.wood==original+4)
	g = restored(g)
	g.cargo.limit = g.cargo.mass(g.inventory,g.workshop.tools)+3*350+2*740
	assert(g.pickup_near("4")!="" and g.inventory.ore==2 and g.inventory.wood==original+7)
	assert(g.stock("5").ore==5 and g.stock("6").meat==1 and not g.stock("7"))
	g.site.add("wall",Vector2(0,-1),0)
	g.encounter.loot.drop(Vector2(0,-1.5),{"ore":3})
	assert(not g.stock("8") and g.nearby_rows("5").ore.n==5)
	# Same XZ, wrong vertical layer. An already open view can never
	# transfer the item after the actor has walked upstairs.
	g.town.walk.room = "tavern"
	g.town.walk.level = 1
	assert(not g.stock("5") and not g.nearby_rows("5") and not g.drop_near())
	assert(not Parcel.chest(g,ID))
	assert(Parcel.new(g).discard(g,where(g,"wood"),1)!="")
	assert(g.pickup_near("5")!="" and g.encounter.loot.sources["5"].items.ore==5)
	g.town.walk.room = ""
	g.town.walk.level = 0
	var bad: Dictionary = JSON.parse_string(Save.serialize(g))
	bad.parts[0][6]["box:0"] = {"id":"axe","n":1,"serial":1,"grade":1,"left":20}
	assert(Save.new().decode_text(JSON.stringify(bad))==null)
	print("PARCEL20_OK · UID, chest, old tool locked away, wear, drops, partial group, wall, denial")
	quit()
