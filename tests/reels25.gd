extends "res://tests/promenade23.gd"
const Player:=preload("res://modules/ui/reel25.gd")
const EXAMPLES:=["watch","night_line","hammer","sawyer","mason","bargain","opening","timber","sprout","stewpot","carve","wind","catalyst"]
var opens:=[]
var missing:=[]
var pairs:=0
var peak:=0
var first_kib:=0
var graph_pos:Vector2
var zoom:float
func rss()->int:
	if not FileAccess.file_exists("/proc/self/status"):return 0
	var f:=FileAccess.open("/proc/self/status",FileAccess.READ)
	while not f.eof_reached():
		var s:=f.get_line()
		if s.begins_with("VmRSS:"):return s.to_int()
	return 0
func choose(k:String)->void:
	var ui:=app.ui
	var path:String=Player.R.TREE[k].track
	if ui.path_id!=path or ui.page!="talents":ui.focus_path(g,path)
	ui.graph.select(ui.graph.ids.find(k))
	if ui.talent_id!=k:ui.talent_detail(g,ui.graph.ids.find(k),"")
	assert(ui.talent_id==k)
	graph_pos=ui.graph.offset
	zoom=ui.graph.zoom

func begin()->Player:
	var now:=Time.get_ticks_usec()
	var button:Button=app.ui.talent_pane.get_node("Compare")
	button.pressed.emit()
	opens.append(Time.get_ticks_usec()-now)
	assert(app.ui.watching())
	var reel:=app.ui.player25
	assert(reel.id==app.ui.talent_id and reel.textures.size()<=3)
	for name_id:String in reel.textures:assert(reel.textures[name_id],name_id)
	return reel

func close()->void:
	app.back()
	assert(not app.ui.watching() and app.ui.panel.visible)
	assert(zoom==app.ui.graph.zoom and graph_pos==app.ui.graph.offset)

func run()->void:
	VDQuality.simulate_mobile=true
	var args:=OS.get_cmdline_user_args()
	if args and args[0]!="-":
		directory=args[0]
		DirAccess.make_dir_recursive_absolute(directory)
	app.slot=Main.SaveSlot.new("user://reels25.json")
	root.add_child(app)
	app.set_physics_process(false)
	g=Main.Journey.new("Парус",7,true)
	g.guide.configure(false)
	g.encounter.mode=2
	assert(g.origin.begin(g,"haven"))
	assert(app.slot.write(g)==OK)
	g=app.slot.read_game()
	app.start(g)
	app.command("break/open")
	app.command("hero/tracks")
	app.command("tree_for/nature")
	assert(app.ui.page=="talents")
	await process_frame
	await process_frame
	var start:=Main.SaveSlot.serialize(g)
	var active:=get_node_count()
	var render:=DisplayServer.get_name()!="headless"
	first_kib=rss()
	var sweep:="full" in args
	if sweep:
		# Suppress redraws of the paused world only. Render the real UI every step.
		root.disable_3d=true
	var records:=[]
	var ids:=EXAMPLES if directory else Player.R.TREE.keys()
	for k:String in ids:
		choose(k)
		if directory:
			for i in 7:await record()
		var reel:=begin()
		if directory:
			for i in 47:await record()
			print("MOVIE ",k," ",frames)
		else:
			var node:Dictionary=Player.R.TREE[k]
			assert(reel.cue.size()==node.cap+3)
			for rank in range(1,node.cap+1):
				reel.adjacent=false
				reel.set_rank(rank)
				assert(reel.left_rank()==0 and reel.cue[2]!=reel.cue[rank+2])
				if render:
					var pixels:PackedByteArray
					var old:=reel.frame_serial
					var steps:=24 if sweep else 2
					reel.paused=true
					for i in steps:
						var at:float=float(i)/steps if sweep else [.19,.76][i]
						reel.elapsed=at*reel.DURATION
						reel.queue_redraw()
						await RenderingServer.frame_post_draw
						if sweep and i not in [5,18]:continue
						var img:=root.get_texture().get_image()
						img.resize(96,54,Image.INTERPOLATE_BILINEAR)
						if pixels==img.get_data():missing.append(k)
						pixels=img.get_data()
					assert(reel.frame_serial>=old+steps)
				else:await process_frame
				if rank>1:
					reel.control("step")
					assert(reel.left_rank()==rank-1)
				records.append([k,rank,node.track,node.name,node.type,node.effect,reel.cue[0],reel.cue[1],reel.cue[2],reel.cue[2+rank],reel.actor,reel.other])
				pairs+=1
				peak=maxi(peak,rss())
		close()
		if pairs%40==0 and not directory:print("PAIRS ",pairs," ",k," ",peak)
	if not directory:
		assert(pairs==541 and ids.size()==Player.DATA.size())
		for i in 110:
			choose("watch" if i<10 else ids[(i*31)%ids.size()])
			var player:=begin()
			if i<10:
				app.command("reel/pause")
				var stamp:=player.elapsed
				if i==0:
					player.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
					assert(player.suspended)
					player.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
					assert(not player.suspended)
				await process_frame
				assert(player.elapsed==stamp)
				app.command("reel/again")
				assert(not player.elapsed and not player.paused)
			close()
			if i%10==0:await process_frame
		await process_frame
		await process_frame
		for n in root.find_children("*","Control",true,false):assert(not n is Player)
		if args.size()>1:FileAccess.open(args[1],FileAccess.WRITE).store_string(JSON.stringify(records))
		opens.sort()
		print("REELS ",[render,pairs,opens.size(),opens[opens.size()/2],opens[floori(opens.size()*.95)],opens.back(),active,get_node_count(),first_kib,peak,rss(),missing])
	assert(Main.SaveSlot.serialize(g)==start)
	print("REELS DONE ",pairs," unchanged ",missing.is_empty())
	app.free()
	await create_timer(.2).timeout
	quit(int(not missing.is_empty()))
