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
static func seams(a: Array, hips: float, waist: float, female: bool, color: Color, drake:=false) -> PackedInt32Array:
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var splits := {}
	var old := v.size()
	var copy := PackedInt32Array()
	var edges:={}
	if drake:color=Color("21354b")

	for off in range(0,ids.size(),3):
		var k := ids[off]
		if roundi(tags[k].x*16)!=8:continue
		var y := minf(v[k].y,minf(v[ids[off+1]].y,v[ids[off+2]].y))
		if roundi(tags[k].y*16)==2:
			if y<hips*.736:continue
		elif roundi(tags[k].y*16)==1 and female:
			# Cut the fitted top on the same station on every LOD even
			# where the neckline descends. UVs were laid out before bending.
			var lo:=1.
			var hi:=.0
			for corner in 3:
				var station:=fposmod(uv[ids[off+corner]].y*8.,1.)
				lo=minf(station,lo)
				hi=maxf(station,hi)
			if lo<.292 or hi>.72:continue
		else:continue
		for j in 3:
			var src:=ids[off+j]
			var dst:=ids[off+(j+1)%3]
			var edge:=Vector2i(mini(src,dst),maxi(src,dst))
			if edges.has(edge):edges.erase(edge)
			else:edges[edge]=Vector2i(src,dst)
		for j in 3:
			var src:=ids[off+j]
			if not splits.has(src):
				splits[src]=old+copy.size()
				copy.append(src)
			ids[off+j]=splits[src]
	# Sew the rolled edge to the skin ring, including the cap of each
	# armhole. Keep the skin influences identical on either side of the hem.
	for pair:Vector2i in edges.values():
		var x:int=splits[pair.x]
		var y:int=splits[pair.y]
		ids.append_array(PackedInt32Array([x,pair.x,y,y,pair.x,pair.y]))
	a[Mesh.ARRAY_INDEX]=ids
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
		if a[channel]==null:continue
		var data:Variant=a[channel]
		var stride:int=data.size()/old
		data.resize((old+copy.size())*stride)
		for n in copy.size():
			for j in stride:
				data[(old+n)*stride+j]=data[copy[n]*stride+j]
			if channel==Mesh.ARRAY_VERTEX or channel==Mesh.ARRAY_COLOR:
				var p:=v[copy[n]]
				var top:=roundi(tags[copy[n]].y*16.)==1
				var u:=absf(p.x)/waist
				var t:=p.y/(waist if top else hips)
				var radius:=1.-smoothstep(.0,.027,absf(t-.765-.022*(u/.113-.91)))
				var station:=fposmod(uv[copy[n]].y*8.,1.)
				var seam:float=1.-smoothstep(.0,.021,minf(absf(station-.2933),absf(station-.7173))) if top else radius
				var fold:=.0
				if top:
					var crossover:=absf(p.x/waist-(station-.484)*.46)
					fold=.81*smoothstep(.107,.188,u)+.41*(1.-smoothstep(.006,.037,crossover))
				else:
					fold=smoothstep(.121,.215,u)
				if channel==Mesh.ARRAY_VERTEX:
					var center:=.115*hips*signf(p.x)*(1.-smoothstep(.83,.941,t)) if not top else 0.
					var out:=Vector3(p.x-center,0,p.z).normalized()
					data[old+n]=p+out*(.004+.0016*fold+.0027*seam)
				else:
					var trim:=Color("ebb86d") if drake else Color("e6c6a9")
					var inset:=Color("348d90") if drake else Color("91719c")
					var cloth:=color.lerp(inset,.84*fold).lerp(trim,.84*seam)
					if top:
						var knot:=absf(station-.674)+1.29*u
						cloth=cloth.lerp(trim,1.-smoothstep(.024,.068,knot))
					if not top:cloth=cloth.darkened(.16)
					data[old+n]=cloth
			if channel==Mesh.ARRAY_TEX_UV:
				var at:Vector2=data[old+n]*8.
				data[old+n]=(at-at.floor())/8.
		a[channel]=data
	return copy
