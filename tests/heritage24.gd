extends "res://tests/migration17.gd"
# Reuse the full read -> migrate -> previous copy -> load and compare checks.
func run()->void:
	var paths:=OS.get_cmdline_user_args()
	assert(paths)
	for folder in paths:
		checked=0
		for needs in 3:
			for wildlife in 3:
				var slot:=Save.new(folder.path_join("world-%d-%d.json"%[needs,wildlife]))
				check(slot,needs,wildlife)
		print("Heritage24 · ",folder.get_file()," · ",checked,"/9")
		if checked!=9:
			quit(1)
			return
	quit()
