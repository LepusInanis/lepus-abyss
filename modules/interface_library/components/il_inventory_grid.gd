class_name ILInventoryGrid
extends GridContainer
## Grid of ILSlot bound to a plain array of stacks. The grid only displays data and reports
## what the player did; the game keeps the inventory logic.
##
##   var g := ILInventoryGrid.new(); g.columns = 6; g.slot_count = 24
##   g.set_stacks([{"id": &"wood", "count": 12}, {}, {"id": &"tool_axe_1", "durability": 0.6}])
##   g.slot_pressed.connect(func(i): ...); g.moved.connect(func(from, to): ...)
##
## Bag dictionaries from the game ({"wood": 12, "stone": 3}) convert with stacks_from_bag().

signal slot_pressed(index: int)
signal slot_long_pressed(index: int)
signal moved(from_index: int, to_index: int)
signal selection_changed(index: int)

@export var slot_count := 24
@export var selectable := true

var slots: Array[ILSlot] = []
var selected := -1


func _ready() -> void:
	add_theme_constant_override(&"h_separation", ILStyle.ipx(6))
	add_theme_constant_override(&"v_separation", ILStyle.ipx(6))
	if slots.is_empty():
		_build()


func _build() -> void:
	for s in slots:
		s.queue_free()
	slots.clear()
	for i in slot_count:
		var s := ILSlot.new()
		s.pressed.connect(_on_pressed.bind(i))
		s.long_pressed.connect(func(_s: ILSlot) -> void: slot_long_pressed.emit(i))
		s.dropped.connect(func(from: ILSlot, _to: ILSlot) -> void: moved.emit(slots.find(from), i))
		add_child(s)
		slots.append(s)


func set_stacks(stacks: Array) -> void:
	if slots.size() != slot_count:
		_build()
	for i in slots.size():
		var st: Dictionary = stacks[i] if i < stacks.size() and stacks[i] is Dictionary else {}
		if st.is_empty():
			slots[i].clear()
		else:
			slots[i].set_item(StringName(st.get("id", "")), int(st.get("count", 1)), int(st.get("quality", -1)), float(st.get("durability", -1.0)))


## {"wood": 12, "radish": 2} -> [{"id": "wood", "count": 12}, ...] in a stable order.
static func stacks_from_bag(bag: Dictionary) -> Array:
	var out := []
	var keys := bag.keys()
	keys.sort()
	for k in keys:
		if int(bag[k]) > 0:
			out.append({"id": StringName(str(k)), "count": int(bag[k])})
	return out


func select(i: int) -> void:
	if selected >= 0 and selected < slots.size():
		slots[selected].selected = false
	selected = i
	if i >= 0 and i < slots.size():
		slots[i].selected = true
	selection_changed.emit(i)


func _on_pressed(_s: ILSlot, i: int) -> void:
	if selectable:
		select(-1 if selected == i else i)
	slot_pressed.emit(i)
