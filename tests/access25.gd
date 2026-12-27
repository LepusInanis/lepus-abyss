extends SceneTree
# Exhaust the real graph via invest, including every alternative route.
# A controlled account, independent of the ungifted expedition recording.
const R:=preload("res://modules/game/progression.gd")
const Clips:=preload("res://modules/ui/footage25.gd").CLIPS

func _initialize()->void:
	var r:=R.new()
	var required:={}
	var alternatives:=0
	var waiting:=R.TREE.keys()
	assert(R.valid_graph(R.TREE) and Clips.size()==waiting.size())
	var count:=0
	var names:={}
	var out:=[]
	for key:String in R.TREE:
		var node:Dictionary=R.TREE[key]
		assert(not r.invest(key))
		assert(Clips.has(key) and Clips[key].size()==3+node.cap)
		assert(not node.effect.strip_edges().is_empty())
		names[node.name]=true
		required[node.track]=required.get(node.track,0)+node.cap
	for track:String in required:
		r.earn(track,r.threshold(required[track],track))
		assert(r.available(track)==required[track])
	for key:String in R.TREE:
		var node:Dictionary=R.TREE[key]
		if node.routes:
			assert(not r.invest(key))
			for route:Array in node.routes:
				for n:String in route:r.ranks[n]=1
				assert(r.routes_met(node))
				assert(r.invest(key))
				alternatives+=1
				r.ranks.clear()
	while waiting:
		var prev:=waiting.size()
		for key:String in waiting.duplicate():
			var node:Dictionary=R.TREE[key]
			if not r.routes_met(node):continue
			for i in node.cap:
				var available:=r.available(node.track)
				assert(r.invest(key) and r.rank(key)==i+1)
				assert(r.available(node.track)==available-1)
				count+=1
				out.append([key,i+1,node.routes,1,node.effect])
			assert(not r.invest(key))
			waiting.erase(key)
		assert(waiting.size()<prev)
	for track:String in required:assert(r.available(track)==0)
	assert(count==541 and required.size()==13)
	var saved:=R.new()
	assert(saved.restore(JSON.parse_string(JSON.stringify(r.encode()))))
	assert(saved.ranks==r.ranks and saved.tracks==r.tracks)
	var args:=OS.get_cmdline_user_args()
	if args:FileAccess.open(args[0],FileAccess.WRITE).store_string(JSON.stringify(out))
	print("ACCESS25 ",R.TREE.size()," nodes ",names.size()," names ",alternatives," paths ",count," ranks and costs · roundtrip OK")
	quit()
