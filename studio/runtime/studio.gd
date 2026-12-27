extends RefCounted
## TASK-014 visual consumer. Core owns race, timing, inventory and damage.
const Motion := preload("res://studio/runtime/motion.gd")
const Hands := preload("res://studio/runtime/hands.gd")
const Look = preload("res://studio/runtime/look.gd")
const Wardrobe=preload("res://studio/runtime/wardrobe.gd")
const Grip = preload("res://studio/runtime/grip.gd")
const Arsenal := preload("res://modules/game/arsenal.gd")
const EXTRA := ["barbed_bow","rim_shield","oak_battleaxe","iron_battleaxe","iron_maul","nameless_sword","fault_warpick","echo_shield","copper_sword","steel_sword","copper_spear","steel_spear","stone_maul","steel_maul","copper_warpick","warpick","steel_warpick","bone_dirk","dirk","steel_dirk","copper_sabre","sabre","steel_sabre","longbow","tower","tide_sabre","roost_spear","amber_maul"]
const WEAPONS := ["barbed_bow","rim_shield","oak_battleaxe","iron_battleaxe","iron_maul","nameless_sword","fault_warpick","echo_shield","copper_sword","steel_sword","copper_spear","steel_spear","stone_maul","steel_maul","copper_warpick","warpick","steel_warpick","bone_dirk","dirk","steel_dirk","copper_sabre","sabre","steel_sabre","longbow","tower","tide_sabre","roost_spear","amber_maul","sword","club","dagger","spear","battleaxe","maul","bow","shield"]
const TOOLS := ["axe","pick","hoe","spade","rod","skinning_knife","seed_pouch","watering_can","hammer"]
const SHAFT := ["oak_battleaxe","iron_battleaxe","iron_maul","copper_spear","steel_spear","stone_maul","steel_maul","roost_spear","amber_maul","spear","battleaxe","maul","axe","pick","hoe","spade","rod"]
const GEAR := {
	"armor.angler":"Hood",
	"armor.scout":"Greaves",
	"armor.apron":"Cuirass",
	"armor.gloves":"Bracers",
	"armor.laces":"Boots",
	"armor.strap":"Pauldrons",
	"armor.sash":"Pauldrons",
	"armor.mantle":"Cloak",
	"armor.aegis":"Plate",
	"armor.cap":"Hood","armor.helm":"Hood","armor.gauntlets":"Bracers","armor.sabatons":"Boots","armor.sandals":"Boots","armor.gambeson":"Cuirass","armor.mail":"Mail","armor.scale":"Plate",
	"bag.field":"Field","bag.frame":"Frame","bag.pouch":"Pouch","bag.satchel":"Satchel","bag.creel":"Creel",
	"armor.hood":"Hood","armor.pauldrons_leather":"Pauldrons","armor.cuirass_leather":"Cuirass",
	"armor.bracers":"Bracers","armor.greaves_iron":"Greaves","armor.cloak":"Cloak","boots":"Boots",
	"armor.cuirass_iron":"Plate"}
const SLOTS := {"back":["bag.field","bag.frame"],"belt_l":["bag.pouch"],"extra":["bag.satchel"],"profession":["bag.creel"],"head":["armor.angler","armor.helm","armor.cap","armor.hood"],"shoulders":["armor.strap","armor.sash","armor.pauldrons_leather"],"chest":["armor.apron","armor.aegis","armor.scale","armor.mail","armor.gambeson","armor.cuirass_leather","armor.cuirass_iron"],"arms":["armor.gloves","armor.gauntlets","armor.bracers"],"legs":["armor.scout","armor.greaves_iron"],"cloak":["armor.mantle","armor.cloak"],"feet":["armor.laces","armor.sandals","armor.sabatons","boots"]}
const PREVIEW := {"traveler":["Pouch","Daypack"],"light":["Cuirass","Bracers","Hood","Field"],"medium":["Mail","Greaves","Pauldrons","Satchel"],"heavy":["Plate","Greaves","Bracers","Pauldrons","Boots","Frame"],"smith":["Apron","Bracers","Pouch"],"fisher":["Waders","Creel","Hood"]}
const ANIMALS := ["deer","wolf","fox","boar","rabbit"]
const MONSTERS := ["sentinel","elder","borer","ooze","revenant"]
const LOOP := ["idle","walk","run","walk_free","run_free","eat","fish_wait","fish_reel","rest","sit","sleep","carry","bow_hold","block_hold","mine","dig","chop","build","hoe","plant","water"]
const SHAFT_CLIPS := ["stance_spear","stance_2h","thrust_spear","swing_2h","smash_2h","walk","run","turn_left","turn_right","mine","dig","hoe","chop","fish","fish_cast","fish_wait","fish_reel","crouch","hit_light","hit_heavy","dodge_left","dodge_right","dodge_back","death"]
const ALIAS := {"pickaxe":"pick","shovel":"spade","fishing_rod":"rod","battle_axe":"battleaxe","war_hammer":"maul"}
const MARKERS := {"thrust_spear":"hit","swing_2h":"hit","slash_1h":"hit","chop_1h":"hit","smash_2h":"hit","stab":"hit","punch_1":"hit","punch_2":"hit","mine":"hit","dig":"hit","chop":"hit","hoe":"hit","build":"hit","fish_cast":"cast","plant":"plant","interact":"use","pickup":"pickup","bow_release":"release","draw_back":"equip","draw_belt":"equip","sheathe_back":"stow","sheathe_belt":"stow"}

static func asset(id: String,lod: int) -> Node3D:
	if lod<0 or lod>3 or not id.is_valid_identifier():return null
	if lod==3 and not (id.ends_with("_m") or id.ends_with("_f")):lod=2
	var path:="res://studio/runtime/%s_%d.glb"%[id,lod]
	if not ResourceLoader.exists(path):return null
	return (load(path) as PackedScene).instantiate() as Node3D

static func create_weapon(id: StringName,lod:=0,mounted:=false) -> Node3D:
	var key: String=ALIAS.get(str(id),str(id))
	if key in EXTRA:return preload("res://modules/art/forged.gd").create(key,lod,mounted)
	if key in WEAPONS or key in TOOLS:return asset(key,lod)
	return null

static func skeleton(model: Node3D) -> Skeleton3D:
	return model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D

static func play(model: Node3D,clip: String,phase:=0.0,blend:=0.0) -> bool:
	var player:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if not player or not player.has_animation(clip) or not is_finite(phase):return false
	var title := clip.get_slice("__",0)
	clip = Motion.activate(player,clip)
	var anim:=player.get_animation(clip)
	if title in LOOP or title.begins_with("stance_"):anim.loop_mode=Animation.LOOP_LINEAR
	if blend<=0:
		player.stop()
		skeleton(model).reset_bone_poses()
	player.play(clip,blend)
	player.seek(clampf(phase,0,1)*anim.length,true)
	return true

static func pose_hands(model: Node3D, active: String, clip: String) -> void:
	var key := "open"
	if active in SHAFT:
		key = "shaft"
	elif Arsenal.family(active) in ["shield","bow"]:
		key = "left"
	elif active!="fists":
		key = "right"
	elif clip.begins_with("punch") or clip.begins_with("block"):
		key = "punch"
	var node := model.find_child("Hands",true,false) as MeshInstance3D
	node.get_meta("profile").grip = key
	if node.get_meta("state","")==key:
		return
	var cache: Dictionary = node.get_meta("shapes",{})
	if not cache.has(key):
		cache[key] = Hands.new().build(skeleton(model),node.skin,node.get_meta("profile"),key)
	node.set_meta("shapes",cache)
	node.set_meta("state",key)
	node.mesh = cache[key]

static func mount(model: Node3D,id: String,lod: int) -> bool:
	if id in ["","fists"]:return true
	var prop:=create_weapon(&"skinning_knife" if id=="dagger" else StringName(id),lod,true)
	if not prop:return false
	var sk:=skeleton(model)
	var joint:="grip_l" if Arsenal.family(id) in ["bow","shield"] else "grip_r"
	var socket:=Grip.new()
	socket.name="Mount_"+id
	sk.add_child(socket)
	socket.bone_idx=sk.find_bone(joint)
	socket.add_child(prop)
	var axis:=Vector3.UP
	if id in SHAFT:
		axis=sk.get_bone_global_rest(socket.bone_idx).affine_inverse()*sk.get_bone_global_rest(sk.find_bone("grip_l")).origin
	elif Arsenal.family(id)=="shield":
		axis=Vector3.UP
	elif Arsenal.family(id)!="bow":
		axis=Vector3(.13,.87,.48)
	prop.basis=Basis(Quaternion(Vector3.UP,axis.normalized()))
	if Arsenal.family(id)=="shield":prop.rotation.y=PI
	if Arsenal.family(id)=="bow":prop.rotation.y=-PI*.5
	socket.bind(sk,prop,model.find_child("AnimationPlayer",true,false),id in SHAFT,model.get_meta("pack",false),Arsenal.family(id)=="bow")
	return true

static func from_view(view: Dictionary,lod:=0,visual: Dictionary={}) -> Node3D:
	if view.get("schema")!=1 or not view.get("data") is Dictionary or not view.has("state_rev") or not view.has("context_id"):
		return null
	var d: Dictionary=view.data
	var type: String=view.get("type","")
	var phase:=float(d.get("phase",0))
	var clip:=str(d.get("clip","idle")).trim_prefix("combat/")
	if type=="creature.view":
		var species:=str(d.get("species",""))
		if species not in ANIMALS and species not in MONSTERS:return null
		if species=="deer":
			if d.get("combat_rank")=="elite":species="deer_elite"
			else:species={"common":"deer","albino":"deer_albino","regional":"deer_old","unique":"deer_magic"}.get(d.get("variant","common"),"")
		var animal:=asset(species,lod)
		if animal and play(animal,clip,phase):return animal
		if animal:animal.free()
		return null
	if type not in ["creation.view","gear.view"]:return null
	var creation:=type=="creation.view"
	if creation and not d.get("look") is Dictionary:return null
	if not creation:
		for key in ["race","active","worn","offhand","clip","phase"]:
			if not d.has(key):return null
	if not creation and d.get("rig_id")!="CLHumanoid":return null
	var look: Dictionary=d.get("look",visual.get("look",{})).duplicate(true)
	var race:=str(d.get("race",look.get("race","")))
	var sex:=str(visual.get("sex","m"))
	if not Look.HEIGHT.has(race) or look.get("race",race)!=race or sex not in ["m","f"]:return null
	look.race=race
	var nodes: Array=[]
	if creation:
		nodes=PREVIEW.get(visual.get("preview",""),[])
	else:
		if not d.get("worn") is Dictionary:return null
		for slot in d.worn:
			var item: String=d.worn[slot]
			if slot=="outfit" and item=="shirt":
				nodes.append("Shirt")
				continue
			if item not in SLOTS.get(slot,[]):return null
			nodes.append(GEAR[item])
	var id:=str(d.get("active","fists"))
	id=ALIAS.get(id,id)
	var off:=str(d.get("offhand",""))
	if off=="fists":off=""
	if off!="" and (off!="shield" or id in SHAFT or Arsenal.family(id) in ["bow","shield"]):return null
	if clip=="idle" and id!="fists":
		clip="stance_spear" if Arsenal.family(id)=="spear" else "stance_2h" if id in SHAFT else "stance_bow" if Arsenal.family(id)=="bow" else "stance_1h"
	if clip in ["run","walk"] and id=="fists" and off=="":clip+="_free"
	if id in SHAFT and clip not in SHAFT_CLIPS and not clip.begins_with("draw_") and not clip.begins_with("sheathe_"):return null
	var model:=asset(race+"_"+sex,lod)
	if not model:return null
	model.set_meta("pack","Field" in nodes or "Frame" in nodes or "Daypack" in nodes)
	for ob in model.find_children("*","MeshInstance3D",true,false):
		ob.visible=ob.name=="Body" or (str(ob.name) in nodes and ob.name!="Boots")
	model.set_meta("worn_meshes",nodes.duplicate())
	if not creation:
		for piece: String in d.worn.values():
			if piece in GEAR:model.set_meta("pattern_"+str(GEAR[piece]),piece)
			if piece in ["armor.sandals","armor.sabatons","armor.laces"]:nodes.append(piece)
		model.set_meta("worn_meshes",nodes.duplicate())
	Look.apply(model,look,visual)
	Wardrobe.combine(model, race)
	var body := model.find_child("Body",true,false) as MeshInstance3D
	var hands := MeshInstance3D.new()
	hands.name = "Hands"
	hands.skin = Hands.bind_palms(skeleton(model),body.skin)
	hands.skeleton = body.skeleton
	hands.transform = body.transform
	var dyes := Look.palette(look)
	hands.set_meta("profile",{"coat":dyes[7],"light":dyes[8],"race":race,"female":sex=="f","lod":lod,"glove":d.get("worn",{}).get("arms","")})
	body.get_parent().add_child(hands)
	pose_hands(model,id,clip)
	Motion.install(model,hands.get_meta("profile"))
	if not mount(model,id,lod) or not mount(model,off,lod) or not play(model,clip,phase):
		model.free()
		return null
	return model

## Legacy appearance is a projection only. Preserve original integers verbatim.
static func legacy(indices: Array) -> Dictionary:
	if indices.size()!=3:return {}
	var limits:=[5,7,3]
	for k in 3:
		if not indices[k] is int or indices[k]<0 or indices[k]>=limits[k]:return {}
	return {"race":"lepus","outfit":[0,1,2,1,3][indices[0]],"covering":[0,1,3,1,2,4,3][indices[1]],"ears":indices[2],"legacy":indices.duplicate()}

## Visual timing only. Caller handles wrap by splitting at phase 1.
static func cues(clip: String,previous: float,current: float) -> Array:
	var events: Array=[]
	clip=clip.trim_prefix("combat/")
	var event: String=MARKERS.get(clip,"")
	var strike:=clip in ["slash_1h","chop_1h","thrust_spear","swing_2h","smash_2h","stab","punch_1","punch_2"]
	if strike and previous<.32 and current>=.32:events.append("attack_start")
	var marker:=.29 if clip=="bow_release" else .50
	if event!="" and previous<marker and current>=marker:events.append(event)
	if strike and previous<.68 and current>=.68:events.append("attack_end")
	return events
