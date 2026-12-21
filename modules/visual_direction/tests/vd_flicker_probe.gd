extends SceneTree
## Evidence for the house flicker report (TASK-ART-009C). Headless.
##   godot --headless --path <sandbox> --script res://modules/visual_direction/tests/vd_flicker_probe.gd
## 1. Coplanar overlaps: pairs of front faces lying in the same plane (z-fighting candidates) in
##    the building meshes, with their total area.
## 2. Occlusion replay: walks the hero around the house and the forge and records, per frame, the
##    see-through fade of the location, the "occluding" decision and how often it toggles.

func _initialize() -> void:
	var style := StringName(_arg("style", "B"))
	print("== 1. coplanar front faces (z-fighting candidates), style ", style)
	for kind in [&"house", &"forge", &"dock", &"garden", &"campfire"]:
		var parts := VDBuildings.get_parts(kind, style, 0)
		var ms := VDBuildings.meshes(parts, style)
		var r := coplanar(ms.mesh)
		if ms.roof:
			var r2 := coplanar(ms.roof)
			r.pairs += r2.pairs
			r.area += r2.area
			r.samples.append_array(r2.samples)
		print("%-10s pairs=%d overlap_area=%.3f m2 %s" % [kind, r.pairs, r.area, str(r.samples.slice(0, 3))])
	print("== 2. occlusion replay")
	var loc := VDLocation.new()
	loc.style = style
	loc.quality = VDQuality.MEDIUM
	root.add_child(loc)
	var cam := VDCamera.new()
	cam.target = loc.hero
	cam.distance = 21.0
	root.add_child(cam)
	await process_frame
	cam.snap()
	for route in routes():
		var log := await replay(loc, cam, route)
		print("%-26s frames=%d occluding_frames=%d toggles=%d fade_changes>0.2/frame=%d max_fade=%.2f %s" % [
			route.name, log.frames, log.occl, log.toggles, log.jumps, log.max_fade, log.note])
	quit()


func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.split("=")[1]
	return d


static func routes() -> Array:
	var h: Vector2 = VDLocation.PLACES[&"house"][0]
	var f: Vector2 = VDLocation.PLACES[&"forge"][0]
	return [
		{"name": "house: approach front", "pts": [h + Vector2(0.5, 9.0), h + Vector2(0.5, 3.3)]},
		{"name": "house: walk past east", "pts": [h + Vector2(4.2, 4.0), h + Vector2(4.2, -4.5)]},
		{"name": "house: behind (north)", "pts": [h + Vector2(4.5, -4.2), h + Vector2(-4.5, -4.2)]},
		{"name": "house: along the wall", "pts": [h + Vector2(-3.8, 3.2), h + Vector2(3.8, 3.2)]},
		{"name": "house: close behind", "pts": [h + Vector2(3.4, -2.9), h + Vector2(-3.4, -2.9)]},
		{"name": "house: zigzag at front", "pts": [h + Vector2(1.5, 3.6), h + Vector2(1.5, 2.9)], "zigzag": true},
		{"name": "forge: far behind", "pts": [f + Vector2(3.5, -3.6), f + Vector2(-3.5, -3.6)], "kind": &"forge"},
		{"name": "forge: close behind", "pts": [f + Vector2(3.0, -2.4), f + Vector2(-3.0, -2.4)], "kind": &"forge"},
	]


func replay(loc: VDLocation, cam: VDCamera, route: Dictionary) -> Dictionary:
	var pts: Array = route.pts
	var hero := loc.hero
	var out := {"frames": 0, "occl": 0, "toggles": 0, "jumps": 0, "max_fade": 0.0, "note": ""}
	var steps := 90
	var prev_occl := false
	var prev_fade := -1.0
	hero.position = Vector3(pts[0].x, VDLocation.height(pts[0].x, pts[0].y), pts[0].y)
	cam.snap()
	# fixed 60 Hz steps (headless frames have arbitrary delta) and a 1 s warm-up at the start
	var occ: VDOcclusion = loc.get(&"occlusion")
	if occ:
		occ.enabled = false
		await process_frame
		for w in 60:
			occ.update(1.0 / 60.0)
	for i in steps + 1:
		var k := float(i) / steps
		if route.get("zigzag", false):
			k = 0.5 + 0.5 * sin(float(i) * 0.35)   # small back-and-forth steps
		var p: Vector2 = (pts[0] as Vector2).lerp(pts[1], k)
		hero.position = Vector3(p.x, VDLocation.height(p.x, p.y), p.y)
		await process_frame
		if occ:
			occ.update(1.0 / 60.0)
		var s: Dictionary = loc.occlusion_state(route.get("kind", &"house")) if loc.has_method(&"occlusion_state") else _legacy_state(loc)
		out.frames += 1
		var occl: bool = s.occluding
		if occl:
			out.occl += 1
		if i > 0 and occl != prev_occl:
			out.toggles += 1
		if prev_fade >= 0.0 and absf(float(s.fade) - prev_fade) > 0.2:
			out.jumps += 1
		out.max_fade = maxf(out.max_fade, float(s.fade))
		prev_occl = occl
		prev_fade = float(s.fade)
	return out


## State of the 0.4.2 fade logic (house = first fadeable): target and current fade.
func _legacy_state(loc: VDLocation) -> Dictionary:
	var fd: Dictionary = loc._fadeables[0]
	var cam := root.get_camera_3d()
	var a := cam.global_position
	var b := loc.hero.global_position + Vector3(0, 0.9, 0)
	var box: AABB = fd.aabb
	var inside := box.has_point(loc.hero.global_position + Vector3(0, 0.2, 0))
	var hit: bool = box.grow(0.2).intersects_segment(a, b) != null
	return {"occluding": hit and not inside, "fade": fd.fade, "inside": inside}


## Front-facing coplanar overlaps inside one mesh (all surfaces).
static func coplanar(mesh: ArrayMesh) -> Dictionary:
	var tris := []
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var n := idx.size() if idx.size() > 0 else v.size()
		for i in range(0, n, 3):
			var a := v[idx[i]] if idx.size() > 0 else v[i]
			var b := v[idx[i + 1]] if idx.size() > 0 else v[i + 1]
			var c := v[idx[i + 2]] if idx.size() > 0 else v[i + 2]
			var nn := (c - a).cross(b - a)
			var ar := nn.length() * 0.5
			if ar < 1e-5:
				continue
			nn = nn.normalized()
			tris.append([a, b, c, nn, nn.dot(a), ar])
	var buckets := {}
	for i in tris.size():
		var t: Array = tris[i]
		var nn: Vector3 = t[3]
		var key := "%d,%d,%d,%d" % [roundi(nn.x * 50), roundi(nn.y * 50), roundi(nn.z * 50), roundi(float(t[4]) * 400)]
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(i)
	var pairs := 0
	var area := 0.0
	var samples := []
	for key in buckets:
		var l: Array = buckets[key]
		if l.size() < 2 or l.size() > 400:
			continue
		for x in l.size():
			for y in range(x + 1, l.size()):
				var ta: Array = tris[l[x]]
				var tb: Array = tris[l[y]]
				if absf(float(ta[4]) - float(tb[4])) > 0.002 or (ta[3] as Vector3).dot(tb[3]) < 0.999:
					continue
				var ov := _overlap(ta, tb)
				if ov > 1e-4:
					pairs += 1
					area += ov
					if samples.size() < 6:
						samples.append(((ta[0] + ta[1] + ta[2]) / 3.0).snapped(Vector3.ONE * 0.01))
	return {"pairs": pairs, "area": area, "samples": samples}


## Approximate overlap area of two coplanar triangles (polygon clipping in the plane).
static func _overlap(ta: Array, tb: Array) -> float:
	var n: Vector3 = ta[3]
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := n.cross(u)
	var pa := PackedVector2Array()
	var pb := PackedVector2Array()
	for k in 3:
		pa.append(Vector2((ta[k] as Vector3).dot(u), (ta[k] as Vector3).dot(w)))
		pb.append(Vector2((tb[k] as Vector3).dot(u), (tb[k] as Vector3).dot(w)))
	var inter := Geometry2D.intersect_polygons(pa, pb)
	var total := 0.0
	for poly in inter:
		var s := 0.0
		for k in poly.size():
			s += poly[k].cross(poly[(k + 1) % poly.size()])
		total += absf(s) * 0.5
	return total
