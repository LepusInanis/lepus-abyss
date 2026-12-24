extends RefCounted
## Replacement fabric follows the fitted body. Split vertex colour boundaries
## along whole rings. No translucent overlay, second skeleton or per-frame work.
static func trim(a: Array, bare: bool, boots: bool, gloves: bool, waist: float) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for off in range(0,ids.size(),3):
		var k := ids[off]
		var zone := roundi(tags[k].x*16.)
		var dye := roundi(tags[k].y*16.)
		var tile := floori(uv[k].x*8)+8*(7-floori(uv[k].y*8))
		var leg := v[k].y<.54*waist
		if bare:
			if zone==8 and dye in [0,4]:continue # belt
			if zone==10 and dye!=7:continue # scarf, gem and harness
			if zone==11 and dye==4:continue
			if zone==0 and not leg and not gloves and tile in [6,11]:continue
		if not boots and zone==0 and leg and tile in [6,10,14]:continue
		for j in 3:keep.append(ids[off+j])
	a[Mesh.ARRAY_INDEX]=keep

# Give the neutral costume a clean hem. Duplicate boundary vertices only,
# including their skin influences. Original arrays remain shared across actors.
static func seams(a: Array, hips: float, waist: float, female: bool, color: Color) -> void:
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var splits := {}
	var old := v.size()
	var copy := PackedInt32Array()
	for off in range(0,ids.size(),3):
		var k := ids[off]
		if roundi(tags[k].x*16)!=8:continue
		var y := (v[k].y+v[ids[off+1]].y+v[ids[off+2]].y)/3.
		if roundi(tags[k].y*16)==2:
			if y<hips*.747:continue
		elif roundi(tags[k].y*16)!=1 or not female or y<waist*1.066:
			continue
		for j in 3:
			var src:=ids[off+j]
			if not splits.has(src):
				splits[src]=old+copy.size()
				copy.append(src)
			ids[off+j]=splits[src]
	a[Mesh.ARRAY_INDEX]=ids
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
		if a[channel]==null:continue
		var data:Variant=a[channel]
		var stride:int=data.size()/old
		data.resize((old+copy.size())*stride)
		for n in copy.size():
			for j in stride:
				data[(old+n)*stride+j]=data[copy[n]*stride+j]
			if channel==Mesh.ARRAY_COLOR:
				var y:=v[copy[n]].y
				data[old+n]=color.lightened(.2) if absf(y-hips*.747)<.023 or absf(y-waist*1.066)<.018 else color
			if channel==Mesh.ARRAY_TEX_UV:
				var at:Vector2=data[old+n]*8.
				data[old+n]=(at-at.floor())/8.
		a[channel]=data
