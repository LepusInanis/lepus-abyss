extends Control
## Canvas-only strip. It never acquires the joystick or orbit pointer.
var badges:=false
var clock_ms:=0
var cells:Array=[]
var positions:Array[Rect2]=[]
var icons:Dictionary={}
var flash:=-1
var flash_until:=0

func _init(status:=false)->void:
	badges=status
	mouse_filter=MOUSE_FILTER_IGNORE

func at(point:Vector2)->int:
	if not is_visible_in_tree():return -1
	var local:=get_global_transform().affine_inverse()*point
	for i in positions.size():
		if positions[i].has_point(local):return i
	return -1

func pulse(index:int)->void:
	flash=index
	flash_until=Time.get_ticks_msec()+340
	queue_redraw()

func rebuild(g:RefCounted,force_now:=false)->void:
	var now:=Time.get_ticks_msec()
	if not force_now and now<clock_ms:return
	clock_ms=now+120
	var t:RefCounted=g.techniques
	var next:=[]
	if badges:
		var list:Array=t.effects(g)
		for i in mini(list.size(),5):
			var row:Array=list[i]
			if i==4 and list.size()>5:next.append(["","+"+str(list.size()-4),false,0,4])
			else:next.append([row[0],row[3].trim_suffix(" с") if row[3].ends_with(" с") else "",row[4],0,i])
	else:
		for i in t.slots.size():
			var key:String=t.slots[i]
			if not key:continue
			var icon:String=t.ARTS.get(key,key)
			if key.begins_with("elixir."):
				icon={"tide":"need_stamina","moon":"need_health","edge":"action_chop","sap":"skill_craft","hearth":"action_camp","focus":"need_stamina"}[key.get_slice(".",1)]
			if key=="wrap":icon="need_health"
			if key=="spring":icon="action_drink"
			var seconds:=ceili(t.wait_time(g,key))
			# Costs are written out in the effects sheet. The narrow
			# in-world icon keeps the sign and the colour of the energy bar.
			var price:String=t.cost(g,key)
			if key in ["cross_step","brace_again"]:price="−"+price.trim_suffix(" энергии")
			if key=="wind":price=price.trim_prefix("до ").trim_suffix(" энергии")
			next.append([icon,price,not t.reason(g,key).is_empty(),seconds,i,key.begins_with("elixir.")])
		if next.size()<3:next.append(["","+",false,0,t.slots.find("")])
	if now>=flash_until and flash!=-1:
		flash=-1
		queue_redraw()
	if next==cells:return
	cells=next
	positions.clear()
	for i in cells.size():
		var extent:=48 if badges else 60
		var x:float=i*(extent+4) if badges else size.x-(cells.size()-i)*64
		positions.append(Rect2(x,0,extent,extent))
	queue_redraw()

func _draw()->void:
	var font:=get_theme_default_font()
	for i in cells.size():
		var box:=positions[i]
		var at_point:=box.get_center()
		var row:Array=cells[i]
		var colour:=Color("fc9384") if row[2] else Color("78e5ce") if badges else Color("cfb0ff")
		var rad:=box.size.x*.47
		draw_circle(at_point,rad,Color("14101eea"),true,-1,true)
		draw_arc(at_point,rad,0,TAU,36,colour if row[0] else Color("9486ad88"),1.7,true)
		if row[4]==flash:draw_circle(at_point,rad,Color("83ffcd67"))
		if row[0]:
			if not icons.has(row[0]):icons[row[0]]=VDUI.icon(row[0])
			var width:=30 if badges else 35
			var rect:=Rect2(at_point-Vector2(width*.5,width*.5+float(5 if row[1] else 0)),Vector2.ONE*width)
			if icons[row[0]]:draw_texture_rect(icons[row[0]],rect,false,Color("ffffff66") if row[2] and not badges else Color.WHITE)
			if not badges and row[5]:draw_circle(at_point+Vector2(17,-15),4,Color("8cf0de"))
		if not badges and row[0]:
			if not VDQuality.is_mobile():
				draw_string_outline(font,box.position+Vector2(1,12),"F"+str(int(row[4])+1),0,-1,12,4,Color("14101e"))
				draw_string(font,box.position+Vector2(1,12),"F"+str(int(row[4])+1),0,-1,12,Color("d4c2ed"))
			if row[3]:
				var delay:=str(row[3])+"с"
				draw_string_outline(font,box.position+Vector2(0,33),delay,1,box.size.x,17,5,Color("14101e"))
				draw_string(font,box.position+Vector2(0,33),delay,1,box.size.x,17,Color("ffd4c0"))
		var caption:String=row[1]
		if not caption:continue
		var sz:=22 if not row[0] else 15 if row[3] else 14
		var off:=Vector2(-box.size.x*.5,7 if sz==22 else rad-4)
		draw_string_outline(font,at_point+off,caption,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,sz,5,Color("140f1d"))
		var energy_cost:bool=not badges and (caption.begins_with("−") or (row[0] and caption.begins_with("+")))
		draw_string(font,at_point+off,caption,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,sz,Color("ffe16d") if energy_cost else Color.WHITE)
