extends SceneTree

const Main := preload("res://main.gd")
const Steps := preload("res://tests/production_steps.gd")

func _initialize() -> void:
	for key: String in Main.Journey.Data.TOOLS:
		for grade in [2,1,0]:
			for legacy in [-1,0,17]:
				var g := Main.Journey.new("Свет",3,true)
				g.inventory.merge({"wood":8,"stone":2,"board":3,"ingot":2},true)
				g.skills.award("craft",6)
				g.site.add("forge",Vector2(1,1),0)
				g.site.add("bench",Vector2(0,-1),0)
				if legacy>=0:
					g.workshop.tools[key] = {"grade":(grade+2)%3,"left":legacy}
					g.offer_slot(key)
				assert(Steps.craft(g,key+str(grade))=="")
				var copy := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(g))
				assert(copy and copy.hotbar==g.hotbar and copy.workshop.grade(key)==grade)
				if legacy>=0:
					var tool: Dictionary = copy.workshop.tools[key]
					assert(tool.spares.size()==1 and tool.spares[0].left==legacy)
					var life: int = tool.left
					assert(copy.workshop.choose([key,1,tool.spares[0].serial]))
					assert(copy.workshop.repair(key,copy.inventory)=="")
					assert(copy.workshop.tools[key].spares[0].left==life)
	print("TOOLS20_OK · 45 recipes incl absent, broken, worn tools, isolated repair, hotbar and save")
	quit()
