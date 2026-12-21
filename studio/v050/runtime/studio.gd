extends RefCounted
## TASK-014 visual consumer. Core owns race, timing, inventory and damage.
const Look = preload("res://studio/runtime/look.gd")
const Grip = preload("res://studio/runtime/grip.gd")
const WEAPONS := ["sword","club","dagger","spear","battleaxe","maul","bow","shield"]
const TOOLS := ["axe","pick","hoe","spade","rod","skinning_knife","seed_pouch","watering_can","hammer"]
const SHAFT := ["spear","battleaxe","maul","axe","pick","hoe","spade","rod"]
const GEAR := {
	"bag.field":"Field","bag.frame":"Frame","bag.pouch":"Pouch","bag.satchel":"Satchel","bag.creel":"Creel",
	"armor.hood":"Hood","armor.pauldrons_leather":"Pauldrons","armor.cuirass_leather":"Cuirass",
	"armor.bracers":"Bracers","armor.greaves_iron":"Greaves","armor.cloak":"Cloak","boots":"Boots",
	"armor.cuirass_iron":"Plate"}
const SLOTS := {"back":["bag.field","bag.frame"],"belt_l":["bag.pouch"],"extra":["bag.satchel"],"profession":["bag.creel"],"head":["armor.hood"],"shoulders":["armor.pauldrons_leather"],"chest":["armor.cuirass_leather","armor.cuirass_iron"],"arms":["armor.bracers"],"legs":["armor.greaves_iron"],"cloak":["armor.cloak"],"feet":["boots"]}
const PREVIEW := {"traveler":["Pouch","Daypack"],"light":["Cuirass","Bracers","Hood","Field"],"medium":["Mail","Greaves","Pauldrons","Satchel"],"heavy":["Plate","Greaves","Bracers","Pauldrons","Boots","Frame"],"smith":["Apron","Bracers","Pouch"],"fisher":["Waders","Creel","Hood"]}
const ANIMALS := ["deer","wolf","fox","boar","rabbit"]
const MONSTERS := ["sentinel","elder","borer","ooze","revenant"]
const LOOP := ["idle","walk","run","walk_free","run_free","eat","fish_wait","fish_reel","rest","sit","sleep","carry","bow_hold","block_hold","mine","dig","chop","build","hoe","plant","water"]
const SHAFT_CLIPS := ["stance_spear","stance_2h","thrust_spear","swing_2h","smash_2h","walk","run","turn_left","turn_right","mine","dig","hoe","chop","fish","fish_cast","fish_wait","fish_reel","crouch","hit_light","hit_heavy","dodge_left","dodge_right","dodge_back","death"]
const ALIAS := {"pickaxe":"pick","shovel":"spade","fishing_rod":"rod","battle_axe":"battleaxe","war_hammer":"maul"}
const MARKERS := {"thrust_spear":"hit","swing_2h":"hit","slash_1h":"hit","chop_1h":"hit","smash_2h":"hit","stab":"hit","punch_1":"hit","punch_2":"hit","mine":"hit","dig":"hit","chop":"hit","hoe":"hit","build":"hit","fish_cast":"cast","plant":"plant","interact":"use","pickup":"pickup","bow_release":"release","draw_back":"equip","draw_belt":"equip","sheathe_back":"stow","sheathe_belt":"stow"}

static func asset(id: String,lod: int) -> Node3D:
	if lod<0 or lod>2 or not id.is_valid_identifier():return null
	var path:="res://studio/runtime/%s_%d.glb"%[id,lod]
	if not ResourceLoader.exists(path):return null
	return (load(path) as PackedScene).instantiate() as Node3D

static func create_weapon(id: StringName,lod:=0) -> Node3D:
	var key: String=ALIAS.get(str(id),str(id))
	if key in WEAPONS or key in TOOLS:return asset(key,lod)
	return null

static func skeleton(model: Node3D) -> Skeleton3D:
	return model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D

static func play(model: Node3D,clip: String,phase:=0.0) -> bool:
	var player:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if not player or not player.has_animation(clip) or not is_finite(phase):return false
	var anim:=player.get_animation(clip)
	if clip in LOOP or clip.begins_with("stance_"):anim.loop_mode=Animation.LOOP_LINEAR
	player.stop()
	skeleton(model).reset_bone_poses()
	player.play(clip)
	player.seek(clampf(phase,0,1)*anim.length,true)
	return true

static func mount(model: Node3D,id: String,lod: int,stowed: String="") -> bool:
	if id in ["","fists"]:return true
	var prop:=create_weapon(id,lod)
	if not prop:return false
	var sk:=skeleton(model)
	var joint:="grip_l" if id in ["bow","shield"] else "grip_r"
	if stowed!="":joint=stowed
	var socket:=Grip.new()
	socket.name="Mount_"+id
	sk.add_child(socket)
	socket.bone_idx=sk.find_bone(joint)
	socket.add_child(prop)
	var axis:=Vector3.UP
	if stowed=="back":
		prop.position.z=-.31 if model.get_meta("pack",false) else -.092
		axis=Vector3(.46,.89,0)
	elif stowed=="sheath":
		axis=Vector3(.29,-.87,-.41)
	elif id in SHAFT:
		axis=sk.get_bone_global_rest(socket.bone_idx).affine_inverse()*sk.get_bone_global_rest(sk.find_bone("grip_l")).origin
	elif id=="shield":
		prop.rotation.y=PI
		return true
	elif id!="bow":
		axis=Vector3(.13,.87,.48)
	prop.basis=Basis(Quaternion(Vector3.UP,axis.normalized()))
	if id in SHAFT and stowed=="":socket.bind(sk,prop,model.find_child("AnimationPlayer",true,false))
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
			if item not in SLOTS.get(slot,[]):return null
			nodes.append(GEAR[item])
	var id:=str(d.get("active","fists"))
	id=ALIAS.get(id,id)
	var off:=str(d.get("offhand",""))
	if off=="fists":off=""
	if off!="" and (off!="shield" or id in SHAFT or id in ["bow","shield"]):return null
	if clip=="idle" and id!="fists":
		clip="stance_spear" if id=="spear" else "stance_2h" if id in SHAFT else "stance_bow" if id=="bow" else "stance_1h"
	if clip in ["run","walk"] and id=="fists" and off=="":clip+="_free"
	var stowed: String=""
	if (clip.begins_with("draw_") and phase<.5) or (clip.begins_with("sheathe_") and phase>=.5):
		stowed="back" if clip.ends_with("back") else "sheath"
	if id in SHAFT and clip not in SHAFT_CLIPS and not clip.begins_with("draw_") and not clip.begins_with("sheathe_"):return null
	var model:=asset(race+"_"+sex,lod)
	if not model:return null
	model.set_meta("pack","Field" in nodes or "Frame" in nodes or "Daypack" in nodes)
	for ob in model.find_children("*","MeshInstance3D",true,false):
		ob.visible=ob.name=="Body" or str(ob.name) in nodes
	Look.apply(model,look,visual)
	if not mount(model,id,lod,stowed) or not mount(model,off,lod) or not play(model,clip,phase):
		model.free()
		return null
	return model
