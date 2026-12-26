extends "res://tests/transects23.gd"
## Four compass headings through previously empty highlands, not selected
## from a creature registry. Count only real actors in the camera frustum.
func run()->void:
	var screen:=SubViewport.new()
	screen.size=Vector2i(640,360)
	root.add_child(screen)
	screen.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.far=68.
	lens.size=10.5
	var start:=Vector2(-572,-287)
	routes={"north":[start,start+Vector2.UP*132],"east":[start,start+Vector2.RIGHT*132],
		"south":[start,start+Vector2.DOWN*132],"west":[start,start+Vector2.LEFT*132]}
	for phrase:String in ["0","7","Полдень"]:
		for version in [6,7]:
			var g:=J.new(phrase,version,true)
			g.guide.configure(false)
			g.vitals.mode=0
			g.encounter.mode=2
			var wild:=Wildlife.new()
			root.add_child(wild)
			for key:String in routes:
				run_belt(g,key,.42,wild)
				await process_frame
			wild.free()
	screen.free()
	print("TRANSECTS ",totals)
	print("SPECIES ",count)
	print("PEAK AI ",near_peak,"/",far_peak," errors ",errors)
	quit(0 if not errors and totals["7-day"][7]>=20 else 2)
