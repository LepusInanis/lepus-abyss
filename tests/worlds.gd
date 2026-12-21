extends SceneTree

const Worlds := preload("res://modules/core/worlds.gd")
const Slot := Worlds.Slot
var failures := 0
var checks := 0

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)

func _initialize() -> void:
	var path := "user://slot-tests-%08x.json" % randi()
	var original := Slot.new(path)
	var fixture := "res://tests/fixtures/island-v1.json"
	DirAccess.copy_absolute(ProjectSettings.globalize_path(fixture),original.path)
	var worlds := Worlds.new(original)
	check(worlds.current() == original and worlds.entries.size() == 1,"discover legacy")
	var doc := Worlds.portable(original)
	var first := worlds.receive(doc)
	check(first != null and first.path != original.path and first.read_game().island.version == 1,"v1 portable")
	var state := Slot.new("res://tests/fixtures/island-v2.json").read_game()
	var second := worlds.create(state)
	check(second != null and second.read_game().site.parts.size() == 3,"v2 buildings")
	var wood: int = state.inventory.wood
	state.inventory.wood += 5
	check(second.write(state) == OK and second.write(state) == OK,"save twice")
	var old := worlds.copy(second,true)
	check(old.read_game().inventory.wood == wood,"preserve previous version on identical writes")
	check(second.read_game().inventory.wood == wood+5,"restore as copy")
	var copy := worlds.copy(second,false)
	check(copy.path != second.path and copy.read_game().island.key == state.island.key,"independent equal seeds")
	worlds = Worlds.new(original)
	check(worlds.current().path == copy.path and worlds.entries.size() == 5,"restart selection")
	var file := copy.path + ".transfer"
	var transfer := Worlds.portable(copy)
	check(Worlds.export_file(file,transfer),"write portable file")
	check(not Worlds.export_file(file,doc),"no overwrite")
	var imported := worlds.import_file(file)
	check(imported != null and Worlds.portable(imported) == transfer,"portable round trip")
	check(worlds.receive(transfer.replace("Маяк","маяк")) == null,"bad hash")
	check(worlds.receive(transfer.left(-3)) == null,"truncated")
	for bad: String in ['{"version":99,"generator":1}',"[]",Slot.serialize(state).replace('"wood":11','"wood":-1')]:
		var forged := JSON.stringify({"format":Worlds.FORMAT,"sha256":bad.sha256_text(),"payload":bad})
		check(worlds.receive(forged) == null,"semantic check %s" % bad.left(30))
	check(worlds.receive("x".repeat(Worlds.LIMIT+1)) == null,"oversized")
	worlds.refresh()
	check(worlds.entries.size() == 6 and Slot.read_text(original.path) == Slot.read_text(fixture),"original intact")
	DirAccess.remove_absolute(second.path)
	worlds.refresh()
	check(worlds.entries.size() == 6 and second.read_game() != null and second.recovered,"orphan backup")
	check(second.write(state) == OK and second.read_game().inventory.wood == wood+5,"repaired")
	var migrated := worlds.import_file("res://tests/fixtures/portable-030.json")
	check(migrated!=null,"0.3.0 exported envelope")
	if migrated:
		var previous := migrated.read_game()
		check(previous.site.parts.size()==3 and previous.garden.plots.size()==1 and previous.inventory.trout==1,"0.3.0 settlement and fish")
		check(previous.vitals.mode==0 and previous.encounter.mode==0 and previous.ecology.animals.size()==39,"safe migration")
		var missing := JSON.parse_string(Slot.serialize(previous)) as Dictionary
		missing.erase("wildlife")
		check(not migrated.decode_text(JSON.stringify(missing)),"incomplete v3")
	DirAccess.remove_absolute(original.path)
	for filename in DirAccess.get_files_at(worlds.directory):
		DirAccess.remove_absolute(worlds.directory.path_join(filename))
	DirAccess.remove_absolute(worlds.directory)
	print("%d slot checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
