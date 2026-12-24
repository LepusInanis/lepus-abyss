extends SceneTree
const LIMITS:={"oak":[3800,1400,600],"pine":[2000,700,250],"birch":[3600,1600,900],"ash":[2800,1200,680]}
func _initialize()->void:
	var materials:={}
	for kind:StringName in [&"oak",&"birch",&"ash",&"pine"]:
		var maximum:=[0,0,0]
		for variant in 6:
			var previous:=10000
			for level in 3:
				var mesh:=VDZone.mesh(&"forest",kind,variant,level)
				assert(mesh and mesh.get_surface_count()==2)
				var tris:=0
				for surface in 2:
					var count:=mesh.surface_get_array_index_len(surface)
					assert(count>0 and count%3==0)
					tris+=count/3
					materials[mesh.surface_get_material(surface)]=true
					var data:=mesh.surface_get_arrays(surface)
					for point:Vector3 in data[Mesh.ARRAY_VERTEX]:
						assert(point.is_finite())
					for uv:Vector2 in data[Mesh.ARRAY_TEX_UV]:
						assert(uv.is_finite())
				assert(tris<previous, str(kind,variant,level,tris,previous))
				previous=tris
				maximum[level]=maxi(maximum[level],tris)
		print("TIMBER21 ",kind," maxima ",maximum)
		for i in 3:assert(maximum[i]<=LIMITS[kind][i])
	assert(materials.size()==2)
	print("TIMBER21 OK ",VDNature.cache_size()," meshes")
	quit()
