extends RefCounted
## Sculpt in local millimetres, fold into the actor's single opaque skin.
## No second material, skeleton, transparent decals or per-frame rebuild.
var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var tags := PackedVector2Array()
var tex := PackedVector2Array()
var indices := PackedInt32Array()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var tangents := PackedFloat32Array()
var tangent := false
var origin := Vector3.ZERO
var bind := {}
var joint := 0
var other := 0
var blend := 0.
var region := 2
var level := 0
var old := 0
var added := PackedInt32Array()

func begin(a:Array, skin:Skin, base:float, lod:int) -> void:
	points=a[Mesh.ARRAY_VERTEX]
	normals=a[Mesh.ARRAY_NORMAL]
	colors=a[Mesh.ARRAY_COLOR]
	tags=a[Mesh.ARRAY_TEX_UV2]
	tex=a[Mesh.ARRAY_TEX_UV]
	indices=a[Mesh.ARRAY_INDEX]
	bones=a[Mesh.ARRAY_BONES]
	weights=a[Mesh.ARRAY_WEIGHTS]
	tangent=a[Mesh.ARRAY_TANGENT]!=null
	if tangent:tangents=a[Mesh.ARRAY_TANGENT]
	for j in skin.get_bind_count():bind[String(skin.get_bind_name(j))]=j
	joint=bind.head
	origin=Vector3.UP*base
	level=lod
	old=points.size()

func end(a:Array)->void:
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV2]=tags
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_INDEX]=indices
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
	if tangent:a[Mesh.ARRAY_TANGENT]=tangents

func push(p:Vector3,n:Vector3,c:Color,tile:=62)->void:
	points.append(origin+p*.001)
	normals.append(n.normalized())
	colors.append(c)
	tags.append(Vector2(region,0)/16.)
	tex.append(Vector2(tile%8+.44,7-floorf(tile/8.)+.46)/8.)
	bones.append(joint)
	bones.append(other)
	bones.append(0)
	bones.append(0)
	weights.append(1.-blend)
	weights.append(blend)
	weights.append(0.)
	weights.append(0.)
	if tangent:
		var side:=n.cross(Vector3.UP if absf(n.y)<.94 else Vector3.RIGHT).normalized()
		tangents.append(side.x)
		tangents.append(side.y)
		tangents.append(side.z)
		tangents.append(1.)

# Vertices advance along +x, then +y. Face outwards toward +z.
func grid(first:int,w:int,h:int,rev:=false,wrap:=false)->void:
	for j in h-1:
		for k in (w if wrap else w-1):
			var a:=first+j*w+k
			var b:=first+j*w+(k+1)%w
			if rev:
				var t:=a
				a=b
				b=t
			indices.append(a)
			indices.append(a+w)
			indices.append(b)
			indices.append(b)
			indices.append(a+w)
			indices.append(b+w)
