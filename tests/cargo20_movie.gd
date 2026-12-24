extends SceneTree
## A workshop owner's inventory. Only fixture setup precedes the first frame.
## The test uses real addresses and commands, including a physical chest.
const Main:=preload("res://main.gd")
const Craft:=preload("res://modules/game/crafting.gd")
var app:=Main.new()
var folder:=""
var n:=0

func _initialize()->void:
	run.call_deferred()

func record(count:int)->void:
	for i in count:
		if app.screen=="play":app.scene.update_view(.1,false)
		await process_frame
		if folder:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("b%04d.jpg"%n),.92)==OK)
		n+=1

func act(key:String,count:int=8)->void:
	app.command(key)
	await record(count)

func cell(id:String,level:int=-1)->String:
	var g:=app.game
	for addr:String in g.cargo.cells:
		var stack:Array=g.cargo.cells[addr]
		if stack[0]==id and (level<0 or g.workshop.instance(stack).grade==level):
			return "cell/"+addr
	assert(false,id)
	return ""

func run()->void:
	if DisplayServer.get_name()!="headless":folder=OS.get_cmdline_user_args()[0]
	app.slot=Main.SaveSlot.new("user://cargo20.json")
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.views[0]=Vector3(-10,34,6.4)
	var g:=Main.Journey.new("Три топора",4,true)
	assert(g.origin.begin(g,"wayfarer"))
	g.guide.configure(false)
	assert(not g.site.problem(g.island,g.position,"chest",Vector2.DOWN,0))
	g.site.add("chest",Vector2.DOWN,0)
	g.inventory.merge({"wood":8,"stone":3,"boots":1,"ore":1,"berry":3,"radish":4,"board":2,"handle":1},true)
	for i in 3:
		Craft.make_tool(g.workshop.tools,g.workshop.recipes["axe"+str(i)],i+1)
		g.workshop.counter=i+1
	g.workshop.tools.axe.spares.front().left=13
	g.encounter.loot.drop(Vector2(1,0),{"wood":2,"stone":1})
	g.offer_slot("axe")
	app.start(g)
	await record(10)
	await act("pack")
	await act(cell("wood"))
	await act("split/half")
	await act("discard",10)
	assert(g.inventory.wood==4)
	await act("resume")
	app.open_loot("chest/0")
	await record(8)
	await act(cell("wood"))
	await act("cell/box:3")
	assert(not g.inventory.wood)
	await act("cell/box:3")
	await act("cell/bag.field:17")
	assert(g.inventory.wood==4)
	await act("resume")
	app.open_loot(g.drop_near())
	assert(app.screen=="loot" and g.nearby_rows(app.ui.loot_id).wood.n==6)
	await record(10)
	await act("take/all")
	assert(g.inventory.wood==10 and g.inventory.stone==4)
	if app.screen!="play":await act("resume",4)
	for i in 3:
		await act("pack",3)
		await act(cell("axe",i),10)
		await act("quick_equip",10)
		assert(g.workshop.tools.axe.grade==i and g.hand=="axe")
		await act("break/open",11)
		await act("resume",3)
	assert(app.slot.write(g)==OK)
	var copy:=app.slot.read_game()
	assert(copy and not app.slot.recovered and copy.workshop.tools==g.workshop.tools)
	print("Cargo20 OK ",n," · chest, stacked ground, axes I/II/III reload")
	app.queue_free()
	await process_frame
	quit()
