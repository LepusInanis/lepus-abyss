extends SceneTree
# Every pre-acceptance brief, including offers withheld by reputation.
const Main:=preload("res://main.gd")
func _initialize()->void:run.call_deferred()

func run()->void:
	var app:=Main.new()
	root.add_child(app)
	var g:=Main.Journey.new("Прилив",6)
	g.guide.configure(false)
	g.encounter.mode=1
	app.start(g)
	var board:=g.contracts
	g.skills.rpg.standing.harbour=4
	g.depths.known.tide=true
	var total:=0
	var longest:=0
	for key:String in board.OFFERS:
		app.ui.commissions(g,board.OFFERS[key][0],"",key)
		var found:=false
		for title:Label in app.ui.frame.find_children("*","Label",true,false):
			if title.text!=board.offer(key)[7]:continue
			found=true
			var lines:=title.get_line_count()
			longest=maxi(longest,lines)
			assert(lines<=title.get_visible_line_count(),key)
		assert(found,key)
		total+=1
	print("Brief23 · ",total," offers · ",longest," lines maximum")
	app.free()
	quit()
