extends RefCounted
## Append to Body once, before its immutable slider snapshot. All measurements
## relative to hip height. No separate shoe shell, cap or additional draw call.
var v: PackedVector3Array
var n: PackedVector3Array
var uv: PackedVector2Array
var tags: PackedVector2Array
var c: PackedColorArray
var j: PackedInt32Array
var w: PackedFloat32Array
var tris: PackedInt32Array
var lod: int
var count: int
var prev := -1
var shin: int
var foot: int
var side: int
var unit: float
var x: float
var race: String
var coat: Color
var light: Color
var tile: int
var lepus: bool
var drake: bool
var wide: float
var reach: float
var seams: Array[Vector2i]=[]

func fit(a: Array, sk: Skeleton3D, skin: Skin, species: String, dyes: Array, bare: bool, worn: Array, level: int, female: bool, cloth: Dictionary) -> void:
	v=a[Mesh.ARRAY_VERTEX]
	n=a[Mesh.ARRAY_NORMAL]
	uv=a[Mesh.ARRAY_TEX_UV]
	tags=a[Mesh.ARRAY_TEX_UV2]
	c=a[Mesh.ARRAY_COLOR]
	j=a[Mesh.ARRAY_BONES]
	w=a[Mesh.ARRAY_WEIGHTS]
	tris=a[Mesh.ARRAY_INDEX]
	var original:=v.size()
	var first:=tris.size()
	var bind:={}
	for b in skin.get_bind_count():
		bind[skin.get_bind_name(b)]=b
	lod=level
	race=species
	lepus=race=="lepus"
	drake=race=="draconid"
	wide=(1.08 if lepus else 1.17 if drake else 1.)*(.95 if female else 1.)
	reach=1.32 if lepus else 1.14 if drake else 1.
	count=[24,16,12,8][lod]
	unit=sk.get_bone_global_rest(sk.find_bone("hips")).origin.y
	var knee:=sk.get_bone_global_rest(sk.find_bone("lower_leg_l")).origin/unit
	# The leg ends on a split UV seam. Reuse the exact vertices, including
	# their skin and seam weld. Feed the continuation into the same normal pass.
	var cuffs:={}
	for i in original:
		if absf(v[i].y-.44*unit)<.0001 and roundi(tags[i].x*16)==8 and roundi(tags[i].y*16)==2:
			var sign_x:=signi(roundi(v[i].x*100.))
			if not cuffs.has(sign_x):cuffs[sign_x]=i
	x=knee.x
	coat=dyes[7]
	light=dyes[8]
	for sign_x:int in [-1,1]:
		side=sign_x
		var suffix:="_l" if side==1 else "_r"
		shin=bind["lower_leg"+suffix]
		foot=bind["foot"+suffix]
		prev=cuffs[side]
		var boots:bool="Boots" in worn
		var skin_tile:=60 if lepus else 62
		tile=skin_tile if bare else 56
		var tint:Color=coat if bare else dyes[2]
		var ankle:=(.0 if not drake else -.056)
		if "Greaves" in worn:ankle*=.4
		# Match the final ring of the actual Breeches leg at all four LODs.
		var z:=knee.z*.9864
		var seam_start:=tris.size()
		var next:=v.size()
		row(.414,lerpf(x*.43/wide,.061,.58),z-.058,z+.062,tint)
		row(.374,lerpf(x*.43/wide,.067,.84),-.065+z*.56,.065+z*.56,tint)
		for i in range(next,v.size()):
			cloth.weld[i]=i-int((i-next)%(count+1)==count)*count
		cloth.faces.append_array(tris.slice(seam_start))
		if boots and "armor.sandals" not in worn:
			var metal:bool="armor.sabatons" in worn
			tile=30 if metal else 57
			if "armor.laces" in worn:
				var tie:=Color("d4b070")
				var laces:=Color("574137")
				row(.351,.069,-.069,.082,laces)
				for k in 4:
					var f:=k/4.
					var h:=.333-.032*k
					row(h,.071-f*.024,-.071+ankle*f,.086+ankle*f-.027*f,tie)
					row(h-.014,.069-f*.024,-.073+ankle*f,.087+ankle*f-.027*f,laces)
				row(.198,.054,-.070+ankle,.052+ankle,tie)
				row(.175,.052,-.066+ankle,.05+ankle,laces)
				sole(ankle,laces,tie,laces.darkened(.4),false)
				continue
			shoe(ankle,Color("c2d0db") if metal else dyes[3],dyes[4],metal)
			continue
		row(.332,.061,-.064+ankle*.31,.069+ankle*.31,tint)
		row(.277,.050,-.064+ankle*.68,.048+ankle*.68,tint)
		row(.214,.037,-.059+ankle,.036+ankle,tint)
		if not bare:
			row(.191,.040,-.064+ankle,.037+ankle,tint.darkened(.34))
			row(.184,.036,-.059+ankle,.035+ankle,tint.darkened(.5))
		tile=skin_tile
		if drake:
			row(.177,.041,-.117,-.015,coat)
			row(.15,.048,-.100,.046,coat)
			row(.121,.051,-.068,.104,coat)
		else:
			row(.164,.033,-.055,.037,coat)
			row(.13,.039,-.057,.049,coat)
			row(.11,.042,-.064,.064,coat)
		var sandals:bool="armor.sandals" in worn
		if sandals:
			tile=57
			row(.107,.055,-.065,.104,dyes[3])
			row(.096,.055,-.062,.116,dyes[4])
			tile=skin_tile
		var ball:=.164*reach
		var heel:=-.042 if drake else -.078
		row(.085,.045,heel+.009,ball*.65,coat)
		row(.064,.052,heel,ball*.86,coat)
		var pad:=coat.lerp(light,.34 if lepus else .16)
		row(.044,.064,heel,ball,pad)
		if sandals:
			tile=57
			pad=Color("805037")
			row(.026,.077,heel-.003,ball+.086,dyes[4])
			row(.015,.078,heel-.003,ball+.09,pad)
			row(.002,.076,heel,ball+.088,pad.darkened(.2))
			tile=skin_tile
		else:
			row(.025,.063,heel+.003,ball*1.04,pad)
			row(.009,.052,heel+.012,ball*.96,pad)
			row(.002,.036,heel+.026,ball*.89,pad.darkened(.07))
		cap()
		var digits:=3 if drake else 4 if lepus else 5
		for toe in digits:
			digit(toe,digits,ball)
	# Normals come from the actual sculpt, with UV seam duplicates welded.
	for k in range(first,tris.size(),3):
		var i:=tris[k]
		var b:=tris[k+1]
		var e:=tris[k+2]
		var normal:=(v[e]-v[i]).cross(v[b]-v[i])
		n[i]+=normal
		n[b]+=normal
		n[e]+=normal
	for seam in seams:
		n[seam.x]+=n[seam.y]
		n[seam.y]=n[seam.x]
	for i in range(original,v.size()):
		n[i]=n[i].normalized()
	if a[Mesh.ARRAY_TANGENT]!=null:
		var tangent:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
		tangent.resize(v.size()*4)
		for i in range(original,v.size()):
			var axis:=Vector3.RIGHT.slide(n[i])
			if axis.length_squared()<.001:axis=Vector3.UP.slide(n[i])
			axis=axis.normalized()
			for k in 3:tangent[i*4+k]=axis[k]
			tangent[i*4+3]=1.
		a[Mesh.ARRAY_TANGENT]=tangent
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=tags
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_BONES]=j
	a[Mesh.ARRAY_WEIGHTS]=w
	a[Mesh.ARRAY_INDEX]=tris

func vertex(p:Vector3,tint:Color,u:float,t:float)->void:
	var ankle:=1.-smoothstep(.082,.172,p.y)
	v.append(Vector3((x+p.x)*side,p.y,p.z)*unit)
	n.append(Vector3.ZERO)
	uv.append((Vector2(tile%8,7-tile/8)+Vector2(.08+.84*u,.05+.90*t))/8.)
	tags.append(Vector2.ZERO)
	if drake and tile==62:
		tint=tint.darkened(.13*(1.-smoothstep(.0,.22,absf(p.y-.17))))
	c.append(tint)
	j.append_array(PackedInt32Array([shin,foot,0,0]))
	w.append_array(PackedFloat32Array([1.-ankle,ankle,0.,0.]))

func stitch(start:int,steps:int,toe:=false)->void:
	seams.append(Vector2i(start,start+steps))
	if prev>=0:
		for i in steps:
			var a:=prev+i
			var b:=start+i
			if (side>0)!=toe:
				tris.append_array(PackedInt32Array([b,a,a+1,b+1,b,a+1]))
			else:
				tris.append_array(PackedInt32Array([b,a+1,a,b,b+1,a+1]))
	prev=start

func cap()->void:
	for i in range(1,count-1):
		tris.append_array(PackedInt32Array([prev,prev+i+int(side<0),prev+i+int(side>0)]))

func row(y:float,width:float,back:float,front:float,tint:Color,boot:=false)->void:
	var start:=v.size()
	for i in count+1:
		var a:=TAU*(i%count)/count-PI*.25
		var axis:=cos(a)
		var out:=sin(a)
		var down:=y
		var toe:=smoothstep(.07,.205,front)
		# Heel narrower than forefoot, inner arch lifted above the ground.
		var z:=lerpf(back,front,(axis+1.)*.5)
		var breadth:=out
		var shade:=tint
		if toe>0:
			breadth*=lerpf(1.,.84+.26*axis+.17*axis*axis,toe)
			if boot:
				breadth=signf(breadth)*pow(absf(breadth),.70)
				down+=.012*smoothstep(.12*reach,.21*reach,z)
				down+=.017*(1.-smoothstep(.0,.055,absf(z-.027)))*(1.-smoothstep(.01,.07,y))
				if drake and axis>.28 and y>.044:shade=shade.lerp(Color("a37d4c"),.52)
			else:
				var arch:=(1.-smoothstep(.0,.094,absf(z-.035)))*(1.-smoothstep(.0,.064,y))
				down+=arch*(.014-.010*out)
				if not lepus and not drake:z-=.022*maxf(0.,out)*toe
				if drake:shade=tint.lerp(light,.26*smoothstep(.2,.92,axis))
		elif drake:
			shade=tint.darkened(.14*smoothstep(.2,.88,absf(out)))
		vertex(Vector3(breadth*width*wide,down,z),shade,float(i)/count,clampf(.75-y*1.6+z*.67,.0,1.))
	stitch(start,count)

func digit(index:int,digits:int,ball:float)->void:
	var spread:=(float(index)/(digits-1)-.5)*2.
	var radius:=.031 if drake else .023 if lepus else .016-index*.00155
	var base:float=spread*.045 if drake or lepus else [-.044,-.017,.006,.026,.044][index]
	var end:=ball+(.089-.021*absf(spread) if drake else .075-.028*absf(spread) if lepus else .064-.003*index-.003*index*index)
	var start:=ball*(.50-.14*absf(spread))
	var loops:int=[10,8,6,5][lod]
	var section:=[0.,.37,.61,.83,.95,1.]
	var girth:=[1.20,1.10,.98,.95,.64,.14]
	if drake:
		section.append_array([1.17,1.36,1.49])
		girth=[1.27,1.11,.97,.78,.65,.50,.38,.21,.025]
	prev=-1
	for k in section.size():
		if lod>=2 and k in [1,4,6]:continue
		var t:float=section[k]
		var width:float=radius*girth[k]
		var at:=v.size()
		var bend:=smoothstep(1.,1.53,t)
		var h:=radius*(1.09+.26*sin(t*PI))+.004-bend*.017+.006*(1.-smoothstep(.6,.88,t))
		var mid:=base*wide*(.69+minf(t,1.)*(.69 if drake else .39))
		for i in loops+1:
			var a:=TAU*(i%loops)/loops
			var top:=sin(a)
			var tint:=coat.lerp(light,(.38 if lepus else .11)*smoothstep(.1,.85,t))
			if drake and t>=1.:
				tint=Color("83563c").lerp(Color("ffdf9b"),smoothstep(.95,1.37,t))
			elif not drake and not lepus and top>.60 and t>.61:
				tint=coat.lerp(Color("f8c8b5"),.48)
			var p:=Vector3(mid+cos(a)*width,maxf(.002,h+top*width),lerpf(start,end,t))
			vertex(p,tint,float(i)/loops,.46+t*.22)
		stitch(at,loops,true)
	# The terminal section has finite width even at the lowest LOD.
	# Close the exposed disk in the same winding as the adjoining sleeve.
	for i in range(1,loops-1):
		tris.append_array(PackedInt32Array([prev,prev+i+int(side>0),prev+i+int(side<0)]))

func shoe(ankle:float,leather:Color,trim:Color,metal:bool)->void:
	var hide:=leather if metal else leather.lerp(Color("914931"),.46)
	var border:=hide.lerp(trim,.85)
	var welt:=hide.darkened(.46)
	var cuff:=.322 if drake else .348 if lepus else .34
	row(cuff+.018,.071,-.067,.090,welt)
	row(cuff+.012,.078,-.074,.096,border)
	row(cuff,.078,-.075,.096,hide.lightened(.16))
	row(cuff-.03,.071,-.070,.089,hide)
	row(.274,.062,-.071+ankle*.66,.065+ankle*.66,hide)
	if lepus:
		row(.253,.061,-.078,.073,border)
		row(.235,.059,-.076,.071,hide)
	row(.213,.048,-.064+ankle,.052+ankle,hide.darkened(.24))
	row(.203,.055,-.074+ankle,.059+ankle,welt)
	row(.194,.055,-.073+ankle,.058+ankle,border)
	row(.174,.052,-.068+ankle,.055+ankle,welt)
	sole(ankle,hide,border,welt,metal)

func sole(ankle:float,hide:Color,border:Color,welt:Color,metal:bool)->void:
	row(.164,.049,-.069+ankle,.057+ankle,hide)
	var heel:=-.087 if not drake else -.095
	var end:=.237*reach
	row(.131,.054,heel,.089,hide)
	row(.100,.061,heel,.148*reach,hide,true)
	if metal:
		row(.091,.072,heel,end*.817,border,true)
		row(.084,.071,heel,end*.896,welt,true)
		end*=1.08
	row(.081,.067,heel,end*.908,hide,true)
	row(.057,.073,heel,end,hide.darkened(.10),true)
	row(.035,.073,heel,end,hide.darkened(.24),true)
	row(.031,.078,heel-.005,end+.004,border,true)
	row(.025,.079,heel-.005,end+.005,welt,true)
	row(.006,.079,heel-.004,end+.004,welt,true)
	row(.001,.074,heel,end,welt.darkened(.22),true)
	cap()
