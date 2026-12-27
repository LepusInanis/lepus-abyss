extends Control
## North-up, journal-driven chart. No camera, viewport, world chunks or render
## transaction. Panning cannot generate gameplay resources or award exploration.
const Journey := preload("res://modules/game/journey.gd")
const Land := Journey.Island.Land
const Home := preload("res://modules/world/inn.gd")
const Book := preload("res://modules/game/encyclopedia.gd")
const GOLD := Color("edc98b")
const INK := Color("111722")
const MINT := Color("98f7dd")
const SKY := Color("8ca0c9")
const FOG := Color("242638")
const JOB := Color("e5b9ff")
const MARK := Color("ffc468")
const ROUTE := Color("d8ad80")
var anchors:Array[Vector2]=[]
const PLACES := ["Переправа","Портовый настил","Западный пост","Ворота","Руины маяка"]
var game: Journey
var sample: Journey.Island
var mini := false
var center := Vector2.ZERO
var zoom := 4.0
var text_boxes:Array[Rect2]=[]
var species := ""
var memo := {}
var raster: ImageTexture
var previous := Vector2.INF
var pending := false
var fingers := {}
var pan_mouse := false
var visited := -1
var last_axis := Vector2.ZERO
var last_hero := Vector2.INF
signal picked(id:String)
var objective := {}
var agenda:Dictionary={}
var buttons:Dictionary={}
var selected:=""
var tap:=Vector2.INF
var local_offset:=Vector2.ZERO
var local_scale:=1.

# Full sheet: a snapshot while the world is paused. The minimap only reads
# the current lead. No target advances a stage, marks a visit or rolls stock.
func journal()->void:
	agenda.clear()
	var board:=game.contracts
	for id:String in board.OFFERS:
		if board.state(id)!=board.ACCEPTED:continue
		var goal:=board.target(game,id)
		var info:Array=board.offer(id)
		var row:Dictionary=board.rows[id]
		var ready:=board.ready(game,id)
		var tip:=str(goal.get("label","Нужна своя мастерская"))
		var progress:="К сдаче" if ready else "В пути"
		var note:=str(info[7])
		if id in board.FILES:
			progress+=" · шаг %d/3"%(row.stage+1)
			note=board.summary(game,id)+" · "+note
		elif info[3]:
			var amount:int=row.given+mini(game.inventory.get(info[3],0),row.proof if info[6] else info[4])
			progress+=" · %d/%d"%[mini(info[4],amount),info[4]]
			if not ready:tip=game.Cargo.label(info[3])+" · "+tip
		elif not ready and id=="trail":tip=Book.NAMES[board.QUARRY[board.edition(id)]]+" · "+tip
		agenda[id]={"number":agenda.size()+1,"title":info[2],"tip":tip,"note":note,"progress":progress,
			"goal":goal,"shown":id not in board.muted,"ready":ready,"master":""}
	for order:Dictionary in game.artisans.listing(game):
		var master:String=order.master
		var name_tag:String=board.PEOPLE[master][0]
		var locate:={"label":name_tag,"radius":0.,"at":order.at}
		agenda["make_"+master]={"number":agenda.size()+1,"title":order.name,"tip":"Мастер · "+name_tag,
			"note":"Заказ №%d · "%order.id+("Получите у мастера, освободив место в сумке." if order.ready else "В работе · осталось %d с игрового времени."%order.seconds),
			"progress":"Заказ · "+order.status,"goal":locate,"shown":true,"ready":order.ready,"master":master}
	selected="make_"+game.artisans.route if game.artisans.route else board.tracking

func pick(at:Vector2)->void:
	var best:=24.*24.
	var id:=""
	for key:String in buttons:
		var dist:=at.distance_squared_to(buttons[key])
		if dist<best:
			id=key
			best=dist
	if id:picked.emit(id)

func badges(offset:=Vector2.ZERO,scale_cell:=0.)->void:
	var font:=get_theme_default_font()
	var safe:=Rect2(Vector2(24,44),size-Vector2(48,88))
	var assignments:=[]
	var keys:=agenda.keys()
	if selected in keys:
		keys.erase(selected)
		keys.push_front(selected)
	for id:String in keys:
		var row:Dictionary=agenda[id]
		var goal:Dictionary=row.goal
		if not goal or not row.shown:continue
		var at:=project(goal.at)
		var radius:float=goal.radius*zoom
		if scale_cell:
			var inside:bool=goal.get("dungeon","")==game.depths.active
			at=offset+game.depths.bounds().get_center()*scale_cell if inside else offset
			radius=scale_cell*15. if inside else 0.
		var color:=MARK if row.master else (MINT if row.ready else JOB)
		if radius>0:
			draw_circle(at,radius,Color(color,.115 if selected==id else .045))
			draw_arc(at,radius,0,TAU,80,color,2.4 if selected==id else 1.2,true)
		if not Rect2(Vector2.ZERO,size).has_point(at):continue
		var point:=at.clamp(safe.position,safe.end)
		# Place coincident destinations on non-overlapping rings. The leader
		# still terminates at the actual location, never at the shifted badge.
		for candidate in 180:
			var shell:=1+candidate/12
			var trial:=at+Vector2.UP.rotated((candidate%12)*TAU/12.)*(32.+(shell-1)*42.)
			if not safe.has_point(trial) or trial.distance_squared_to(project(game.position))<900.:continue
			var free_spot:=true
			for box:Rect2 in text_boxes:
				if box.grow(20).has_point(trial):
					free_spot=false
					break
			if not free_spot:continue
			for other:Vector2 in buttons.values():
				if other.distance_squared_to(trial)<44.*44.:
					free_spot=false
					break
			if free_spot:
				point=trial
				break
		buttons[id]=point
		draw_line(at,point,INK,4.,true)
		draw_line(at,point,color,1.5,true)
		if radius==0:draw_circle(at,4.,color)
		assignments.append([point,id,color])
	for item:Array in assignments:
		var pt:Vector2=item[0]
		var id:String=item[1]
		var tint:Color=item[2]
		draw_circle(pt,20.,INK,true,-1,true)
		draw_circle(pt,17.,tint,id==selected,-1. if id==selected else 2.,true)
		draw_string(font,pt+Vector2(-16,6),str(agenda[id].number),HORIZONTAL_ALIGNMENT_CENTER,32,18,INK if selected==id else tint)


func bind(g: Journey, small: bool=false) -> void:
	if game!=g:
		game=g
		var coast:=g.island.land
		anchors=[coast.JUNCTION,coast.TURN,coast.GATE,coast.WEST,coast.RUIN]
		sample=Journey.Island.new(g.island.key,g.island.version,g.island.prepared)
		mini=small
		clip_contents=true
		mouse_filter=MOUSE_FILTER_IGNORE if small else MOUSE_FILTER_STOP
		zoom=2.72 if small else 5.0
		center=game.position
		resized.connect(invalidate)
	var current:=game.contracts.target(game)
	if game.artisans.route:
		current={"at":game.contracts.address(game.artisans.route),"radius":0.,"label":"Заказ · "+str(game.contracts.PEOPLE[game.artisans.route][0])}
	if not small:journal()
	if current!=objective:
		objective=current
		queue_redraw()
	if mini:
		var at:=g.position.snapped(Vector2(6,6))
		if previous!=at:
			previous=at
			center=at
			invalidate()
		elif last_axis!=g.direction or last_hero.distance_squared_to(g.position)>.12:
			queue_redraw()
		last_axis=g.direction
		last_hero=g.position
	if visited!=g.skills.visited.size():
		visited=g.skills.visited.size()
		memo.clear()
		invalidate()

func known(p:Vector2)->bool:
	# A discovered 6 m trace opens its visual neighbourhood. Derive from
	# existing records rather than inventing visits or granting extra XP.
	if game.position.distance_squared_to(p)<24*24:return true
	var sector := Vector2i((p/12).round())
	if not sector in memo:
		if memo.size()>11000:memo.clear()
		memo[sector]=game.skills.surveyed.has(sector)
	return memo[sector]

func found(p:Vector2)->bool:
	if p.distance_squared_to(game.position)<100:return true
	var tile := Vector2i((p/6).round())
	for x in range(tile.x-1,tile.x+2):
		for z in range(tile.y-1,tile.y+2):
			if "%d,%d"%[x,z] in game.skills.visited:return true
	return false

func invalidate()->void:
	pending=true
	queue_redraw()

func project(p:Vector2)->Vector2:
	return size*.5+(p-center)*zoom

func recenter()->void:
	center=game.position
	local_scale=1.
	local_offset=Vector2.ZERO
	zoom=5.0
	invalidate()

func focus_target() -> void:
	if game.depths.active:
		recenter()
		return
	if not objective:return
	# Context matters in unsurveyed terrain. Frame both the traveller and
	# the disclosed site, including the full search envelope when possible.
	var margin:=Vector2.ONE*float(objective.radius)
	var low:=game.position.min(objective.at-margin)
	var high:=game.position.max(objective.at+margin)
	var span:=(high-low).max(Vector2.ONE)
	center=low.lerp(high,.5)
	var fit:=(size-Vector2(155,142))/span
	zoom=clampf(minf(fit.x,fit.y),.52,10.0)
	invalidate()

func zoom_at(factor:float, origin:Vector2)->void:
	var dist:=origin-size*.5
	if game.depths.active:
		var was:=local_scale
		local_scale=clampf(was*factor,.65,4.)
		local_offset=(local_offset-dist)*(local_scale/was)+dist
		move(Vector2.ZERO)
		return
	var old:=zoom
	zoom=clampf(zoom*factor,.52,19)
	move(dist*(zoom/old-1.0))

func move(delta:Vector2)->void:
	if game.depths.active:
		var limit:=size*(.32+.5*(local_scale-.65))
		local_offset=(local_offset+delta).clamp(-limit,limit)
		queue_redraw()
		return
	center=(center-delta/zoom).clamp(Vector2(-1068,-504),Vector2(48,504))
	invalidate()

func _gui_input(event: InputEvent)->void:
	if mini:return
	if event is InputEventScreenTouch:
		if event.pressed:
			fingers[event.index]=event.position
			tap=event.position if fingers.size()==1 else Vector2.INF
		else:
			if fingers.has(event.index) and tap.distance_to(event.position)<9.:pick(event.position)
			tap=Vector2.INF
			fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		if event.index not in fingers:return
		if event.position.distance_to(tap)>9.:tap=Vector2.INF
		var src:Vector2=fingers[event.index]
		fingers[event.index]=event.position
		if fingers.size()==1:
			move(event.position-src)
		elif fingers.size()==2:
			for id:int in fingers:
				if id==event.index:continue
				var fixed:Vector2=fingers[id]
				if fixed.distance_to(src)>10:zoom_at(fixed.distance_to(event.position)/fixed.distance_to(src),fixed)
	elif event is InputEventMouse and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_LEFT:
				if not event.pressed and pan_mouse and tap.distance_to(event.position)<9.:pick(event.position)
				pan_mouse=event.pressed
				tap=event.position if pan_mouse else Vector2.INF
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				zoom_at(1.25 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .8,event.position)
		elif event is InputEventMouseMotion and pan_mouse:
			if event.position.distance_to(tap)>9.:tap=Vector2.INF
			move(event.relative)
	else:return
	accept_event()

func field(p:Vector2)->Color:
	var edge:=Vector2(sin(p.y*.41)+sin(p.y*.23),cos(p.x*.34)+sin(p.x*.14))*1.5
	if not known(p+edge):return FOG
	if game.island.land.PORT.has_point(p):return Color("807065")
	if game.island.land.bridge(p) or game.island.land.road(p)<1.45:return ROUTE
	# One height sample per texel, no rendered map or mutation of the
	# gameplay height cache while zooming out over previously explored land.
	var h:=sample.vertex(Vector2i(p.round()))
	if h<.12:return Color("294f67") if h> -1 else Color("223951")
	if h<.49:return Color("aca47c")
	if h>2.6:return Color("9f9890")
	if h>1.76:return Color("83826c")
	return Color("315547") if game.island.land.region(p)==3 or sample.noise(p/9,21)>.56 else Color("506e57")

func map_sheet()->void:
	var resolution:=Vector2i(58,46) if mini else Vector2i(180,124)
	var img:=Image.create_empty(resolution.x,resolution.y,false,Image.FORMAT_RGBA8)
	var step:=size/(Vector2(resolution)*zoom)
	var start:=center-size/(2*zoom)+step*.5
	for y in resolution.y:
		for x in resolution.x:
			var p:=start+Vector2(x,y)*step
			img.set_pixel(x,y,field(p))
	if raster:raster.update(img)
	else:raster=ImageTexture.create_from_image(img)
	if sample.heights.size()>20000:sample.heights.clear()
	pending=false

func label(at:Vector2,title:String,color:Color)->void:
	var font:=ThemeDB.fallback_font
	var width:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	if not Rect2(Vector2.ZERO,size).has_point(at):return
	for offset:int in [7,-30,32,-55]:
		var box:=Rect2(at+Vector2(-width/2-5,offset),Vector2(width+10,22))
		if not Rect2(Vector2.ZERO,size).encloses(box):continue
		var busy:=false
		for other in text_boxes:
			if box.intersects(other):
				busy=true
				break
		if busy:continue
		text_boxes.append(box.grow(2))
		draw_rect(box,Color("151823df"))
		draw_string(font,box.position+Vector2(5,17),title,HORIZONTAL_ALIGNMENT_LEFT,-1,16,color)
		return

func road(start:Vector2,finish:Vector2)->void:
	var steps:=ceili(start.distance_to(finish)/6.0)
	for n in steps:
		var p:=start.lerp(finish,(n+.5)/steps)
		if not known(p):continue
		var delta:=(finish-start)*.5/steps
		draw_line(project(p-delta),project(p+delta),ROUTE,maxf(2,1.8*zoom))

func town()->void:
	if not known(game.island.land.CITY) and not game.island.land.PORT.grow(9).has_point(game.position):return
	for id:String in game.town.views:
		var view:Dictionary=game.town.views[id]
		var origin:=game.island.land.CITY+Vector2(view.origin.x,view.origin.z)
		if not known(origin) or not found(origin):continue
		var at:=project(origin)
		var half:Vector2=view.floors[0].bounds.size*view.scale*zoom*.5
		draw_set_transform(at,-view.yaw)
		draw_rect(Rect2(-half,half*2),Color("b48768"))
		draw_rect(Rect2(-half,half*2),Color("664639"),false,1.4)
		draw_line(Vector2(-half.x,0),Vector2(half.x,0),GOLD,1.2)
		draw_circle(Vector2(0,half.y),maxf(1.5,zoom*.5),MINT)
		draw_set_transform(Vector2.ZERO)
		if not mini and zoom>5.3 and found(origin):
			label(at+Vector2(0,-22),Home.NAMES[id],Color.WHITE)
	if found(game.island.land.CITY):
		var p:=project(game.island.land.CITY)
		draw_circle(p,maxf(3,zoom*2.2),Color("79c1d3"))
		if not mini and zoom>4:label(p,"Площадь Прилива",Color.WHITE)

func knowledge(kind:String)->Dictionary:
	var result:={"fact":0,"story":0}
	for source:String in game.regions.sightings.get(kind,{}):
		result["story" if source=="rumour" else "fact"]|=int(game.regions.sightings[kind][source])
	return result

func habitats()->void:
	if not species:return
	var data:=knowledge(species)
	# Historical records used nine overlapping observation sectors on the
	# island. Display softly tinted habitat ranges, never active actors.
	for i in 9:
		var fact:=int(data.fact)&(1<<i)
		if not fact and not (int(data.story)&(1<<i)):continue
		var p:=project(Vector2((i%3-1)*28,(floori(float(i)/3)-1)*28))
		var color:=GOLD if fact else SKY
		draw_circle(p,22*zoom,Color(color,.22))
		draw_arc(p,22*zoom,0,TAU,72,color,2,true)
	var span:=Vector2(9,9)
	for y in range(0,ceili(size.y),9):
		for x in range(0,ceili(size.x),9):
			var at:=Vector2(x,y)
			var p:=center+(at-size*.5)/zoom
			if p.x>= -48 or not known(p):continue
			var bit:=1<<game.regions.sector(p)
			if int(data.fact)&bit:draw_rect(Rect2(at,span),Color(GOLD,.34))
			elif int(data.story)&bit:draw_rect(Rect2(at,span),Color(SKY,.35))

# The minimap shares the same world-space hints. Far objectives use a bearing,
# even before the trail is surveyed. No map samples are unmasked for the hint.
func route_marker(at:Vector2,radius:float,title:String) -> void:
	var mid:=size*.5
	var arm:=at-mid
	var safe:=mid-Vector2.ONE*15.0
	var cap:=maxf(absf(arm.x)/maxf(1,safe.x),absf(arm.y)/maxf(1,safe.y))
	if radius>0:
		draw_circle(at,radius,Color(JOB,.16))
		draw_arc(at,radius,0,TAU,80,INK,4,true)
		draw_arc(at,radius,0,TAU,80,JOB,2,true)
		if not mini:label(at+Vector2.UP*radius*.63,"Поиск · "+title,JOB)
	if cap>1.0:
		if radius>0 and arm.length()<radius:return
		var dir:=arm.normalized()
		var tip:=mid+arm/cap
		var arrow:=PackedVector2Array([tip+dir*9,tip-dir*7+dir.orthogonal()*8,tip-dir*4,tip-dir*7-dir.orthogonal()*8,tip+dir*9])
		draw_polyline(arrow,INK,4,true)
		draw_colored_polygon(arrow.slice(0,4),JOB)
		return
	if radius>0:return
	var diamond:=PackedVector2Array([at+Vector2.UP*12,at+Vector2.RIGHT*10,at+Vector2.DOWN*12,at+Vector2.LEFT*10,at+Vector2.UP*12])
	draw_polyline(diamond,INK,6,true)
	draw_polyline(diamond,JOB,3,true)
	if not mini:
		text_boxes.append(Rect2(at-Vector2.ONE*14,Vector2.ONE*28))
		label(at,title,JOB)

func _draw()->void:
	if not game or size.x<1 or size.y<1:return
	var d:=game.depths
	buttons.clear()
	text_boxes.clear()
	if d.active:
		var area:=d.bounds()
		var scale_cell:=minf(size.x/(area.size.x+4),size.y/(area.size.y+6))
		draw_rect(Rect2(Vector2.ZERO,size),INK)
		scale_cell*=local_scale
		var offset:Vector2=size*.5-area.get_center()*scale_cell+local_offset
		for point:Vector2i in d.floor_cells[d.active]:
			if not d.shows(point):continue
			draw_rect(Rect2(offset+Vector2(point)*scale_cell,Vector2.ONE*(scale_cell+.4)),FOG.lightened(.24))
		draw_circle(offset,4,GOLD)
		if not mini:badges(offset,scale_cell)
		elif objective:
			if objective.get("dungeon","")==d.active:
				# Search envelope covers the expedition, never an actor or a chest.
				route_marker(size*.5,scale_cell*15,d.TITLE[d.active])
			else:
				route_marker(offset,0.0,"К выходу")
		draw_circle(offset+(game.position-d.BASE[d.active])*scale_cell,4,MINT)
		if not mini:
			draw_string(get_theme_default_font(),Vector2(18,28),d.TITLE[d.active]+" · "+d.status(d.active),HORIZONTAL_ALIGNMENT_LEFT,-1,17,GOLD)
			draw_string(get_theme_default_font(),Vector2(18,size.y-18),"Золото — выход · мята — герой",HORIZONTAL_ALIGNMENT_LEFT,-1,16,MINT)
		return
	if pending or not raster:map_sheet()
	text_boxes.append(Rect2(size*.5-Vector2.ONE*13,Vector2.ONE*26))
	text_boxes.append(Rect2(project(game.position)-Vector2.ONE*11,Vector2.ONE*22))
	draw_texture_rect(raster,Rect2(Vector2.ZERO,size),false)
	road(Vector2(-39,0),Vector2(-62,0))
	road(game.island.land.JUNCTION,game.island.land.TURN)
	road(Vector2(-63,game.island.land.TURN.y),game.island.land.WEST)
	town()
	if not mini:habitats()
	for key:String in d.known:
		if objective and objective.get("dungeon","")==key and not objective.radius:continue
		var door:=project(game.island.land.doors[key])
		draw_rect(Rect2(door-Vector2.ONE*4,Vector2.ONE*8),MINT)
		if not mini:label(door,d.TITLE[key]+" · "+d.status(key) if d.runs[key].visited else d.TITLE[key],MINT)
	for i in anchors.size():
		var p:Vector2=anchors[i]
		if not found(p):continue
		var at:=project(p)
		draw_circle(at,3 if mini else 6,GOLD)
		if not mini and zoom>2.0:label(at,PLACES[i],GOLD)
	for c:Vector2 in game.island.land.grottos.values():
		var cave:=project(c)
		if not Rect2(Vector2.ZERO,size).has_point(cave) or not found(c):continue
		draw_arc(cave,4 if mini else 6,PI,TAU,8,MINT,2)
		if not mini and zoom>3.:label(cave,"Грот · укрытие",MINT)
	for record:Array in game.island.landmarks.values():
		if objective and not objective.radius and record[1].is_equal_approx(objective.at):continue
		var at:=project(record[1])
		draw_circle(at,4 if mini else 6,MINT)
		if not mini and zoom>5.5:label(at,record[0],MINT)
	for i in game.island.flags.size():
		var point:=project(game.island.flags[i])
		draw_line(point,point+Vector2.UP*14,MARK,2)
		draw_colored_polygon(PackedVector2Array([point+Vector2.UP*15,point+Vector2(10,-12),point+Vector2.UP*8]),MARK)
		if not mini:label(point,str(i+1),MARK)
	if not mini:
		var mid:=size*.5
		draw_arc(mid,8,0,TAU,32,Color.WHITE,1.4,true)
		draw_line(mid+Vector2.UP*13,mid+Vector2.DOWN*13,Color.WHITE,1.2)
		draw_line(mid+Vector2.LEFT*13,mid+Vector2.RIGHT*13,Color.WHITE,1.2)
		var scale_m:=maxi(1,roundi(66/zoom))
		var scale_bar:=Vector2(18,size.y-30)
		draw_line(scale_bar,scale_bar+Vector2.RIGHT*scale_m*zoom,Color.WHITE,3)
		draw_string(ThemeDB.fallback_font,scale_bar+Vector2.UP*6,str(scale_m)+" м",0,-1,16)
	if not mini:badges()
	if objective and (mini or selected not in buttons):route_marker(project(objective.at),objective.radius*zoom,objective.label)
	var here:=project(game.position)
	draw_circle(here,8,INK)
	draw_circle(here,5,MINT)
	draw_line(here,here+game.direction*14,MINT,3,true)
	draw_rect(Rect2(Vector2.ZERO,size),Color("af99bc"),false,2)
	draw_circle(Vector2(18,18),14,INK)
	draw_string(ThemeDB.fallback_font,Vector2(12,24),"С",0,-1,17,Color.WHITE)
