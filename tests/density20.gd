extends SceneTree
## Paired plots in the same coastal, woodland and highland belts.
const Save:=preload("res://modules/core/save_slot.gd")
const J:=Save.Journey
const Land:=J.Island.Land
const CENTERS:=[Vector2i(-8,-2),Vector2i(-13,-1),Vector2i(-16,-8)]
const SEEDS:=["Ива","Лес","Песок","Чайка","Маяк","Весна"]
const ROUTE:=[Vector2(-62,0),Vector2(-95,0),Vector2(-127,-1),Vector2(-161,-16),Vector2(-161,-28)]
const Trail:=preload("res://tests/path16.gd")

func _initialize()->void:
	for version in ([4,5] if "field21" in OS.get_cmdline_user_args() else [3,4]):
		var data:={}
		var proximity:=0
		var hostile:=0
		var meters:=0.0
		var island_objects:=0
		var island_loose:=0
		for world in SEEDS:
			var g:=J.new(world,version,true)
			g.guide.configure(false)
			var e:=g.ecology
			island_objects+=g.island.objects.size()
			for id in g.island.objects:island_loose+=int(not g.size_of(id))
			e.open_frontier()
			for center:Vector2i in CENTERS:
				if center not in data:data[center]={"wood":0,"rock":0,"ore":0,"loose":0,"fauna":0,"threat":0,"decor":0}
				var row:Dictionary=data[center]
				var area:=Rect2(Vector2(center-Vector2i(3,3))*12,Vector2(84,84))
				for x in range(center.x-3,center.x+4):
					for y in range(center.y-3,center.y+4):
						var cell:=Vector2i(x,y)
						g.island.ensure_region(cell)
						for obj:String in g.island.distant.get(cell,[]):
							var kind:String=g.island.objects[obj].resource
							row["wood" if kind in ["wood","ash"] else ("rock" if kind=="stone" else "ore")]+=1
							row.loose+=int(not g.size_of(obj))
						# Exact count of lightweight procedural shrub sites.
						for i in 12:
							for j in 12:
								var xx:=x*12+i
								var zz:=y*12+j
								if g.island.sample(xx,zz,12)>=.078:continue
								var p:=Vector2(xx+g.island.sample(xx,zz,10),zz+g.island.sample(xx,zz,11))
								if g.island.ground(p)>=.25 and g.island.ground(p)<=2.4:row.decor+=1
				for a in e.animals:
					if area.has_point(a.home):
						row.fauna+=1
						row.threat+=int(e.hostile(a,a.pos+Vector2.RIGHT,2))
					assert(not e.hostile(a,a.pos,0) and not Land.protected(a.home))
			g.position=ROUTE[0]
			var nearby:={}
			var danger:={}
			e.aggression=2
			for goal:Vector2 in ROUTE.slice(1):
				var path:=Trail.route(g,goal)
				assert(path)
				for point in path:
					for i in 600:
						var d:Vector2=point-g.position
						if d.length()<.075:break
						var old:=g.position
						g.walk(d.normalized().rotated(PI/4),minf(.05,d.length()/3.7))
						meters+=old.distance_to(g.position)
						e.advance(.05,.42,g.position,g.site)
						for a in e.animals:
							if a.absent==0 and a.pos.distance_to(g.position)<=10:nearby[a.id]=true
							if e.hostile(a,g.position,2):danger[a.id]=true
					assert(g.position.distance_to(point)<.08)
			proximity+=nearby.size()
			hostile+=danger.size()
			assert(Save.new().decode_text(Save.serialize(g)))
		print("Island objects ",island_objects," loose ",island_loose)
		print("Generation ",version," · plots per ",84*84*SEEDS.size()," m² · ",data)
		print("Walked ",snappedf(meters,.1),"m · unique within 10m ",proximity," territorial ",hostile)
	quit()
