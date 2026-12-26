extends SceneTree
const Save:=preload("res://modules/core/save_slot.gd")
const Journey:=Save.Journey

func _initialize()->void:
	for version in range(1,8):
		var g:=Journey.new("Подкова",version,true)
		var save:=Save.new("user://range-check.json")
		g.guide.configure(false)
		if version<7:
			g.ecology.open_frontier()
			var archive:=save.decode_text(save.serialize(g))
			assert(archive and archive.ecology.encode()==g.ecology.encode())
			continue
		var e:=g.ecology
		var start:=Vector2(-572,-287)
		e.advance(.2,.37,start,g.site)
		var slots:=e.animals.size()
		var victim:=-1
		for a in e.animals:
			if a.id>=e.range_start and not a.retired:
				victim=a.id
				break
		assert(victim>=0)
		var home:=e.animals[victim].home
		e.animals[victim].absent=145
		var nearby:=save.decode_text(save.serialize(g))
		assert(nearby and nearby.ecology.encode()==e.encode())
		e.advance(.2,.37,start+Vector2.RIGHT*300,g.site)
		assert(e.animals[victim].home!=home and e.animals.size()==slots)
		var far:=save.decode_text(save.serialize(g))
		assert(far and far.ecology.encode()==e.encode())
		e=far.ecology
		e.advance(.2,.37,start,far.site)
		assert(e.animals[victim].home==home and e.animals[victim].absent>144)
		var bad:=e.encode()
		bad.range[1]=100
		assert(not Journey.Ecology.new(g.island).restore(bad))
		print("Range stream/save/wake ok, slots=",slots)
	for key:String in ["0","7","Полдень"]:
		var port:=Journey.new(key,7,true)
		var coast:=port.island.land
		port.guide.configure(false)
		assert(port.origin.begin(port,"haven"))
		var e:=port.ecology
		e.advance(.2,.37,coast.CITY,port.site)
		assert(not e.expanded)
		e.advance(.2,.37,coast.WEST,port.site)
		assert(coast.WEST.x> -50 and e.expanded and e.territories.size()==50)
		for a in e.animals:
			if a.regional and not a.retired:assert(not coast.protected(a.home))
		var goal:=port.contracts.range_hint(port)
		var slot:=Save.new("user://port-range.json")
		var copy:=slot.decode_text(slot.serialize(port))
		assert(copy and copy.ecology.encode()==e.encode())
		e.advance(.2,.37,Vector2(-572,-287),port.site)
		assert(port.contracts.range_hint(port)==goal)
		print("Prewarm ",key," ",coast.CITY," stable home and hunt directions")
		for version in [6,7]:
			var w:=Journey.Island.new(key,version)
			var sampled:={}
			var sites:={}
			var stone:=0
			var ore:=0
			for x in range(-88,-5,2):
				for y in range(-41,42,2):
					var cell:=Vector2i(x,y)
					var zone:=w.land.region(Vector2(cell)*12+Vector2(6,6))
					var rows:=w.land.deposits(w,cell)
					if not sampled.has(zone):sampled[zone]={}
					sites[zone]=1+sites.get(zone,0)
					for row:Array in rows:
						sampled[zone][row[1]]=1+sampled[zone].get(row[1],0)
						if zone in [4,5]:
							if row[1]=="stone":stone+=1
							if row[1].ends_with("ore"):ore+=1
				w.prune(Vector2i(x,0))
			print("Density ",version,"/",key," sectors ",sites," deposits ",sampled)
			if version==7:
				assert(stone>2*ore and sampled[5].get("wood",0)>30)
	quit()
