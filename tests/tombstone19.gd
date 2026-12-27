extends SceneTree

const Decoder := preload("res://modules/core/tombstone.gd")
# Synthetic Tombstone messages from protoc 31.1. The first fixture yields
# identical bytes with android-12.0.0_r1 and master debuggerd schemas.
const SEGV := (
	"0801120f6e6f745f666f725f73756d6d6172792849304a5227080b120753494753454756"
	+ "1801220b534547565f4d4150455252400148f8acd191c1c6c4ffff0182016d084a126908"
	+ "4a120652656e646572224408d04010d0c0c08ab0a0f10718ffffffffffffffffff012204"
	+ "64726177285032152f73797374656d2f6c696236342f6c6962612e736f38808001420864"
	+ "656164633064652217084010c0808004320e2f782e61706b216c6962622e736f82010d08"
	+ "4912090849120577726f6e679201110a0f6e6f745f666f725f73756d6d617279a0010f"
)
const ZERO := (
	"120f6e6f745f666f725f73756d6d6172792849304a5222080b12075349475345475618fa"
	+ "ffffffffffffffff01220853495f544b494c4c4001820154084a1250084a120652656e64"
	+ "6572224408d04010d0c0c08ab0a0f10718ffffffffffffffffff01220464726177285032"
	+ "152f73797374656d2f6c696236342f6c6962612e736f3880800142086465616463306465"
	+ "9201110a0f6e6f745f666f725f73756d6d617279a0010f"
)

func _initialize() -> void:
	var bytes := SEGV.hex_decode()
	var result := Decoder.decode(bytes)
	assert(result.status == "ok" and result.pid == 73 and result.arch == "arm64")
	assert(result.tid == 74 and result.thread_name == "Render" and result.process_uptime_s == 15)
	assert(result.signal.number == 11 and result.signal.code == 1 and result.signal.code_name == "SEGV_MAPERR")
	assert(result.signal.name == "SIGSEGV" and result.signal.fault_address == "0xffff123412345678")
	assert(result.backtrace.size() == 2 and result.backtrace[1].build_id == "")
	var frame := result.backtrace[0] as Dictionary
	assert(frame.rel_pc == "0x2050" and frame.pc == "0xfc50301502050" and frame.sp == "0xffffffffffffffff")
	assert(frame.file_map_offset == "0x4000" and frame.file_name == "/system/lib64/liba.so")
	assert(frame.function_name == "draw" and frame.function_offset == "0x50" and frame.build_id == "deadc0de")
	assert(not JSON.stringify(result).contains("not_for_summary"))
	var zero := Decoder.decode(ZERO.hex_decode())
	assert(zero.signal.code == -6 and zero.signal.fault_address == "0x0" and zero.arch == "arm")
	var partial := Decoder.decode("304a5202080b".hex_decode())
	assert(partial.status == "partial" and partial.signal.fault_address == null and partial.backtrace.is_empty())
	# Move tid after the map and add unknown fixed32, fixed64 and delimited fields.
	var pos := SEGV.find("304a52") / 2
	var reordered := bytes.slice(0, pos) + bytes.slice(pos + 2) + bytes.slice(pos, pos + 2)
	reordered.append_array("ed3e00000000e93e0000000000000000ea3e0100".hex_decode())
	assert(Decoder.decode(reordered) == result)
	assert(Decoder.decode(PackedByteArray()).status == "empty")
	for shape: String in ["00", "520108", "0304", "520508", "82010208ff", "28ffffffffffffffffffff02",
			"520512ff0000", "52ffffffffffffffffff01", "304a520115", "300122"]:
		assert(Decoder.decode(shape.hex_decode()).status == "malformed")
	for length in bytes.size():
		assert(Decoder.decode(bytes.slice(0, length)).has("status"))
	assert(Decoder.decode("820100".repeat(4097).hex_decode()).status == "limit")
	print("Tombstone19 OK, AOSP 31+ native SIGSEGV, signed code, fault null vs zero, thread map, wide addresses and invalid protobuf.")
	quit()
