extends SceneTree
## Use an isolated XDG_DATA_HOME. The 'interrupt' fixture waits for a test
## harness to kill this process after the marker, never interrupt a user game.
const Main := preload("res://main.gd")
const History := preload("res://modules/core/session_log.gd")
const Exit := Main.AndroidExit
class Example extends RefCounted:
	func has_java_method(method: String) -> bool:
		return has_method(method)
	func getReason() -> int:
		return 5
	func getStatus() -> int:
		return 11
	func getRss() -> int:
		return 40000
	func getDescription() -> String:
		return "private"

func _initialize() -> void:
	run.call_deferred()

func fixtures() -> void:
	var example := Exit.summarize([Example.new(), null])
	assert(example.entries.size()==1 and example.entries[0].reason=="native_crash")
	assert(example.entries[0].status==11 and example.entries[0].rss==40000 and not JSON.stringify(example).contains("private"))
	var folder := "user://ring-%d" % randi()
	var first := History.new()
	first.start(folder)
	for i in 500:
		first.event("stress",{"data":"x".repeat(300),"index":i})
	var rows := first.report().active.records as Array
	print("Retained ",rows.size()," records, write error=",first.io_failed)
	assert(rows.size()<300 and rows.size()>100 and rows[-1].data.index==499)
	var broken := FileAccess.open(first.filename(first.session,first.part),FileAccess.READ_WRITE)
	broken.seek_end()
	broken.store_string("{\"ms\":1")
	broken.close()
	var again := History.new()
	again.start(folder)
	var prev: Dictionary = again.report().interrupted[0]
	assert(prev.partial==1 and prev.records[-1].data.index==499)
	var more := History.new()
	more.start(folder)
	assert(more.archived.size()==2)
	more.exported([again.session,more.session,"../test"])
	assert(more.archived==[first.session] and more.report().active.records.size()==1)
	more.exported([first.session])
	more.close()
	assert(DirAccess.get_files_at(more.directory).is_empty())
	for i in History.MAX_PENDING:
		var interrupted := History.new()
		interrupted.start(folder)
		interrupted.event("before_kill",{"index":i})
	var overflow := History.new()
	overflow.start(folder)
	assert(not overflow.enabled and overflow.archived.size()==History.MAX_PENDING)
	var batch := overflow.report().interrupted as Array
	assert(batch.size()==History.EXPORT_BATCH)
	overflow.exported(batch.map(func(entry: Dictionary) -> String:return entry.id))
	assert(overflow.enabled and overflow.archived.size()==History.MAX_PENDING-History.EXPORT_BATCH)
	overflow.exported(overflow.archived.duplicate())
	overflow.close()
	assert(DirAccess.get_files_at(overflow.directory).is_empty())
	print("Archive rotation, partial line, repeated interruption, caps and reason-code fixture OK")

func run() -> void:
	var mode := OS.get_cmdline_user_args()
	var folder := "user://sessions"
	if not mode:
		fixtures()
		folder = "user://mock-%d" % randi()
		var lost := History.new()
		lost.start(folder)
		lost.event("test_interrupt")
	var app := Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	if not mode:
		app.history.close()
		app.history = History.new()
		app.history.start(folder)
	var h := app.history
	var g := Main.Journey.new("DoNotLogSeed",3,true)
	g.identity.hero_name="DoNotLogName"
	g.guide.configure(false)
	app.slot = Main.SaveSlot.new("user://qa-only-slot.json")
	app.start(g)
	app.auto_time=29.999
	app._physics_process(0.02)
	await process_frame
	app.history.next_sample=0
	app.history.tick(app)
	assert(h.autosaves==1 and h.last_save.state=="ok")
	if "interrupt" in mode:
		h.event("test_interrupt")
		print("READY_TO_INTERRUPT")
		return
	app.command("pause")
	app.command("settings")
	app.command("diagnose")
	assert(app.screen=="diagnostics")
	var report := app.diagnostic_report(false)
	var text := JSON.stringify(report)
	assert(not "DoNotLog" in text and not "qa-only-slot" in text)
	assert(report.sessions.interrupted.size()==1)
	var old: Dictionary = report.sessions.interrupted[0]
	assert(old.records.any(func(e: Dictionary) -> bool:return e.event=="test_interrupt"))
	if "resume" in mode:
		assert(old.records.any(func(e: Dictionary) -> bool:return e.event=="sample" and e.data.auto_count==1))
	if "contact" in mode:
		assert(old.records.any(func(e: Dictionary) -> bool:return e.event=="loot_prompt" and e.data.label=="loot/1"))
		assert(old.records.any(func(e: Dictionary) -> bool:return e.event=="destroyed" and e.data.removed[0]=="oak"))
		var last: Dictionary = old.records.filter(func(e: Dictionary) -> bool:return e.event=="sample")[-1].data
		assert(last.field.drop.items.wood==4 and last.field.distance_m<1.4 and last.loot_models==1)
		assert(last.save.state=="ok" and last.sources==1)
		print("Interrupted before pickup · wood=4 distance=",last.field.distance_m," last save=",last.save.state)
	var current: Array=report.sessions.active.records
	assert(current.any(func(e: Dictionary) -> bool:return e.event=="sample" and e.data.audio.players==10 and e.data.chunks>0 and e.data.world_version==3 and e.data.residents==0 and not e.data.in_town))
	var keys := [old.id]
	var path:="user://export-%d.json"%randi()
	app.report_chosen(false,PackedStringArray(),0,text,keys)
	assert(h.archived.size()==1)
	app.report_chosen(true,PackedStringArray([app.slot.path]),0,text,keys)
	assert(h.archived.size()==1 and app.slot.read_game()!=null)
	app.report_chosen(true,PackedStringArray([path]),0,text,keys)
	assert(FileAccess.get_file_as_string(path)==text and not h.archived)
	print("Log17 · previous session retained, autosave, metrics, cancel, occupied path and verified export OK")
	app.free()
	await create_timer(.3).timeout
	quit()
