extends RefCounted

const Facets := preload("res://modules/art/facets.gd")
const PINE := Color("d59955")
const EDGE := Color("81452e")
const METAL := Color("405863")
const LIGHT := Color("ffdf88")

static func make(m: Facets, kind: String) -> void:
	match kind:
		"crystal":
			for side: int in [-1,0,1]:
				var foot := Vector3(0.16 * side,0.28,0.14)
				var peak := foot + Vector3(side * 0.11,0.8 - absf(side) * 0.26,0)
				m.taper(foot,peak,Vector2.ONE * 0.136,Vector2.ZERO, Color("53eee4"), 5)
		"base":
			for i in 4:
				m.box(Vector3(0,-0.068,i * 0.5 - 0.75), Vector3(1.99,0.24,0.49), Color("89959f"))
		"floor":
			for i in 8:
				m.box(Vector3(i * 0.25 - 0.875,0.045,0), Vector3(0.24,0.065,1.98), PINE.darkened(0.06 * (i % 3)))
		"post":
			m.box(Vector3.UP*1.04,Vector3(0.23,2.17,0.23),EDGE)
			m.box(Vector3.UP*1.96,Vector3(2.0,0.19,0.26),PINE)
			for side: float in [-1.0,1.0]:
				m.taper(Vector3.UP*1.36,Vector3(0.69*side,1.94,0),Vector2.ONE*0.095,Vector2.ONE*0.095,PINE,5)
			for y: float in [0.11,1.4,1.8]:
				m.box(Vector3.UP*y,Vector3(0.28,0.1,0.28),METAL)
		"roof":
			for i in 6:
				var r := 1.12 - i * 0.16
				m.taper(Vector3.UP * (1.93 + i * 0.126), Vector3.UP * (2.09 + i * 0.126),
					Vector2.ONE * r * 1.414, Vector2.ONE * (r - 0.2) * 1.414, Color("bc4930").lightened(i * 0.04), 4)
			for i in m.vertices.size():
				m.vertices[i] = m.vertices[i].rotated(Vector3.UP, PI/4)
				m.normals[i] = m.normals[i].rotated(Vector3.UP, PI/4)
			m.lump(Vector3.UP * 2.69, Vector3(0.18,0.16,0.18), LIGHT)
		"wall","door","door_open","window","fence":
			var h := 0.92 if kind == "fence" else 1.96
			for side: int in [-1,1]:
				m.box(Vector3(side * 0.9,h/2,0),Vector3(0.17,h+0.18,0.2),EDGE)
			m.box(Vector3(0,h,0),Vector3(1.94,0.12,0.17),EDGE)
			for i in 8:
				var y := (i + 0.5) * h / 8
				if kind == "fence" and not i in [2,6]:
					continue
				if kind == "window" and i in [3,4,5]:
					for side: int in [-1,1]:
						m.box(Vector3(0.665 * side,y,0),Vector3(0.35,0.236,0.12),PINE)
				elif kind != "door_open":
					m.box(Vector3(0,y,0),Vector3(1.74,h/8-0.008,0.115), PINE.darkened(0.28 if kind == "door" else 0.05 * (i % 2)))
			if kind == "door":
				m.box(Vector3(0.52,1,0),Vector3(0.12,0.12,0.22),LIGHT)
			if kind == "window":
				m.box(Vector3(0,1,0),Vector3(0.055,1.72,0.15),EDGE)
				m.box(Vector3(0,0.75,0),Vector3(1.18,0.085,0.28),LIGHT)
		"chest":
			m.box(Vector3.UP * 0.34, Vector3(0.88,0.56,0.65), EDGE)
			m.box(Vector3.UP * 0.65, Vector3(0.94,0.15,0.68), PINE)
			for x: float in [-0.32,0.32]:
				m.box(Vector3(x,0.4,0),Vector3(0.075,0.69,0.71),METAL)
			m.box(Vector3(0,0.52,0.35),Vector3(0.15,0.16,0.06),LIGHT)
		"lab":
			for x: float in [-.48,.48]:
				for z: float in [-.27,.27]:
					m.box(Vector3(x,.41,z),Vector3(.1,.82,.1),EDGE)
			m.box(Vector3.UP*.8,Vector3(1.23,.12,.76),PINE)
			m.box(Vector3(-.25,.95,0),Vector3(.5,.2,.47),METAL)
			m.lump(Vector3(-.25,1.22,0),Vector3(.24,.22,.24),Color("2ca7ab"),8)
			m.taper(Vector3(-.25,1.32,0),Vector3(-.25,1.65,0),Vector2(.14,.14),Vector2(.064,.064),Color("84e7d9"),8)
			m.taper(Vector3(-.25,1.63,0),Vector3(.31,1.4,0),Vector2(.05,.05),Vector2(.035,.035),LIGHT,7)
			m.taper(Vector3(.31,1.4,0),Vector3(.31,1.2,0),Vector2(.035,.035),Vector2(.035,.035),PINE,7)
			for i in 3:
				var p:=Vector3(.31,.96,(i-1)*.23)
				var tint:=Color(["ba66b2","54d9c0","ff945b"][i])
				m.lump(p,Vector3(.095,.12,.095),tint,7)
				m.box(p+Vector3.UP*.13,Vector3(.081,.1,.081),LIGHT)
		"press":
			m.box(Vector3.UP*.32,Vector3(.86,.64,.59),EDGE)
			m.box(Vector3.UP*.64,Vector3(.91,.08,.63),PINE)
			for x: float in [-.32,.32]:
				m.box(Vector3(x,.93,0),Vector3(.10,.64,.19),METAL)
			m.box(Vector3.UP*1.21,Vector3(.81,.11,.25),METAL)
			m.box(Vector3.UP*.89,Vector3(.49,.12,.44),PINE)
			m.box(Vector3.UP*1.45,Vector3(.69,.055,.06),PINE)
			for i in 7:
				var pos:=Vector3.UP*(.95+i*.074)
				m.taper(pos,pos+Vector3.UP*.074,Vector2(.09,.09),Vector2(.06,.06),LIGHT,6)
		"forge":
			m.box(Vector3.UP*0.28,Vector3(1.12,0.56,0.68),EDGE)
			m.box(Vector3.UP*0.58,Vector3(1.22,0.1,0.76),PINE)
			m.box(Vector3.UP*0.75,Vector3(0.28,0.26,0.3),METAL)
			m.box(Vector3.UP*0.91,Vector3(0.68,0.16,0.33),METAL.lightened(0.2))
			m.taper(Vector3(0.32,0.92,0),Vector3(0.58,0.97,0),Vector2(0.1,0.14),Vector2.ZERO,METAL,6)
			m.box(Vector3(-0.39,0.67,0.2),Vector3(0.12,0.09,0.24),LIGHT)
		"furnace":
			for i in 4:
				m.box(Vector3.UP*(0.115+i*0.23),Vector3(0.89,0.22,0.66),EDGE.lightened(0.08*(i%2)))
			m.box(Vector3.UP*1.08,Vector3(0.46,0.38,0.42),METAL)
			m.box(Vector3.UP*1.27,Vector3(0.54,0.08,0.5),EDGE)
			m.box(Vector3(0,0.44,0.33),Vector3(0.52,0.4,0.04),METAL.darkened(0.6))
			m.box(Vector3(0,0.32,0.36),Vector3(0.44,0.08,0.02),LIGHT)
		"bench":
			for x: float in [-0.49,0.49]:
				for z: float in [-0.27,0.27]:
					m.box(Vector3(x,0.4,z), Vector3(0.14,0.85,0.14), EDGE)
			m.box(Vector3.UP * 0.82, Vector3(1.26,0.16,0.79), PINE)
			m.box(Vector3(0,0.94,0.18),Vector3(0.64,0.08,0.07),EDGE)
			m.box(Vector3(0.25,0.98,0.18),Vector3(0.16,0.14,0.32),METAL)
		"fire","cold_fire":
			for i in 9:
				m.lump(Vector3(cos(i * TAU/9)*0.35,0.09,sin(i * TAU/9)*0.35), Vector3.ONE * 0.14, METAL, 5)
			if kind=="cold_fire":
				m.box(Vector3.UP*0.08,Vector3(0.53,0.14,0.27),Color("443932"))
				return
			m.taper(Vector3.ZERO, Vector3.UP * 0.78, Vector2.ONE * 0.29, Vector2.ZERO, Color("ff6328"))
			m.taper(Vector3(0.1,0,0.11),Vector3(0.15,0.5,0.15),Vector2.ONE * 0.2,Vector2.ZERO,LIGHT)
