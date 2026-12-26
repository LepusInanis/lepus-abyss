extends RefCounted
## Two append-only segments per process. A torn final line cannot damage the
## previous entries. Never recycle another session's files, even after recovery.
var recent:=preload("res://modules/core/frame_history.gd").new()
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
var world_origin := -1
var checkpoint := 0
const START_MS := [500,2000,3200,3600,3900,4400,5500,6500,9500,10400,12000]

func enter(tutorial: bool, probe: String) -> void:
	world_origin=Time.get_ticks_msec()
	checkpoint=0
	event("enter",{"tutorial":tutorial,"probe":probe,"pid":OS.get_process_id(),
		"ticks_ms":world_origin,"wall_ms":int(Time.get_unix_time_from_system()*1000)})

func first_seconds(app: Node, now: int) -> void:
	if not app.game:
		world_origin=-1
	if world_origin<0 or checkpoint>=START_MS.size() or now-world_origin<START_MS[checkpoint]:
		return
	# Never replay missed checkpoints as a burst of writes after a long pause.
	while checkpoint<START_MS.size() and now-world_origin>=START_MS[checkpoint]:
		checkpoint+=1
	if not app.scene or not is_instance_valid(app.scene):
		return
	event("first_seconds",{"elapsed":now-world_origin,"wall_ms":int(Time.get_unix_time_from_system()*1000),
		"screen":app.screen,"explaining":app.game.guide.explaining,"trial":app.guard.pending,
		"probe":app.ui.probe,"chunks":app.scene.chunks.size(),"canopies":app.scene.masked.size(),
		"lod":last_lod,"audio_bed_start":app.sound.bed_since,"last_cue":app.sound.last_clip,
		"music":app.sound.theme,"motion":last_motion,"pending":app.scene.pending.size()})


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
	event("boot",{"wall_ms":int(Time.get_unix_time_from_system()*1000),"version":ProjectSettings.get_setting("application/config/version"),
		"pid":OS.get_process_id(),"os":OS.get_name(),"os_version":OS.get_version(),
		"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),
		"api":RenderingServer.get_video_adapter_api_version(),"driver":RenderingServer.get_current_rendering_driver_name()})

func filename(key: String, index: int) -> String:
	return directory.path_join(key+"."+str(index))

func event(kind: String, info: Dictionary = {}) -> void:
	if not enabled:
		return
	if kind in ["save_begin","save_end","prepare_world","world_ready","enter","graphics_recovery"]:
		recent.mark(kind,info.duplicate(true))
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

var last_field := {}
var prompt_key := ""
var last_serial := -1
var last_lod := ""

func reset_field() -> void:
	last_field = {}
	last_serial = -1
	prompt_key = ""

func interaction(op: String, id: String) -> void:
	if enabled:
		last_field.interaction = [op,id]
		event("interact",{"op":op,"id":id})

func destroyed(id: String, kind: String, game: RefCounted) -> void:
	if enabled:
		last_field.removed = [id,kind]
		field(game,last_field.get("probe",0))
		event("destroyed",last_field)

func field(game: RefCounted, probe: int) -> void:
	if not enabled:
		return
	last_field.probe = probe
	var loot: RefCounted = game.encounter.loot
	if loot.serial==last_serial:
		return
	var start := maxi(last_serial+1 if last_serial>=0 else loot.serial,loot.serial-7)
	last_serial = loot.serial
	for serial in range(start,last_serial+1):
		var id := str(serial)
		if id in loot.sources:
			var src: Dictionary = loot.sources[id]
			last_field.drop = {"id":id,"kind":src.kind,"items":src.items.duplicate()}
			last_field.distance_m = game.position.distance_to(src.at)
			event("source",last_field)

func prompt(key: String, probe: int, game: RefCounted) -> void:
	if not enabled or prompt_key==key:
		return
	var changed := key.begins_with("loot/") or prompt_key.begins_with("loot/")
	prompt_key = key
	if changed:
		last_field.label = key if key.begins_with("loot/") and probe!=1 else ""
		var loot: RefCounted = game.encounter.loot
		var id: String = loot.nearest(game.position,INF)
		last_field.distance_m = game.position.distance_to(loot.sources[id].at) if id else -1.0
		event("loot_prompt",last_field)

func resource(kind: String, operation: String) -> void:
	if not enabled:
		return
	var now := Time.get_ticks_msec()
	if kind in ["terrain","lod","visibility","fauna","shaders"]:
		recent.mark(kind,operation,now)
	if kind in ["fauna","lod"]:
		last_lod = operation
	recent_loads.append([now,kind,operation])
	if recent_loads.size()>10:
		recent_loads.pop_front()
	if kind=="terrain" and operation=="load":
		chunk_count+=1
	if now>=next_stream or kind in ["music","hero","loot","deposit"]:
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

# Callback gaps in an occupied room, not GPU timestamps. Bounded by actual
# room/floor pairs × four detail tiers. No extra RenderingServer sync or IO.
var interiors:Dictionary={}
var last_room:=""
var last_floor:=-1
var last_tier:=-1
var inside_row:Dictionary={}

func measure_room(room:String,level:int,tier:int,gap:int)->void:
	if not room:
		if last_room:
			inside_row={}
			last_room=""
		return
	if room!=last_room or level!=last_floor or tier!=last_tier:
		last_room=room
		last_floor=level
		last_tier=tier
		var id:="%s/%d/%d"%[room,level,tier]
		if id not in interiors:
			if interiors.size()>=64:
				inside_row={}
				return
			interiors[id]={"visits":0,"entry_max_ms":0,"frames":0,"ms":0,"max_ms":0,
				"over_33":0,"over_66":0,"over_150":0,"interrupted":0}
		inside_row=interiors[id]
		inside_row.visits+=1
		if gap>0 and gap<=2000:inside_row.entry_max_ms=maxi(inside_row.entry_max_ms,gap)
		return
	if not inside_row or gap<=0:return
	if gap>2000:
		inside_row.interrupted+=1
		return
	inside_row.frames+=1
	inside_row.ms+=gap
	inside_row.max_ms=maxi(inside_row.max_ms,gap)
	if gap>33:inside_row.over_33+=1
	if gap>66:inside_row.over_66+=1
	if gap>150:inside_row.over_150+=1

func tick(app: Node) -> void:
	if app.ui.probe!="minimal":recent.sample(app,recent.last_memory)
	if not enabled:
		return
	var now := Time.get_ticks_msec()
	if last_draw:
		largest_gap=maxi(largest_gap,now-last_draw)
	var screen: String = app.screen
	if screen=="play" and app.game and is_instance_valid(app.scene) and app.ui.probe!="minimal":
		var walk:RefCounted=app.game.town.walk
		measure_room(walk.room,walk.level,app.scene.detail_tier,now-last_draw if last_draw and screen==last_screen else 0)
	elif last_room:measure_room("",0,0,0)
	last_draw=now
	if screen!=last_screen:
		last_screen=screen
		event("screen",{"screen":screen,"wall_ms":int(Time.get_unix_time_from_system()*1000)})
	var moving: bool = screen=="play" and app.scene and app.scene.traveler.gait in ["walk","run"]
	if moving!=last_motion:
		last_motion=moving
		action(screen,"moving" if moving else "idle")
	first_seconds(app,now)
	if now < next_sample or app.ui.probe=="minimal":
		return
	next_sample=now+SAMPLE_MS
	var scene: Node = app.scene
	if not is_instance_valid(scene) or not scene.is_inside_tree():
		return
	var row: Dictionary = app.guard.snapshot(app.settings,screen,scene)
	var tree := app.get_tree()
	recent.last_memory=process_memory()
	row.merge(recent.last_memory)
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
		var loot: RefCounted = g.encounter.loot
		var nearby: String = loot.nearest(g.position,INF)
		last_field.distance_m = g.position.distance_to(loot.sources[nearby].at) if nearby else -1.0
		row.field = last_field
		row.loot_models = scene.bundles.size()
		row.sources = loot.sources.size()
		row.canopies = scene.masked.size()
		row.lod_op = last_lod
		row.hour = int(g.clock*24)
		row.population = g.ecology.animals.size()
		row.wildlife_lod = scene.wildlife.levels.size()
		row.terrain_heights = g.island.heights.size()
		row.resident_cells = g.island.distant.size()
		row.deposits = g.island.objects.size()
		row.held = g.hand
		# Count bounded runtime state only. No map coordinates, order titles,
		# actor names, custom pins or inventory contents in this summary.
		row.in_town = g.visit!=null or g.island.land.PORT.has_point(g.position)
		row.inside = not g.town.walk.room.is_empty()
		row.residents = scene.residents.actors.size()
		row.pedestrians=scene.residents.neighbours.size()
		row.room=g.town.walk.room
		row.floor=g.town.walk.level
		if inside_row:
			row.interior=inside_row
			row.staff_lod=scene.residents.current_lod
			row.lights_near=scene.local_lights.size()
		row.occluded_coast=scene.covered_quay
		row.render_calls=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		row.primitives=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		if scene.port:
			row.floor_sync_us=scene.port.change_us
			row.floor_changes=scene.port.transitions
		row.surveyed = g.skills.surveyed.size()
		row.jobs = g.contracts.rows.size()
		row.cargo_slots = g.cargo.cells.size()
		row.world_version = g.island.version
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
	return {"format":1,"last_minute":recent.report(),"interiors":interiors.duplicate(true),"interrupted":sessions,"active":read_session(session) if session else {},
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
