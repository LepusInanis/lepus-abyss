extends SceneTree
const Main := preload("res://main.gd")
const Archive := Main.NativeArchive
const Fixture := preload("res://tests/tombstone19.gd")
class Mock extends RefCounted:
	func has_java_method(method: String) -> bool:
		return has_method(method)

class Stream extends Mock:
	var closed := false
	var data := PackedByteArray()
	var cursor := 0
	func read() -> int:
		cursor+=1
		return data[cursor-1] if cursor<=data.size() else -1
	func close() -> void:
		closed=true

class Modern extends Stream:
	func readNBytes(limit: int) -> PackedByteArray:
		return data.slice(0,limit)

class Entry extends Mock:
	var stream: Stream
	var code := 5
	var stamp := 0
	var calls := 0
	func getReason() -> int:
		return code
	func getPid() -> int:
		return 73
	func getTimestamp() -> int:
		return stamp
	func getTraceInputStream() -> Stream:
		calls+=1
		return stream

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var zip := Archive.new()
	var first := Entry.new()
	first.stream=Modern.new()
	first.stream.data=Fixture.SEGV.hex_decode()
	var second := Entry.new()
	second.stamp=1
	second.stream=Stream.new()
	second.stream.data=Fixture.ZERO.hex_decode()
	var removed := Entry.new()
	var anr := Entry.new()
	anr.code=6
	var dir := "user://archive-%d/"%randi()
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))==OK)
	var path := dir+"bundle.zip"
	assert((await zip.trace(first,30)).status=="requires_api_31" and not first.calls)
	assert((await zip.bytes_from(second.stream,10)).status=="limit")
	second.stream.cursor=0
	assert(await zip.pack(path,{"sessions":{}},{"items":[first,removed,second,anr],"status":"ok"},31))
	assert(not anr.calls and first.stream.closed and second.stream.closed)
	assert(zip.summary.entries[1].trace_status=="not_retained")
	assert(zip.decoded==2 and zip.stored==2 and zip.summary.entries.size()==4)
	assert(not Archive.transfer(path,path))
	var out := dir+"result.zip"
	assert(Archive.transfer(path,out) and zip.verify(out))
	var read := ZIPReader.new()
	assert(read.open(out)==OK and "diagnostics.json" in read.get_files())
	assert(read.read_file("tombstones/73-0.pb")==first.stream.data)
	assert(read.read_file("tombstones/73-1.pb")==second.stream.data)
	var stack: Dictionary=JSON.parse_string(read.read_file("tombstones/73-0.json").get_string_from_utf8())
	assert(stack.tid==74 and stack.backtrace[0].build_id=="deadc0de")
	var index: Dictionary=JSON.parse_string(read.read_file("diagnostics.json").get_string_from_utf8())
	assert(index.android_exits.decoded==2)
	read.close()
	var app := Main.new()
	root.add_child(app)
	app.command("settings")
	app.command("diagnose")
	var report := app.diagnostic_report(false)
	assert(app.screen=="diagnostics")
	app.selecting_file=true
	await app.archive_chosen(false,[],0,report,[])
	assert(not app.selecting_file)
	app.command("diagnose")
	app.selecting_file=true
	await app.archive_chosen(true,[dir+"saf.zip"],0,report,[])
	assert(app.screen=="settings" and not app.selecting_file)
	assert(read.open(dir+"saf.zip")==OK)
	assert(JSON.parse_string(read.read_file("diagnostics.json").get_string_from_utf8()).android_exits.status=="unavailable")
	read.close()
	app.free()
	await create_timer(0.3).timeout
	print("Archive19 OK · API gates, mock bulk and byte streams, absent tombstone, raw+decoded, selected document read-back, cancel")
	quit()
