extends Control
## Four short rows per side. These controls belong to the HUD only.
const COUNT := 4
const COLOURS := {
	"damage":Color("ff979a"),"attack":Color("ffdc91"),"energy":Color("ffe16d"),
	"health":Color("99efbc"),"guard":Color("9ad9ff")
}
var _labels: Array[Label] = []
var _life: Array[float] = []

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
	set_process(false)

func push(kind: String, note: String) -> void:
	if not kind in COLOURS or note.is_empty():return
	var start:=COUNT if kind=="attack" else 0
	for i in range(start+COUNT-1,start,-1):
		_life[i]=_life[i-1]
		_labels[i].text=_labels[i-1].text
		_labels[i].self_modulate=_labels[i-1].self_modulate
	_life[start]=1.85
	_labels[start].text=note
	_labels[start].self_modulate=COLOURS[kind]
	_paint(0.0)
	set_process(true)

func _process(delta: float) -> void:
	_paint(delta)

func _paint(delta: float) -> void:
	var any_visible:=false
	for i in _labels.size():
		var line:=_labels[i]
		_life[i]=maxf(0.0,_life[i]-delta)
		line.visible=_life[i]>0.0
		if not line.visible:continue
		any_visible=true
		var dist:=clampf(size.x*.17,134.,246.)
		var x:=size.x*.5+(-dist if i<COUNT else dist)-line.size.x*.5
		line.position=Vector2(x,size.y*.51-(i%COUNT)*34.-(1.85-_life[i])*7.)
		line.modulate.a=clampf(_life[i]/.35,0.,1.)
	if not any_visible:set_process(false)
