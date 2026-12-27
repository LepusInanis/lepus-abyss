extends Control
## Four short rows per side. These controls belong to the HUD only.
const COUNT := 4
const COLOURS := {
	"damage":Color("ff979a"),"attack":Color("ffdc91"),"energy":Color("ffe16d"),
	"miss":Color("d9c9ee"),"health":Color("99efbc"),"guard":Color("9ad9ff")
}
var _labels: Array[Label] = []
var _life: Array[float] = []
var _rows: Array[Array] = []

static func amount(value: float) -> String:
	if value>0.0 and value<0.05:return "<0,1"
	return ("%.1f"%value).trim_suffix(".0").replace(".",",")

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in COUNT*2:
		var line:=Label.new()
		line.mouse_filter=MOUSE_FILTER_IGNORE
		line.add_theme_font_size_override("font_size",18)
		line.add_theme_constant_override("outline_size",5)
		line.add_theme_color_override("font_outline_color",Color("171427"))
		line.size=Vector2(208,32)
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		add_child(line)
		line.hide()
		_labels.append(line)
		_life.append(0.)
		_rows.append([])
	set_process(false)

const LIFETIME:=1.85
const BURST:=.36

func _write(i:int,kind:String,total:float,note:String,combined:bool=false)->void:
	var line:=_labels[i]
	var value:=amount(total)
	match kind:
		"damage":line.text="−"+value+" ОЗ"
		"attack":line.text=note+" · "+value
		"health":line.text="+"+value+" ОЗ"
		"energy":line.text="+"+value+" энергии"
	if combined:line.text+=" всего"
	line.self_modulate=COLOURS[kind]
	_rows[i]=[kind,total,note]
	_life[i]=LIFETIME

# Merge rapid hits only on the same side and with the same meaning.
# Keep the raw amounts until formatting, including lethal fractions.
func event(kind:String,total:float,note:String="")->void:
	if not kind in COLOURS:return
	if kind in ["guard","miss"]:
		push(kind,note)
		return
	if total<=0:return
	var start:=COUNT if kind=="attack" else 0
	for i in range(start,start+COUNT):
		if _life[i]<=0 or not _rows[i] or _rows[i][0]!=kind:continue
		var full:=_life[start+COUNT-1]>0
		if (_life[i]>=LIFETIME-BURST and _rows[i][2]==note) or full:
			if _rows[i][2]!=note:note="Урон"
			_write(i,kind,_rows[i][1]+total,note,true)
			_paint(0.)
			return
	var slot:=_open(start,false)
	_write(slot,kind,total,note)
	_paint(0.)
	set_process(true)

func _open(start:int,optional:bool)->int:
	var replace:=start+COUNT-1
	if _life[replace]>0:
		# Discard redundant status words before any live numeric result.
		for i in range(replace,start-1,-1):
			if not _rows[i]:
				replace=i
				break
		if optional and _rows[replace]:return -1
		if _rows[replace]:
			# Four active numbers but at most three categories on a side.
			# Fold two older ones before inserting the new kind.
			for i in range(replace,start,-1):
				var match_i:=-1
				for j in range(i-1,start-1,-1):
					if _rows[i][0]==_rows[j][0]:
						match_i=j
						break
				if match_i>=0:
					_write(match_i,_rows[i][0],_rows[i][1]+_rows[match_i][1],"Урон",true)
					replace=i
					break
	for i in range(replace,start,-1):
		_life[i]=_life[i-1]
		_labels[i].text=_labels[i-1].text
		_labels[i].self_modulate=_labels[i-1].self_modulate
		_rows[i]=_rows[i-1]
	return start

func push(kind: String, note: String) -> void:
	if not kind in COLOURS or note.is_empty():return
	var start:=_open(COUNT if kind in ["attack","miss"] else 0,true)
	if start<0:return
	_life[start]=LIFETIME
	_rows[start]=[]
	_labels[start].text=note
	_labels[start].self_modulate=COLOURS[kind]
	_paint(0.0)
	set_process(true)

func avoid(holes:Array[Rect2])->void:
	for row in _labels:
		if row.visible:holes.append(row.get_rect().grow(4.))

func _process(delta: float) -> void:
	_paint(delta)

func _paint(delta: float) -> void:
	var any_visible:=false
	for i in _labels.size():
		var line:=_labels[i]
		_life[i]=maxf(0.0,_life[i]-delta)
		line.visible=_life[i]>0.0
		if not line.visible:
			if _rows[i]:_rows[i]=[]
			continue
		any_visible=true
		var dist:=clampf(size.x*.17,134.,246.)
		var x:=size.x*.5+(-dist if i<COUNT else dist)-line.size.x*.5
		line.position=Vector2(x,size.y*.51-(i%COUNT)*34.-(LIFETIME-_life[i])*7.)
		line.modulate.a=clampf(_life[i]/.35,0.,1.)
	if not any_visible:set_process(false)
