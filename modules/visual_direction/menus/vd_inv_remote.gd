class_name VDInvRemote
extends VDInvModel
## The game's own inventory behind the backpack and loot screens (Game Core contract v1,
## docs/INTEGRATION.md: inventory.view / loot.view). Reads snapshots, sends commands, never
## changes an item by itself: every action goes to the game and the screen shows its answer.
##
##   var inv := VDInvRemote.new()
##   inv.catalog = {"wood": ["Древесина", "wood", &"wood_stone", 350, 20, 0, -1, 0], ...}   # see VDInvModel.CATALOG
##   inv.view = func() -> Dictionary: return game.inventory_view()     # {state_rev, limit_grams, data: {containers, items, hotbar}}
##   inv.command = func(type: String, data: Dictionary) -> Dictionary: return game.execute(type, data)
##   inv.refresh()
##
## Commands: inventory.move {id, to, slot, count}, inventory.split {id, count}, inventory.sort {container},
## hotbar.assign {index, id}, loot.take {id, mode: one|quantity|all, count}. Each carries state_rev.
## Answers: {ok, reason, state_rev} plus moved (loot.take) and id (inventory.split).

var catalog := {}
var view := Callable()
var command := Callable()
var state_rev := 0
var limit := 0


func refresh() -> void:
	if not view.is_valid():
		return
	var v: Dictionary = view.call()
	var d: Dictionary = v.get("data", v)
	state_rev = int(v.get("state_rev", state_rev))
	limit = int(v.get("limit_grams", limit))
	containers = []
	for c: Dictionary in d.get("containers", []):
		var k := c.duplicate()
		k.kind = StringName(k.kind)
		k.name = k.get("name", def(String(k.get("item", k.id)))[0])
		k.accepts = k.get("accepts", [])
		k.max_grams = int(k.get("max_grams", 0))   # 0: this bag has no limit of its own
		containers.append(k)
	items = []
	for it: Dictionary in d.get("items", []):
		var k := it.duplicate()
		k.quality = int(k.get("quality", 1))
		k.life = int(k.get("life", 0))
		k.count = int(k.get("count", 1))
		items.append(k)
	hotbar = (d.get("hotbar", []) as Array).duplicate()


func _send(type: String, data: Dictionary) -> Dictionary:
	data.state_rev = state_rev
	var r: Dictionary = command.call(type, data) if command.is_valid() else {"ok": false, "reason": "Игра не отвечает"}
	r = {"ok": false, "reason": "", "moved": 0, "id": ""}.merged(r, true)
	refresh()   # also after a refusal: "stale" means the screen was behind
	return r


func carry_limit() -> int:
	return limit if limit > 0 else super.carry_limit()


func def(d: String) -> Array:
	return catalog[d] if catalog.has(d) else super.def(d)


func move(item_id: String, to_cid: String, to_slot: int, count := -1) -> Dictionary:
	return _send("inventory.move", {"id": item_id, "to": to_cid, "slot": to_slot, "count": count})


func split(item_id: String, n: int) -> Dictionary:
	return _send("inventory.split", {"id": item_id, "count": n})


func sort_bag(cid: String) -> void:
	_send("inventory.sort", {"container": cid})


func assign_hotbar(index: int, item_id: Variant) -> void:
	_send("hotbar.assign", {"index": index, "id": item_id})


func take(item_id: String, mode: String, quantity := 1) -> Dictionary:
	return _send("loot.take", {"id": item_id, "mode": mode, "count": quantity})
