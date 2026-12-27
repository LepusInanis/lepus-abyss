extends RefCounted
## Original orthographic cutaway of a bench. All dimensions are in logical
## canvas units. No second viewport, light, texture import or physics world.
const IRON := Color("838699")
const SILVER := Color("c7d0df")
const OAK := Color("ca8656")
const HONEY := Color("f3c47c")
const DARK := Color("261d25")
const MINT := Color("9ef5d3")
const LILAC := Color("caabff")
const COPPER := Color("dc8557")
var board: Control
var piece: RefCounted
var op: String
var metal: Color

func rect(x: float,y: float,w: float,h: float,tint: Color) -> void:
	board.draw_rect(Rect2(x,y,w,h),tint)

func line(x: float,y: float,u: float,v: float,tint: Color,width: float=2) -> void:
	board.draw_line(Vector2(x,y),Vector2(u,v),tint,width,true)

func disc(p: Vector2,r: float,tint: Color) -> void:
	board.draw_circle(p,r,tint,true,-1,true)

func poly(points: Array,tint: Color) -> void:
	board.draw_colored_polygon(PackedVector2Array(points),tint)

func plank(x: float,y: float,w: float,h: float,tint: Color) -> void:
	rect(x+2,y+5,w,h,DARK)
	rect(x,y,w,h,tint)
	rect(x,y+h-6,w,6,tint.darkened(0.4))
	rect(x,y,w,2,tint.lightened(0.32))
	for i in 5:
		var px := x+w*fposmod(i*0.73,0.56)
		var py := y+5+(h-12)*i/5
		line(px,py,px+w*0.34,py+2,tint.darkened(0.2),1)

func ingot(p: Vector2,w: float,tint: Color) -> void:
	board.draw_set_transform(p)
	poly([Vector2(-w,-11),Vector2(w,-11),Vector2(w+6,7),Vector2(w-2,15),Vector2(-w-7,15),Vector2(-w-6,4)],tint.darkened(0.28))
	rect(-w-5,5,2*w,10,tint.darkened(0.15))
	poly([Vector2(-w,-11),Vector2(w,-11),Vector2(w-7,5),Vector2(-w-6,5)],tint)
	line(-w,-10,w-4,-10,tint.lightened(0.45),2)
	board.draw_set_transform(Vector2.ZERO)

func stone(p: Vector2,size: float,tint: Color) -> void:
	board.draw_set_transform(p,0,Vector2.ONE*size)
	poly([Vector2(-16,8),Vector2(-11,-9),Vector2(4,-15),Vector2(16,-6),Vector2(12,12),Vector2(-8,14)],tint.darkened(0.3))
	poly([Vector2(-16,8),Vector2(-11,-9),Vector2(4,-15),Vector2(2,4)],tint)
	poly([Vector2(2,4),Vector2(4,-15),Vector2(16,-6),Vector2(12,12)],tint.lightened(0.18))
	board.draw_set_transform(Vector2.ZERO)

func fire(p: Vector2) -> void:
	var push:float=board.motion.blower(board) if piece.station!="fire" else .25
	disc(p,49+push*20,Color("ff772333"))
	disc(p,33+push*15,Color("ff902544"))
	for i in 16:
		var offset := sin(6.2*board.beat+i)
		var pos := p+Vector2(i*5-38,offset*5)
		disc(pos,7,Color("da4125"))
		line(pos.x,pos.y,pos.x+offset*4,pos.y-(offset+1.4)*(14+push*14),Color("fb872e"),5+push*3)
		disc(pos,3,Color("ffdf7a"))
	for i in 7:
		var phase := fposmod(board.beat+0.2*i,1)
		disc(p+Vector2(20*sin(i+phase*2),-phase*74),2*(1-phase),HONEY)

func ring(p: Vector2) -> void:
	board.draw_arc(p,29,0,TAU,32,COPPER.darkened(0.38),12,true)
	board.draw_arc(p+Vector2.UP*4,29,0,TAU,32,COPPER,9,true)
	board.draw_arc(p+Vector2.UP*7,29,3.5,6,24,HONEY,2,true)

func done(id: String) -> bool:
	var i: int = piece.steps.find(id)
	return i>=0 and piece.index>i

func hearth() -> void:
	disc(Vector2(130,141),115,Color("231c23"))
	for i in 14:
		var a := i*TAU/14
		board.draw_set_transform(Vector2(131,132)+Vector2.RIGHT.rotated(a)*84,a)
		rect(-14,-18,33,37,Color("655059").darkened((i%3)*0.09))
		line(17,-17,17,17,Color("977967"))
	board.draw_set_transform(Vector2.ZERO)
	if done("fuel"):
		fire(Vector2(132,183))
	else:
		plank(32,284,80,20,OAK)
		plank(42,303,83,18,HONEY)
	if piece.station=="forge":
		if not done("move"):
			ingot(Vector2(130,114),48,metal)
		return
	if not done("pour") and not (op=="pour" and board.held and board.detail.gauge>.02):
		disc(Vector2(130,117),50,Color("785856"))
		disc(Vector2(130,113),40,DARK)
		if done("batch") or (done("load") and not "batch" in piece.steps):
			disc(Vector2(130,112),37,metal)
	if not done("load") or op in ["wash","batch"]:
		var pt: Vector2 = board.origin
		if op!="load":
			disc(pt,55,Color("644d47"))
			disc(pt,49,Color("557783"))
		if "copper" in piece.paid:
			ingot(pt,28,COPPER)
		else:
			for i in 5:
				stone(pt+Vector2(cos(i*2),sin(i*2))*17,1.05,metal.darkened(fposmod(i*0.31,0.42)))
		if op=="load":
			plank(32,284,80,20,OAK)

func cast_surface() -> void:
	var casting : bool = board.recipe in ["copper_ring","sm_cast"]
	rect(392,157,172,108,DARK)
	rect(392,151,172,108,Color("b59270"))
	rect(402,161,152,88,Color("483638"))
	for x: int in [410,546]:
		for y: int in [169,241]:
			disc(Vector2(x,y),3,HONEY)
	if casting:
		for i in 2:
			var p := Vector2(442+i*69,206)
			board.draw_arc(p,26,0,TAU,32,DARK,11,true)
			if done("pour"):
				ring(p)
	else:
		rect(419,189,120,35,DARK)
		if done("pour"):
			ingot(Vector2(480,204),51,metal)
	if op=="cool":
		var a : float = board.flash*0.72
		board.draw_set_transform(Vector2(406,120),a)
		disc(Vector2.ZERO,37,Color("938483"))
		disc(Vector2.ZERO,26,metal)
		board.draw_set_transform(Vector2.ZERO)
		if a>0:
			line(429,129,479,201,metal,9)
		disc(Vector2(573,79),23,Color("7495b4"))
	if op=="mold":
		for i in 6:
			disc(Vector2(432+i*19,174-42*fposmod(board.beat+i*0.2,1)),9,Color("fefaff20"))

func anvil() -> void:
	disc(Vector2(410,201),139,Color("251e23"))
	disc(Vector2(410,195),134,Color("79523e"))
	disc(Vector2(410,195),127,Color("533d34"))
	rect(352,122,118,136,Color("45414a"))
	rect(323,244,177,25,Color("302f39"))
	rect(323,236,177,17,IRON.darkened(0.25))
	poly([Vector2(285,162),Vector2(349,131),Vector2(519,131),Vector2(519,228),Vector2(351,228),Vector2(294,197)],Color("393746"))
	poly([Vector2(285,162),Vector2(349,131),Vector2(519,131),Vector2(519,207),Vector2(351,207),Vector2(292,185)],IRON.darkened(0.18))
	line(349,132,517,132,SILVER)
	line(354,206,518,206,IRON)
	disc(Vector2(578,289),45,Color("393039"))
	disc(Vector2(578,285),42,Color("627c8a"))
	disc(Vector2(578,284),37,Color("375367"))
	board.draw_arc(Vector2(578,284),25,2.7,4,14,SILVER,2,true)
	disc(Vector2(549,74),31,Color("5b5e6b"))
	disc(Vector2(549,70),29,IRON)
	disc(Vector2(549,70),6,DARK)
	if done("move"):
		var moving:bool=op=="quench" and board.held or board.motion.previous=="quench" and board.motion.step_age<.43
		if not moving:
			if board.motion.previous=="flip" and board.motion.step_age<.31:
				var sy:=maxf(.08,absf(cos(PI*board.motion.step_age/.31)))
				board.draw_set_transform(Vector2(0,180*(1.-sy)),0,Vector2(1,sy))
			board.jig.billet(board,metal)
			board.draw_set_transform(Vector2.ZERO)
		if op=="join" and not piece.armor_job():plank(266,167,99,21,OAK)
		board.motion.quench(board)

func timber() -> void:
	plank(120,106,406,150,Color("876048"))
	for x: int in [143,498]:
		rect(x,109,13,141,IRON.darkened(0.25))
		for y: int in [123,234]:
			disc(Vector2(x+6,y),5,IRON)
			line(x+4,y,x+8,y,DARK)
	var tint := Color("ebbf7e") if "ash" in piece.paid else OAK
	if op=="clamp":
		plank(41,235,158,42,tint)
	elif "cut" in piece.steps:
		poly([Vector2(212,125),Vector2(390,117),Vector2(448,145),Vector2(402,229),Vector2(212,210)],Color("ab7242"))
		if piece.form.state.prep:
			poly([Vector2(222,138),Vector2(390,128),Vector2(435,151),Vector2(393,217),Vector2(222,199)],Color("b98254"))
			line(227,143,396,212,HONEY,2)
			line(228,151,384,213,HONEY,2)
		if done("cut"):
			for i in 11:
				line(226+16*i,162,230+16*i,179,HONEY)
				if piece.form.state.joint:line(230+16*i,162,226+16*i,179,HONEY)
	else:
		var slim := done("haft") or done("staff") or done("seat")
		if not "seat" in piece.steps or done("seat"):
			if done("split"):
				for i in 2:
					plank(197,143+i*35,237,29,tint)
			else:
				plank(192,164 if slim else 150,233,26 if slim else 56,tint)
			if done("mark"):
				for i in 6:
					line(408,152+i*8,408,156+i*8,DARK)
			if slim or done("split"):
				for i in 12:
					var p := Vector2(180+25*i,260+13*sin(i*8))
					line(p.x,p.y,p.x+i,p.y-5,HONEY)
		if done("knap"):
			stone(Vector2(422,182),2.4,IRON)
			line(392,174,431,150,SILVER,4)
		elif done("carve"):
			plank(390,131,60,83,tint.darkened(0.19))
		elif op=="knap":
			stone(Vector2(422,182),2.7,IRON.darkened(0.26))
		if "copper_ring" in piece.paid:
			ring(Vector2(398,183))
		if "moonstone" in piece.paid:
			stone(Vector2(492,178),1,Color("8dbdec"))

func cooking() -> void:
	plank(64,152,256,149,Color("ab7b51"))
	var p := Vector2(461,123) if "pot" in piece.steps and not done("simmer") else Vector2(462,215)
	if not done("pot"):
		if "meat" in piece.paid:
			disc(Vector2(227,222),35,Color("c36953"))
		elif "radish" in piece.paid or "berry" in piece.paid:
			for i in 4:
				disc(Vector2(188+19*i,225+sin(i)*10),16,Color("a43551"))
		else:
			var p_color := Color("87aabc")
			poly([Vector2(191,220),Vector2(155,196),Vector2(155,244)],p_color)
			board.draw_set_transform(Vector2(223,220),0,Vector2(1.4,0.7))
			disc(Vector2.ZERO,32,p_color)
			disc(Vector2(17,-8),5,DARK)
			board.draw_set_transform(Vector2.ZERO)
		if done("slice"):
			for i in 3:
				line(208+i*14,191,208+i*14,245,DARK,4)
	if piece.station=="fire":
		fire(Vector2(463,264))
	disc(p,81,DARK)
	disc(p,73,Color("777283"))
	disc(p,67,Color("443a42"))
	if done("pot"):
		disc(p,63,Color("c49045"))
		for i in 14:
			var q := p+Vector2(cos(i),sin(i))*fposmod(i*23,53)
			disc(q,5,HONEY if i%2 else OAK)
			if done("simmer"):
				disc(q+Vector2.UP*55*fposmod(board.beat+0.31*i,1),6,Color("ffffff55"))

func tool(p: Vector2) -> void:
	board.draw_set_transform(p,0.38)
	match op:
		"quench":
			pass
		"load","wash","batch","pour","cool","slice","simmer","seat","clamp","claim":
			if op in ["slice","seat"]:
				plank(-53,-9,104,19,OAK)
				if op=="slice":
					rect(-56,-8,58,22,SILVER)
			elif board.held:
				disc(Vector2.ZERO,21,metal if op in ["batch","pour","cool","load"] else HONEY)
		"strike","knap","split":
			rect(-5,-7,11,90,OAK)
			rect(-30,-15,62,27,IRON)
			rect(-30,-15,62,6,SILVER)
		"carve","haft","staff","cut","saw","mark","fit":
			rect(-40,-7,73,18,SILVER)
			rect(-41,-6,29,18,OAK)
			if op=="saw":
				for i in 6:
					line(-9+i*7,9,-6+i*7,16,IRON,4)
		"heat":
			board.motion.bellows(board,p,.86,Vector2(130,172))
		"bind","wind","join","twist","stitch":
			for i in 4:
				board.draw_arc(Vector2(i*3,0),20,0,TAU,28,HONEY.darkened(i*0.08),4,true)
		"fuel":
			plank(-33,-10,74,18,HONEY)
		_:
			if board.held:
				rect(-29,-7,58,15,metal)
	board.draw_set_transform(Vector2.ZERO)

func paint() -> void:
	piece = board.plan
	op = board.current
	var tint := COPPER if board.recipe in ["copper","copper_ring","sm_cast"] else IRON
	var ratio:float=piece.heat/piece.ideal
	metal = tint.lerp(Color("ce4234"),smoothstep(.15,.80,ratio))
	metal = metal.lerp(Color("ffd464"),smoothstep(.75,1.,ratio)).lerp(Color("fff3c1"),smoothstep(1.,1.16,ratio))
	rect(0,0,660,350,DARK)
	for i in 7:
		plank(0,i*50,660,49,Color("513836").darkened(0.08*(i%3)))
	if piece.station in ["furnace","forge"]:
		hearth()
		if piece.station=="furnace":
			cast_surface()
		else:
			anvil()
	elif piece.station=="fire" or op in ["slice","mix"]:
		cooking()
	else:
		timber()
	if piece.serial and piece.marks.min()<0.92:
		line(369,174,382,172,DARK,3)
		line(382,172,378,180,DARK,3)
		line(378,180,393,189,DARK,3)
	if op=="serve":board.motion.ladle(board)
	elif op=="slice" and board.held:pass
	elif not board.detail.active() or op=="heat":
		tool(board.cursor if board.held and board.from_tool else board.origin)
	board.motion.chopping(board)
	board.motion.stone_chips(board)
	if piece.hot_step():
		rect(192,317,276,18,DARK)
		rect(198,322,264,8,Color("9a6146"))
		rect(369,322,93,8,Color("cb864d"))
		rect(400,322,34,8,HONEY)
		var x : float = 198+220.0*float(piece.heat)/piece.ideal
		line(x,316,x,336,Color.WHITE,4)
		board.motion.bellows(board,Vector2(93,273),.8,Vector2(132,183))
		board.detail.label(board,Vector2(87,327),"Мехи",96)
	for i in piece.steps.size():
		var width : float = 658.0/piece.steps.size()
		rect(i*width,0,width-2,6,MINT if i<piece.index else LILAC if i==piece.index else Color("393542"))
	if board.detail.active():
		board.detail.paint(board)
		return
	var start: Vector2 = board.cursor if board.held else board.origin
	var finish: Vector2 = board.goal
	var axis := start.direction_to(finish)
	var a := start+axis*44
	var b := finish-axis*46
	if start.distance_to(finish)>96:
		board.draw_dashed_line(a,b,Color("ffedcecc"),3,8,true,true)
		for side in [-1,1]:
			board.draw_line(b,b-axis.rotated(0.52*side)*16,HONEY,3,true)
	for i in 2:
		var pt := finish if i else start
		var ink := MINT if i else LILAC
		if i and not piece.ready():
			ink = Color("ef986c")
		disc(pt,40,Color(ink,0.12))
		board.draw_arc(pt,40,0,TAU,48,DARK,6,true)
		board.draw_arc(pt,40,0,TAU,48,ink,3,true)
	board.draw_arc(finish,piece.precision,0,TAU,32,MINT,1.5,true)
	disc(finish,4,MINT)
