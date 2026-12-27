extends SceneTree
# Geometry-only regression for field meshes. Does not measure Pixel frames.
# Also runs on dev.3 as an external --script path with -- measure.
func _initialize() -> void:
	var compare := "measure" in OS.get_cmdline_user_args()
	var peak := Vector3.ZERO
	var mean := Vector3.ZERO
	var checks := 0
	var anchors := 0
	for kind: StringName in [&"oak", &"birch", &"ash", &"pine"]:
		for v in 6:
			var far := VDZone.mesh(&"forest",kind,v,2)
			var ref := far.get_aabb()
			var points := far.surface_get_arrays(1)
			for lod in 2:
				var mesh := VDZone.mesh(&"forest",kind,v,lod)
				var box := mesh.get_aabb()
				var delta := Vector3(absf(box.end.y-ref.end.y),absf(box.size.x-ref.size.x),absf(box.size.z-ref.size.z))
				peak = peak.max(delta)
				mean += delta
				checks += 1
				if compare:
					continue
				assert(delta.length() < .0001 and box.position.y < -.12)
				var data := mesh.surface_get_arrays(1)
				# Every distant tip, its wind weight and palette colour must
				# be represented in both finer tiers. Index by quantized point.
				var table := {}
				for i in data[Mesh.ARRAY_VERTEX].size():
					var key: Vector3 = data[Mesh.ARRAY_VERTEX][i]
					table[key.snappedf(.0001)] = i
				for i in points[Mesh.ARRAY_VERTEX].size():
					var key: Vector3 = points[Mesh.ARRAY_VERTEX][i]
					var j: int = table.get(key.snappedf(.0001),-1)
					assert(j >= 0, str(kind, v, lod, key))
					assert(points[Mesh.ARRAY_TEX_UV][i].is_equal_approx(data[Mesh.ARRAY_TEX_UV][j]))
					assert(points[Mesh.ARRAY_COLOR][i].is_equal_approx(data[Mesh.ARRAY_COLOR][j]))
					anchors += 1
	print("BOUGH25 ", checks, " near/far comparisons · (height,width,depth) m mean ", mean/checks, " max ",peak," · matched anchors ",anchors)
	quit()
