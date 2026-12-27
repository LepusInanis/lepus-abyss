extends SceneTree
## Isolate four field meshes under the game lighting stack at 960x400.
## Distances drive actual LOD thresholds. Zoom widens for the far row.
const Field:=preload("res://modules/world/expedition.gd")
const Settings:=preload("res://modules/core/settings.gd")
const KINDS:=[&"birch",&"ash",&"pine",&"oak"]
var folder:String
var cam:=Camera3D.new()
var climate:Field.Climate
var holder:=Node3D.new()
var trees:Array[MeshInstance3D]=[]
var land:=Field.Island.new("Ива")
var frame:=0

func _initialize() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func take(level:int,distance:float,tag:String,angle:float=0.) -> void:
	var lod:=Field.tree_tier(level,distance)
	for i in trees.size():
		var mesh:=VDZone.mesh(&"forest",KINDS[i],2,lod)
		assert(mesh.get_surface_count()==2 and mesh.get_aabb().size.y>4.)
		trees[i].mesh=mesh
		if frame==0:
			var tris:=(mesh.surface_get_array_index_len(0)+mesh.surface_get_array_index_len(1))/3
			print(KINDS[i]," L",lod," tris ",tris)
		trees[i].rotation.y=angle
	cam.size=10.+distance*.31
	cam.position=Vector3(0,8.8+distance*.42,15.+distance*.38)
	cam.look_at(Vector3(0,4.,0))
	await RenderingServer.frame_post_draw
	var name:="f%03d"%frame if tag.is_empty() else tag
	assert(root.get_texture().get_image().save_jpg(folder.path_join(name+".jpg"),.92)==OK)
	if tag.is_empty():frame+=1

func run() -> void:
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	VDQuality.simulate_mobile=true
	root.add_child(holder)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	holder.add_child(cam)
	var grass:=MeshInstance3D.new()
	var ground:=PlaneMesh.new()
	ground.size=Vector2(180,180)
	var earth:=StandardMaterial3D.new()
	earth.albedo_color=Color("809457")
	ground.material=earth
	grass.mesh=ground
	holder.add_child(grass)
	for i in 4:
		var tree:=MeshInstance3D.new()
		trees.append(tree)
		tree.position.x=(i-1.5)*5.65
		holder.add_child(tree)
	for level in 4:
		var settings:=Settings.new()
		settings.quality=level
		settings.apply(root,Callable(),true)
		assert(root.msaa_3d==0 and is_equal_approx(root.scaling_3d_scale,Settings.SCALES[level]))
		climate=Field.Climate.new()
		holder.add_child(climate)
		climate.choice=1
		climate.setup(holder,mini(level,2),level)
		VDQuality.apply(null,climate.atmosphere.sun,mini(level,2))
		for style in 2:
			for night in 2:
				climate.sync(land,Vector2.ZERO,.02 if night else .48,style,night)
				await RenderingServer.frame_post_draw
				for d:float in [3.,11.5,19.]:
					await take(level,d,"%d-%d-%d-%d"%[level,style,night,int(d)])
				if level==3 and style==night:
					for i in 48:
						await take(level,11.2-8.7*cos(i*TAU/48.),"",i*TAU/48.)
		climate.free()
		await process_frame
	print("COPSE OK ",frame)
	holder.free()
	quit()
