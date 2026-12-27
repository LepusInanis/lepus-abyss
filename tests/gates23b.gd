extends SceneTree
# Confirm that the renderer keeps a shadow caster and restores the original
# mode and lantern once the camera clears either half of the masonry.
const Main:=preload("res://main.gd")
func _initialize()->void:run.call_deferred()

func run()->void:
	var app:=Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://crossing23b.json")
	var g:=Main.Journey.new("Мосты",7,true)
	g.guide.configure(false)
	g.position=g.island.land.GATE
	g.island.stream_around(g.position)
	app.start(g)
	await process_frame
	app.scene.update_view(0,false)
	var terrain:=app.scene.terrain
	var base:=g.island.point(g.position)
	assert(terrain.gate_parts.has(base))
	terrain.gate_view(base,Vector3.UP)
	var lintel:Array=terrain.gate_parts[base]
	assert(lintel[3] and lintel[0].get_ref().cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	var face:MeshInstance3D=lintel[0].get_ref().get_node("Sightline")
	assert(face.visible and face.mesh==lintel[0].get_ref().mesh and face.cast_shadow==0)
	assert(not lintel[4].get_ref().visible)
	for side:int in [-1,1]:
		terrain.gate_view(base,Vector3(0,.42,side).normalized())
		var tower:Array=terrain.gate_parts[base+Vector3(0,0,2*side)]
		assert(tower[3] and not terrain.gate_parts[base-Vector3(0,0,2*side)][3])
		terrain.gate_view(base+Vector3.RIGHT*4.,Vector3.UP)
		assert(not tower[3] and tower[0].get_ref().cast_shadow==tower[1])
		assert(not lintel[3] and lintel[4].get_ref().visible and lintel[0].get_ref().cast_shadow==lintel[1])
		assert(not face.visible)
	print("Gate · lintel, lantern, both sight lines, shadows and restore OK")
	app.free()
	quit()
