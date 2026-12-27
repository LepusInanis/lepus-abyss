extends RefCounted
## One opaque surface per pickup. The contents determine a bounded mesh key,
## never the world drop id or quantity. No interaction or physics in this layer.
static func kind(items: Dictionary) -> String:
	for k in ["wood","ash","ore","copper_ore","stone","meat"]:
		if k in items:return k
	return "goods"

static func build(key: String) -> ArrayMesh:
	var m:=VDMesh.new(2207)
	match key:
		"wood","ash":
			var bark:=Color("935536") if key=="wood" else Color("928576")
			for center:Vector3 in [Vector3(0,.087,.095),Vector3(.039,.087,-.095),Vector3(-.02,.226,0)]:
				var a:=center-Vector3.RIGHT*.35
				var b:=center+Vector3.RIGHT*.35
				m.tube([a,b],.094,8,bark.darkened(.15),bark)
				for tip:Vector3 in [a,b]:
					var step:=(tip-center).normalized()*.005
					m.tube([tip,tip+step],.077,8,Color("de9e5c"),Color("efbf80"))
					m.tube([tip+step,tip+step*2],.046,7,Color("ae7145"),Color("d08b52"))
			for x:float in [-.19,.19]:
				var loop:Array=[]
				for p:Vector2 in [Vector2(.092,-.006),Vector2(.185,.045),Vector2(.192,.122),Vector2(.085,.292),Vector2(0,.325),Vector2(-.085,.292),Vector2(-.192,.122),Vector2(-.185,.045),Vector2(-.092,-.006),Vector2(.092,-.006)]:
					loop.append(Vector3(x,p.y,p.x))
				m.tube(loop,.016,5,Color("d5ac65"),Color("fcdb96"))
		"ore","stone","copper_ore":
			var vein:=Color("ef8b45") if key=="copper_ore" else Color("c9d4db")
			for p:Vector3 in [Vector3(-.16,.071,.07),Vector3(.105,.07,.13),Vector3(.02,.073,-.115),Vector3(0,.177,.01)]:
				m.rock(p,Vector3(.18,.13,.15),0,Color("514858"),Color("94919a"))
				if key!="stone":m.rock(p+Vector3(.055,.078,.025),Vector3(.081,.072,.099),0,vein.darkened(.23),vein)
		_:
			var hide:=Color("a54b43" if key=="meat" else "957353")
			m.lathe(Vector3.ZERO,[Vector2(0,.14),Vector2(.09,.20),Vector2(.20,.19),Vector2(.32,.063),Vector2(.40,.12),Vector2(.37,0)],10,hide.darkened(.3),hide)
			m.tube([Vector3.UP*.29,Vector3.UP*.338],.105,9,Color("c88b4b"),Color("ffd587"))
	return m.commit(null,VDMaterials.get_set(&"B").lit)
