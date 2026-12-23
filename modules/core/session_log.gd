extends RefCounted
## Two append-only segments per process. A torn final line cannot damage the
## previous entries. Never recycle another session's files, even after recovery.
const PART_BYTES := 48 * 1024
const MAX_PENDING := 16
const EXPORT_BATCH := 8
const SAMPLE_MS := 4000
var directory := ""
var session := ""
var archived: Array[String] = []
var enabled := false
var io_failed := false
var seq := 0
var part := 0
var part_size := 0
var next_sample := 0
var next_stream := 0
var last_screen := ""
var last_action := ""
var last_action_ms := -1000
var last_motion := false
var last_save := {}
var writes := 0
var autosaves := 0
var recent_loads: Array = []
var chunk_count := 0
var largest_gap := 0
var last_draw := 0

func start(folder: String = "user://sessions") -> void:
	directory = ProjectSettings.globalize_path(folder)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		io_failed = true
		return
	for name in DirAccess.get_files_at(directory):
		if name.get_extension() in ["0","1"]:
			var key := name.get_basename()
			if key.is_valid_int() and key not in archived:
				archived.append(key)
	archived.sort()
	var stamp := int(Time.get_unix_time_from_system()*1000)
	while str(stamp) in archived:
		stamp += 1
	session = str(stamp)
	if archived.size() < MAX_PENDING:
		begin()

func begin() -> void:
	enabled = true
	event("boot",{"version":ProjectSettings.get_setting("application/config/version"),
		"pid":OS.get_process_id(),"os":OS.get_name(),"os_version":OS.get_version(),
		"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),
		"api":RenderingServer.get_video_adapter_api_version(),"driver":RenderingServer.get_current_rendering_driver_name()})

func filename(key: String, index: int) -> String:
	return directory.path_join(key+"."+str(index))

func event(kind: String, info: Dictionary = {}) -> void:
	if not enabled:
		return
	seq+=1
	var text := JSON.stringify({"seq":seq,"ms":Time.get_ticks_msec(),"event":kind,"data":info})+"\n"
	var bytes := text.to_utf8_buffer()
	if bytes.size()>PART_BYTES:
		return
	var rotate := part_size+bytes.size()>PART_BYTES
	var next := 1-part if rotate else part
	var file := FileAccess.open(filename(session,next),FileAccess.WRITE if rotate or part_size==0 else FileAccess.READ_WRITE)
	if file:
		file.seek_end()
		var ok := file.store_buffer(bytes)
		file.flush()
		var length := file.get_position()
		ok = ok and file.get_error()==OK
		file.close()
		if ok:
			part = next
			part_size = length
			return
	# Preserve readable history and avoid hammering a full or unavailable disk.
	io_failed = true
	enabled = false

func action(screen: String, command: String) -> void:
	if not enabled:
		return
	# Never log editable text, slot paths, seeds, names, or coordinates.
	var op := command.get_slice("/",0).left(32)
	var now := Time.get_ticks_msec()
	if now-last_action_ms<80 or (op==last_action and now-last_action_ms<400):
		return
	last_action = op
	last_action_ms = now
	event("input",{"screen":screen,"action":op})

func resource(kind: String, operation: String) -> void:
	if not enabled:
		return
	var now := Time.get_ticks_msec()
	recent_loads.append([now,kind,operation])
	if recent_loads.size()>10:
		recent_loads.pop_front()
	if kind=="terrain" and operation=="load":
		chunk_count+=1
	if now>=next_stream or kind in ["music","hero"]:
		next_stream=now+1200
		event("stream",{"kind":kind,"op":operation,"chunks_loaded":chunk_count})

func saving(reason: String) -> int:
	if not enabled:
		return 0
	writes+=1
	if reason=="auto":
		autosaves+=1
	last_save={"reason":reason,"state":"writing","index":writes}
	event("save_begin",last_save)
	return Time.get_ticks_msec()

func saved(error: Error, since: int) -> void:
	if not enabled:
		return
	last_save.state = "ok" if error==OK else "failed"
	last_save.error = error
	last_save.duration_ms = Time.get_ticks_msec()-since
	event("save_end",last_save)

static func process_memory() -> Dictionary:
	var result: Dictionary = {}
	if OS.get_name() not in ["Linux","Android"]:
		return result
	# procfs files have size zero. Read bounded lines, never export raw process data.
	var fd := FileAccess.open("/proc/self/status",FileAccess.READ)
	if not fd:
		return result
	for i in 64:
		var line := fd.get_line()
		if line.begins_with("VmRSS:"):
			result.rss_kib = line.to_int()
		elif line.begins_with("VmHWM:"):
			result.high_water_kib = line.to_int()
		elif line.begins_with("Threads:"):
			result.threads = line.to_int()
			break
		elif fd.eof_reached():
			break
	fd.close()
	return result

func tick(app: Node) -> void:
	if not enabled:
		return
	var now := Time.get_ticks_msec()
	if last_draw:
		largest_gap=maxi(largest_gap,now-last_draw)
	last_draw=now
	var screen: String = app.screen
	if screen!=last_screen:
		last_screen=screen
		event("screen",{"screen":screen})
	var moving: bool = screen=="play" and app.scene and app.scene.traveler.gait in ["walk","run"]
	if moving!=last_motion:
		last_motion=moving
		action(screen,"moving" if moving else "idle")
	if now < next_sample:
		return
	next_sample=now+SAMPLE_MS
	var scene: Node = app.scene
	if not is_instance_valid(scene) or not scene.is_inside_tree():
		return
	var row: Dictionary = app.guard.snapshot(app.settings,screen,scene)
	var tree := app.get_tree()
	row.merge(process_memory())
	row.pid = OS.get_process_id()
	row.available_bytes = OS.get_memory_info().get("available",-1)
	row.objects = Performance.get_monitor(Performance.OBJECT_COUNT)
	row.nodes = tree.get_node_count()
	row.orphans = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	row.tweens = tree.get_processed_tweens().size()
	row.ui_connections = app.ui.command.get_connections().size()
	row.max_frame_gap_ms = largest_gap
	largest_gap=0
	row.audio = app.sound.metrics()
	row.pending_chunks = scene.pending.size()
	row.recent_loads = recent_loads
	row.save = last_save
	row.auto_count = autosaves
	row.auto_elapsed = int(app.auto_time)
	row.frame = Engine.get_frames_drawn()
	if app.game:
		var g: RefCounted = app.game
		row.hour = int(g.clock*24)
		row.population = g.ecology.animals.size()
		row.wildlife_lod = scene.wildlife.levels.size()
		row.terrain_heights = g.island.heights.size()
		row.resident_cells = g.island.distant.size()
		row.deposits = g.island.objects.size()
		row.held = g.hand
		row.in_town = g.visit!=null
		if scene.traveler.rig:
			row.hero_lod = scene.traveler.rig.lod
			row.clip = scene.traveler.rig.clip
			row.rig_builds = scene.traveler.rig.revision
	event("sample",row)

func read_session(key: String) -> Dictionary:
	var records: Array = []
	var bad := 0
	for i in 2:
		var name := filename(key,i)
		if not FileAccess.file_exists(name):
			continue
		var file := FileAccess.open(name,FileAccess.READ)
		if not file or file.get_length()>PART_BYTES:
			return {}
		while file.get_position()<file.get_length():
			var line := file.get_line()
			var parser := JSON.new()
			if parser.parse(line)==OK and parser.data is Dictionary and parser.data.get("seq") is float:
				records.append(parser.data)
			else:
				bad+=1
		file.close()
	if records.is_empty():
		return {"id":key,"records":[],"partial":bad}
	records.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.seq<b.seq)
	return {"id":key,"records":records,"partial":bad}

func report() -> Dictionary:
	var sessions: Array = []
	for id in archived.slice(0,EXPORT_BATCH):
		var log := read_session(id)
		if log:
			sessions.append(log)
	return {"format":1,"interrupted":sessions,"active":read_session(session) if session else {},
		"total_pending":archived.size(),"io_failure":io_failed}

func remove_files(key: String) -> bool:
	for i in 2:
		var name := filename(key,i)
		if FileAccess.file_exists(name) and DirAccess.remove_absolute(name)!=OK:
			return false
	return true

# Called only after the exact exported bytes have been read back successfully.
func exported(keys: Array) -> void:
	for id in keys:
		if id in archived and id!=session and remove_files(id):
			archived.erase(id)
	if not enabled and not io_failed and session and archived.size()<MAX_PENDING:
		begin()

func close() -> void:
	enabled=false
	if session and not io_failed:
		remove_files(session)
