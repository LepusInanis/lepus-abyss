extends SceneTree
const Record:=preload("res://modules/core/session_log.gd")
func _initialize()->void:
	var h:=Record.new()
	h.measure_room("guild",1,3,118)
	for gap in [16,17,34,120,204,7000]:h.measure_room("guild",1,3,gap)
	h.measure_room("guild",1,0,6)
	h.measure_room("guild",1,0,26)
	h.measure_room("guild",0,3,6)
	h.measure_room("",0,0,100)
	var report:=h.report()
	var row:Dictionary=report.interiors["guild/1/3"]
	assert(report.interiors.size()==3 and row.visits==1 and row.entry_max_ms==118 and row.frames==5)
	assert(row.ms==391 and row.max_ms==204 and row.over_33==3 and row.over_66==2 and row.over_150==1 and row.interrupted==1)
	h.measure_room("guild",1,3,430)
	assert(row.visits==1 and h.report().interiors["guild/1/3"].visits==2 and h.writes==0)
	print("IndoorLog23b · callback gaps split by tier/floor, snapshots stable, no writes")
	quit()
