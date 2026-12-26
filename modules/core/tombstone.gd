extends RefCounted
## AOSP debuggerd/proto/tombstone.proto (Android 12+). Only decode fields
## needed to identify a native fault. No command line, registers or logcat.
const MAX_BYTES := 16 * 1024 * 1024
const ARCH := ["arm", "arm64", "x86", "x86_64", "riscv64", "none"]
enum { NUMBER, TEXT, MESSAGE, MESSAGES }

# A slice is [start,end) in the original input. Unknown length-delimited
# fields (including large memory dumps) can be skipped without copying them.
class Reader:
	var raw: PackedByteArray
	var pos := 0
	var remaining := 100000
	var error := ""

	func varint(end: int) -> int:
		var result := 0
		for i in 10:
			if pos >= end:
				break
			var octet := raw[pos]
			pos += 1
			if i == 9 and octet > 1:
				break
			result |= (octet & 127) << (7 * i)
			if octet < 128:
				return result
		error = "malformed"
		return 0

	func fields(span: Vector2i, layout: Dictionary) -> Dictionary:
		pos = span.x
		var values := {}
		while error.is_empty() and pos < span.y:
			remaining -= 1
			if remaining < 0:
				error = "limit"
				break
			var key := varint(span.y)
			var number := key >> 3
			var wire := key & 7
			var kind := int(layout.get(number, -1))
			if number <= 0 or number > 0x1fffffff or (kind >= 0 and wire != (0 if kind == NUMBER else 2)):
				error = "malformed"
				break
			if wire == 0:
				var n := varint(span.y)
				if kind == NUMBER:
					values[number] = n
				continue
			# No proto2 groups in this proto3 schema.
			var size := -1
			match wire:
				1: size = 8
				2: size = varint(span.y)
				5: size = 4
			if size < 0 or size > span.y - pos:
				error = "malformed"
				break
			var end := pos + size
			match kind:
				TEXT:
					if size > 16384:
						error = "limit"
						break
					values[number] = raw.slice(pos, end).get_string_from_utf8()
				MESSAGE:
					values[number] = Vector2i(pos, end)
				MESSAGES:
					if not values.has(number):
						values[number] = []
					if values[number].size() >= 4096:
						error = "limit"
						break
					values[number].append(Vector2i(pos, end))
			pos = end
		return values

# A signed Variant int can hold all 64 bits but a JSON number loses precision.
static func address(value: int) -> String:
	if value < 0:
		return "0x%08x%08x" % [(value >> 32) & 0xffffffff, value & 0xffffffff]
	return "0x%x" % value

static func signal_details(info: Dictionary) -> Dictionary:
	var code := int(info.get(3, 0)) & 0xffffffff
	if code >= 0x80000000:
		code -= 0x100000000
	return {
		"number": info.get(1, 0), "name": info.get(2, ""),
		"code": code, "code_name": info.get(4, ""),
		# has_fault_address distinguishes nullptr (omitted uint64 zero) from missing.
		"fault_address": address(info.get(9, 0)) if info.get(8, 0) else null
	}

static func frame_details(row: Dictionary) -> Dictionary:
	return {
		"rel_pc": address(row.get(1, 0)), "pc": address(row.get(2, 0)),
		"sp": address(row.get(3, 0)), "function_name": row.get(4, ""),
		"function_offset": address(row.get(5, 0)), "file_name": row.get(6, ""),
		"file_map_offset": address(row.get(7, 0)), "build_id": row.get(8, "")
	}

static func decode(raw: PackedByteArray) -> Dictionary:
	if raw.is_empty():
		return {"status": "empty"}
	if raw.size() > MAX_BYTES:
		return {"status": "too_large"}
	var reader := Reader.new()
	reader.raw = raw
	var root := reader.fields(Vector2i(0, raw.size()), {
		1: NUMBER, 5: NUMBER, 6: NUMBER, 10: MESSAGE, 16: MESSAGES, 20: NUMBER
	})
	if reader.error:
		return {"status": reader.error}
	if not root.has(10) and not root.has(6):
		return {"status": "malformed"}
	var signal_info := reader.fields(root.get(10, Vector2i.ZERO), {
		1: NUMBER, 2: TEXT, 3: NUMBER, 4: TEXT, 8: NUMBER, 9: NUMBER
	})
	var arch := int(root.get(1, 0))
	var tid := int(root.get(6, 0))
	var thread_span := Vector2i.ZERO
	# Tombstone.threads is a protobuf map, neither ordered nor indexed by pid.
	for slice: Vector2i in root.get(16, []):
		var entry := reader.fields(slice, {1: NUMBER, 2: MESSAGE})
		if reader.error:
			return {"status": reader.error}
		if tid > 0 and entry.get(1) == tid:
			thread_span = entry.get(2, Vector2i.ZERO)
	var thread := reader.fields(thread_span, {1: NUMBER, 2: TEXT, 4: MESSAGES})
	if thread.get(1, tid) != tid:
		return {"status": "malformed"}
	var frames: Array[Dictionary] = []
	for slice: Vector2i in thread.get(4, []):
		var row := reader.fields(slice, {
			1: NUMBER, 2: NUMBER, 3: NUMBER, 4: TEXT, 5: NUMBER, 6: TEXT, 7: NUMBER, 8: TEXT
		})
		if reader.error:
			return {"status": reader.error}
		frames.append(frame_details(row))
	if reader.error:
		return {"status": reader.error}
	var complete: bool = signal_info.get(1, 0) > 0 and not frames.is_empty()
	return {
		"status": "ok" if complete else "partial",
		"arch": ARCH[arch] if arch >= 0 and arch < ARCH.size() else "unknown",
		"pid": root.get(5, 0), "tid": tid, "thread_name": thread.get(2, ""),
		"process_uptime_s": root.get(20, 0),
		"signal": signal_details(signal_info), "backtrace": frames
	}
