extends RefCounted
## Explicit local export only. The raw debuggerd proto may contain process
## memory and is never sent anywhere, logged or included in a normal JSON.
const Exit := preload("res://modules/core/android_exit.gd")
const Tombstone := preload("res://modules/core/tombstone.gd")
const LIMIT := Tombstone.MAX_BYTES
const TOTAL := 48*1024*1024
const BLOCK := 64*1024
var raw_bytes := 0
var stored := 0
var decoded := 0
var failed := false
var writer := ZIPPacker.new()
var expected := {}
var summary := {}
var bridge: Object

func exception() -> bool:
	return bridge!=null and bridge.call("get_exception")!=null

func bytes_from(stream: Object, cap: int) -> Dictionary:
	var data := PackedByteArray()
	if Exit.available(stream,"readNBytes"):
		# Java byte[] return values are copied out. Passing a PackedByteArray to
		# read(byte[]) instead would only mutate the bridge's temporary copy.
		var result: Variant = stream.readNBytes(cap+1)
		if exception() or not result is PackedByteArray:
			return {"status":"read_error"}
		data=result
	elif Exit.available(stream,"read"):
		# API 31–32. Buffer the descriptor before crossing JNI per byte.
		# Give the UI time between batches even on a large tombstone.
		var source: Variant = stream
		if bridge:
			var wrapper: Variant = bridge.call("wrap","java.io.BufferedInputStream")
			if wrapper and Exit.available(wrapper,"BufferedInputStream"):
				var buffered: Variant = wrapper.BufferedInputStream(stream)
				if not exception() and buffered:
					source=buffered
		for i in cap+1:
			var octet: Variant = source.read()
			if exception() or not octet is int or octet < -1 or octet>255:
				return {"status":"read_error"}
			if octet==-1:
				break
			data.append(octet)
			if i%8192==8191:
				await Engine.get_main_loop().process_frame
	else:
		return {"status":"unsupported_stream"}
	if data.size()>cap:
		return {"status":"limit"}
	if not data:
		return {"status":"empty"}
	return {"status":"ok","bytes":data}

func trace(item: Object, sdk: int) -> Dictionary:
	if sdk<31:
		return {"status":"requires_api_31"}
	if not Exit.available(item,"getTraceInputStream"):
		return {"status":"method_unavailable"}
	if raw_bytes>=TOTAL:
		return {"status":"limit"}
	var stream: Variant = item.getTraceInputStream()
	if exception():
		return {"status":"open_error"}
	if not stream:
		return {"status":"not_retained"}
	var result := await bytes_from(stream,mini(LIMIT,TOTAL-raw_bytes))
	if Exit.available(stream,"close"):
		stream.close()
	return result

func entry(path: String, data: PackedByteArray) -> void:
	if failed:
		return
	if path in expected or writer.start_file(path)!=OK:
		failed=true
		return
	var ok := writer.write_file(data)==OK
	if writer.close_file()!=OK or not ok:
		failed=true
		return
	var hash_ctx := HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(data)
	expected[path]=hash_ctx.finish()

func verify(path: String) -> bool:
	var reader := ZIPReader.new()
	if reader.open(path)!=OK:
		return false
	var names := reader.get_files()
	var ok := names.size()==expected.size()+int("tombstones/" in names)
	for name: String in expected:
		var bytes := reader.read_file(name)
		var hash_ctx := HashingContext.new()
		hash_ctx.start(HashingContext.HASH_SHA256)
		hash_ctx.update(bytes)
		if hash_ctx.finish()!=expected[name]:
			ok=false
			break
	reader.close()
	return ok

func add_native(item: Object, row: Dictionary, sdk: int) -> void:
	var result := await trace(item,sdk)
	row.trace_status = result.status
	if result.status!="ok":
		return
	var bytes: PackedByteArray = result.bytes
	raw_bytes+=bytes.size()
	var stem := "tombstones/%d-%d"%[int(row.pid),int(row.timestamp)]
	row.trace_file=stem+".pb"
	entry(row.trace_file,bytes)
	stored+=1
	var stack := Tombstone.decode(bytes)
	row.decode_status = stack.status
	if stack.has("pid") and stack.pid!=row.pid:
		row.decode_status="pid_mismatch"
	if row.decode_status in ["ok","partial"] and stack.get("backtrace",[]):
		decoded+=1
	entry(stem+".json",JSON.stringify(stack,"  ").to_utf8_buffer())

func pack(path: String, report: Dictionary, history: Dictionary, sdk: int) -> bool:
	if FileAccess.file_exists(path) or writer.open(path)!=OK:
		return false
	summary={"status":history.status,"sdk":sdk,"timestamp_unit":"unix_ms","memory_unit":"KiB","entries":[]}
	for item: Variant in history.get("items",[]):
		var rows: Array=Exit.summarize([item]).entries
		if rows.is_empty():
			continue
		var row: Dictionary=rows[0]
		if row.code==5 and row.has("pid") and row.has("timestamp"):
			await add_native(item,row,sdk)
		summary.entries.append(row)
		if failed:
			break
	summary.stored=stored
	summary.decoded=decoded
	report.android_exits=summary
	entry("diagnostics.json",JSON.stringify(report).to_utf8_buffer())
	return writer.close()==OK and not failed and verify(path)

static func transfer(path: String, destination: String) -> bool:
	if not destination.begins_with("content://") and FileAccess.file_exists(destination):
		return false
	var src := FileAccess.open(path,FileAccess.READ)
	if not src or src.get_length()<1:
		return false
	var length := src.get_length()
	var dest := FileAccess.open(destination,FileAccess.WRITE)
	if not dest:
		return false
	for offset in range(0,length,BLOCK):
		var n := mini(BLOCK,length-offset)
		var block := src.get_buffer(n)
		if block.size()!=n or not dest.store_buffer(block):
			return false
	dest.flush()
	var ok := dest.get_error()==OK
	dest.close()
	if not ok:
		return false
	# Android's document provider may decline read-back. Do not acknowledge
	# archived sessions unless every byte has been checked.
	dest=FileAccess.open(destination,FileAccess.READ)
	if not dest or dest.get_length()!=length:
		return false
	src.seek(0)
	for offset in range(0,length,BLOCK):
		var n := mini(BLOCK,length-offset)
		var block := src.get_buffer(n)
		if block.size()!=n or block!=dest.get_buffer(n):
			return false
	return true

func save(destination: String, report: Dictionary) -> bool:
	bridge=Engine.get_singleton("JavaClassWrapper") if Engine.has_singleton("JavaClassWrapper") else null
	var sdk := OS.get_version().get_slice(".",0).to_int() if OS.has_feature("android") else 0
	var path := "user://native-report.zip.part"
	if FileAccess.file_exists(path):
		clear_partial()
	var complete := await pack(path,report,Exit.recent(),sdk)
	var saved := complete and transfer(path,destination)
	clear_partial()
	return saved

static func clear_partial() -> void:
	var temp := ProjectSettings.globalize_path("user://native-report.zip.part")
	if FileAccess.file_exists(temp):
		DirAccess.remove_absolute(temp)
