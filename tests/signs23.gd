extends "res://tests/marks23.gd"
# Follow the same empty-handed route. Draw only occasional walking frames
# and capture final state changes at the two sites, including the live HUD.
func record()->void:
	frames+=1
	if frames%13==0:await process_frame

func still(n:int,_id:String)->void:
	frames+=n
	await process_frame

func portrait(id:String)->void:
	for i in 4:app.scene.update_view(.12,false)
	app.refresh_hud()
	if directory:
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_jpg(directory.path_join(id+".jpg"),.94)==OK)
	print("PLATE ",id," ",g.position)

func inspect_now()->void:
	var name_id:=g.contracts.field_near(g)
	var job:=g.contracts.field_case(g,name_id)
	assert(job)
	var keep:Vector3=app.scene.views[0]
	var near_gate:bool=name_id=="lantern" or not job.stage
	app.scene.views[0]=Vector3(49,31,6.6) if near_gate else Vector3(-45,64,7.8)
	var plate:="%s-%d"%[name_id,job.stage]
	await portrait(plate)
	app.command("nearby")
	assert(app.screen=="orders")
	await portrait(plate+"-question")
	app.command("inspection/%s/%d/%d"%[job.id,job.stage,job.solution])
	assert(g.contracts.rows[name_id].stage==job.stage+1 and app.screen=="play")
	await portrait(plate+"-resolved")
	if name_id=="lantern":
		var glass:MeshInstance3D=app.scene.terrain.posts[true].get_ref()
		assert(glass.material_override.albedo_color==Color("ffe07b"))
	app.scene.views[0]=keep
