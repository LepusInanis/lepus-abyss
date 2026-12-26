extends SceneTree
## The encounter reel chooses observation points by species. It is not
## the density test. Independent fixed routes in transects23.gd measure proximity.
const J:=preload("res://modules/game/journey.gd")
const Field:=preload("res://modules/world/expedition.gd")
const Book:=preload("res://modules/game/encyclopedia.gd")
const FILM:=[["marmot","crane","tortoise","heron","ray","ibex"],["marten","stagbug","hyena","lynx","moth"]]
var frame:=0
var folder:=""
var restrict_to:=PackedStringArray()
var finished:={}
var tag:=Label.new()

func _initialize()->void:
	run.call_deferred()

func camera(g:J,a:J.Ecology.Creature,scene:Field)->bool:
	for k in 24:
		var theta:=TAU*k/24.
		var dir:=Vector2.RIGHT.rotated(theta)
		var observer:=a.pos+dir*3.1
		if not g.island.clear_at(observer,.54) or not g.island.clear_at(observer-dir*.91,.42):continue
		if absf(g.island.ground(observer)-g.island.ground(a.pos))>1.3:continue
		if not g.site.reachable(observer,a.pos):continue
		var forward:=dir.rotated(PI*.5)
		var blocked:=false
		for id:String in g.island.nearby(a.pos,9):
			var p:Vector2=g.island.objects[id].at-a.pos
			if absf(p.dot(dir))<1.37 and p.dot(forward)>-.4 and p.dot(forward)<6:blocked=true
		if blocked and k<17:continue
		g.position=observer
		g.direction=-dir
		g.town.align(observer)
		g.island.stream_around(observer)
		scene.views[0]=Vector3(-45-rad_to_deg(theta),46,6.)
		return true
	return false

# For dense woods, score sight lines to both the hero and the
# creature. This rotates the view without changing vegetation.
func opening(g:J,key:String,scene:Field)->J.Ecology.Creature:
	var target:J.Ecology.Creature
	var best:=-INF
	for a in g.ecology.animals:
		if a.kind!=key or a.absent or a.retired:continue
		var surroundings:=g.island.nearby(a.pos,10.)
		for k in 24:
			var theta:=TAU*k/24.
			var dir:=Vector2.RIGHT.rotated(theta)
			var observer:=a.pos+dir*2.7
			if not g.island.clear_at(observer,.54) or not g.island.clear_at(observer-dir*.91,.42):continue
			if absf(g.island.ground(observer)-g.island.ground(a.pos))>1.3:continue
			if not g.site.reachable(observer,a.pos):continue
			var forward:=dir.rotated(PI*.5)
			var score:=0.
			for id:String in surroundings:
				if g.island.objects[id].kind!="tree":continue
				var p:Vector2=g.island.objects[id].at-a.pos
				if p.dot(forward)<-.2 or p.dot(forward)>6:continue
				var d:=minf(absf(p.dot(dir)),absf(p.dot(dir)-2.7))
				score-=maxf(0.,2.85-d)
			if key=="moth":
				score+=forward.dot(g.island.land.RUIN.direction_to(a.pos).rotated(-PI*.5))*25.
			if key=="ray":score+=dir.dot(Vector2.UP)*4.
			if score<=best:continue
			target=a
			best=score
			g.position=observer
			g.direction=-dir
			scene.views[0]=Vector3(-45-rad_to_deg(theta),53,5.5)
	g.town.align(g.position)
	g.island.stream_around(g.position)
	return target

func shoot(g:J,key:String,scene:Field)->void:
	var target:J.Ecology.Creature
	for a in g.ecology.animals:
		if a.kind!=key or a.absent or a.retired:continue
		if camera(g,a,scene):
			target=a
			break
	if key in ["tortoise","marten","ray","moth"]:target=opening(g,key,scene)
	if not target:
		print("UNAVAILABLE ",key)
		return
	g.clock=.816 if key in ["lynx","moth"] else (.245 if key in ["stagbug","hyena"] else .46)
	tag.text="%s     /     %s     ·     %02d ч"%[Book.NAMES[key],g.island.key,int(g.clock*24)]
	if restrict_to and not key in restrict_to:
		for i in 12:
			step(g,target,i)
		frame+=12
		return
	scene.update_view(0.,false)
	await RenderingServer.frame_post_draw
	var shown:=0
	var pix:=0
	for i in 12:
		step(g,target,i)
		scene.update_view(.2,i in [1,2,3])
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if target.id in scene.wildlife.actors:
			var actor:=scene.wildlife.actors[target.id]
			var torso:=actor.global_position+Vector3.UP*.38
			if actor.is_visible_in_tree() and scene.camera.is_position_in_frustum(torso):shown+=1
			if i==2:
				var p:=Vector2i(scene.camera.unproject_position(torso)*Vector2(img.get_size())/root.get_visible_rect().size)
				actor.hide()
				await RenderingServer.frame_post_draw
				var other:=root.get_texture().get_image()
				actor.show()
				for x in range(maxi(0,p.x-20),mini(img.get_width(),p.x+21)):
					for y in range(maxi(0,p.y-20),mini(img.get_height(),p.y+21)):
						var d:=img.get_pixel(x,y)-other.get_pixel(x,y)
						if absf(d.r)+absf(d.g)+absf(d.b)>.31:pix+=1
		assert(img.save_jpg(folder.path_join("a%04d.jpg"%frame),.94)==OK)
		frame+=1
	print("ENCOUNTER ",g.island.key," ",key," ",shown,"/12 ",pix," px · ",frame)
	finished[key]=shown

func step(g:J,target:J.Ecology.Creature,i:int)->void:
	for j in 4:
		var dir:=g.position.direction_to(target.pos)
		if i in [1,2,3] and g.position.distance_to(target.pos)>1.9:g.walk(dir.rotated(PI/4)*.5,.05)
		g.advance_time(.05,i in [1,2,3])

func run()->void:
	folder=OS.get_cmdline_user_args()[0]
	restrict_to=OS.get_cmdline_user_args().slice(1)
	var overlay:=CanvasLayer.new()
	root.add_child(overlay)
	overlay.add_child(tag)
	tag.position=Vector2(30,26)
	tag.add_theme_font_size_override("font_size",27)
	tag.add_theme_constant_override("outline_size",6)
	tag.add_theme_color_override("font_outline_color",Color("15222e"))
	for i in 2:
		var g:=J.new(["0","7"][i],6,true)
		g.guide.configure(false)
		g.ecology.open_frontier()
		g.encounter.mode=2
		g.vitals.mode=0
		var scene:=Field.new()
		root.add_child(scene)
		scene.provider=CLFieldProvider.new()
		scene.weather_mode=1
		scene.style_mode=2
		scene.setup(g,1,1)
		for key:String in FILM[i]:await shoot(g,key,scene)
		scene.free()
		await process_frame
	print("WILD ",finished)
	quit(0 if finished.size()==(restrict_to.size() if restrict_to else 11) else 2)
