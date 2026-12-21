extends RefCounted

const Slot := preload("res://modules/core/save_slot.gd")
const FORMAT := "lepus-world-1"
const LIMIT := 2 * 1048576
var legacy: Slot
var directory: String
var entries: Array[Slot] = []

func _init(original: Slot) -> void:
	legacy = original
	directory = legacy.path.get_basename() + "-worlds"
	refresh()

func refresh() -> void:
	entries.clear()
	if legacy.exists():
		entries.append(legacy)
	if not DirAccess.dir_exists_absolute(directory):
		return
	var found := {}
	for filename in DirAccess.get_files_at(directory):
		# A crash between the two renames can leave only the backup.
		var base := filename.trim_suffix(".bak")
		if base.begins_with("world-") and base.ends_with(".json") and not found.has(base):
			entries.append(Slot.new(directory.path_join(base)))
			found[base] = true
	entries.sort_custom(func(a: Slot,b: Slot) -> bool:
		return modified(a) > modified(b) if modified(a) != modified(b) else a.path > b.path)
	var marker := directory.path_join("current")
	if FileAccess.file_exists(marker):
		var last := Slot.read_text(marker,256)
		for entry in entries:
			if entry.path.get_file() == last:
				entries.erase(entry)
				entries.push_front(entry)
				break

static func modified(entry: Slot) -> int:
	var path := entry.path
	return FileAccess.get_modified_time(path if FileAccess.file_exists(path) else path + ".bak")

func current() -> Slot:
	return entries[0] if entries else legacy

func remember(entry: Slot) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return
	var file := FileAccess.open(directory.path_join("current"),FileAccess.WRITE)
	if file:
		file.store_string(entry.path.get_file())
	if entries.has(entry):
		entries.erase(entry)
	entries.push_front(entry)

func label(entry: Slot) -> String:
	var id := "0.1–0.2" if entry.path == legacy.path else entry.path.get_basename().right(6)
	var json := JSON.new()
	for suffix: String in ["",".bak"]:
		var data := Slot.read_text(entry.path + suffix)
		if not data.is_empty() and json.parse(data) == OK and json.data is Dictionary and json.data.get("seed") is String:
			var key: String = json.data.seed
			return "%s   ·   %s%s" % [key.left(18).strip_escapes(), id, "  (резерв)" if suffix else ""]
	return "Ошибка чтения   ·   " + id

func create(state: Slot.Journey) -> Slot:
	if not state or DirAccess.make_dir_recursive_absolute(directory) != OK:
		return null
	var entry := Slot.new(directory.path_join("world-%d-%08x.json" % [int(Time.get_unix_time_from_system()),randi()]))
	if entry.exists() or entry.write(state) != OK:
		return null
	remember(entry)
	return entry

func copy(entry: Slot, previous: bool) -> Slot:
	# Never roll back in place. Even an interrupted restore leaves the original intact.
	return create(entry.decode(entry.path + ".bak") if previous else entry.read_game())

static func portable(entry: Slot) -> String:
	var state := entry.read_game()
	if not state:
		return ""
	var payload := Slot.serialize(state)
	return JSON.stringify({"format":FORMAT,"sha256":payload.sha256_text(),"payload":payload})

func receive(data: String) -> Slot:
	if data.is_empty() or data.to_utf8_buffer().size() > LIMIT:
		return null
	var json := JSON.new()
	if json.parse(data) != OK or not json.data is Dictionary:
		return null
	var doc: Dictionary = json.data
	if doc.size() != 3 or doc.get("format") != FORMAT or not doc.get("payload") is String:
		return null
	var payload: String = doc.payload
	if not doc.get("sha256") is String or doc.sha256 != payload.sha256_text():
		return null
	return create(Slot.new().decode_text(payload))

func import_file(path: String) -> Slot:
	return receive(Slot.read_text(path,LIMIT))

static func export_file(path: String, data: String) -> bool:
	if data.is_empty() or data.to_utf8_buffer().size() > LIMIT:
		return false
	# ACTION_CREATE_DOCUMENT always returns a fresh document. Desktop paths must be new.
	if not path.begins_with("content://") and FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		return false
	var ok := file.store_string(data)
	file.flush()
	ok = ok and file.get_error() == OK
	file.close()
	return ok and Slot.read_text(path,LIMIT) == data
