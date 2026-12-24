extends RefCounted
## Render an existing record. This adapter never rolls a variant, spawns AI or grants knowledge.
const Studio := preload("res://studio/runtime/studio.gd")
const LIMIT := 10
var scenes: Dictionary[String,PackedScene] = {}

static func level(distance: float, previous: int, quality: int) -> int:
	var near:float = [0.,4.25,6.5,8.][quality]+(1.5 if previous==0 else 0.)
	var far:float = [9.,11.,13.,15.][quality]-(2. if previous==2 else 0.)
	var lod := 0 if distance<near else (2 if distance>far else 1)
	return maxi(lod,1 if quality==0 else 0)

func create(data: Dictionary, lod: int, context: String, revision: int) -> Node3D:
	if lod<0 or lod>2:
		return null
	var view := {"type":"creature.view","schema":1,"context_id":context,"state_rev":revision,"data":data}
	var model := Studio.from_view(view,lod)
	if not model:
		return null
	# Hold the scene while rotating this LRU entry. Erasing the last reference
	# first made the loader read the same scene on every warm LOD switch.
	var path := model.scene_file_path
	var scene := scenes.get(path) as PackedScene
	if scene:
		scenes.erase(path)
	else:
		scene = load(path)
	scenes[path] = scene
	if scenes.size()>LIMIT:
		scenes.erase(scenes.keys()[0])
	return model
