extends RefCounted
## One C03 instance per visible character. Changing hands does not rebuild the body.
const Tiers := preload("res://modules/art/field_tools.gd")
const Studio := preload("res://studio/runtime/studio.gd")
const TASK_ITEMS := {"mine":"pick","dig":"spade","hoe":"hoe","chop":"axe","fish_cast":"rod",
	"fish_wait":"rod","fish_reel":"rod","water":"watering_can","build":"hammer","plant":"seed_pouch","skin":"skinning_knife"}
var model: Node3D
var player: AnimationPlayer
var mount: BoneAttachment3D
var item := "fists"
var clip := "idle"
var lod := -1
var revision := 0
var look: Dictionary
var details: Dictionary
var worn: Dictionary
var context: String

var active_grade := -1

func tier(value: int) -> void:
	active_grade = value
	if mount and item in ["axe","pick"] and value>=0:
		Tiers.fit(mount.get_child(0),item,value)

func configure(shape: Dictionary, style: Dictionary, slots: Dictionary, where: String) -> void:
	look = shape.duplicate()
	details = style.duplicate()
	worn = slots.duplicate()
	context = where

static func pose(active: String, motion: String) -> String:
	if motion in ["walk","run"] and active=="fists":
		return motion+"_free"
	if motion!="idle" or active=="fists":
		return motion
	if Studio.Arsenal.family(active)=="spear":
		return "stance_spear"
	if Studio.Arsenal.family(active)=="bow":
		return "stance_bow"
	return "stance_2h" if active in Studio.SHAFT else "stance_1h"

func build(parent: Node3D, level: int, active: String, motion: String, phase: float=0) -> bool:
	var data := {"rig_id":"CLHumanoid","race":look.race,"active":active,"offhand":"",
		"worn":worn,"clip":motion,"phase":phase}
	var view := {"schema":1,"type":"gear.view","context_id":context,"state_rev":revision,"data":data}
	var visual := details.duplicate()
	visual.look = look
	visual.editing = context=="creator"
	var next := Studio.from_view(view,level,visual)
	if not next:
		return false
	var speed := player.speed_scale if is_instance_valid(player) else 1.0
	if is_instance_valid(model):
		model.hide()
		model.get_parent().remove_child(model)
		model.queue_free()
	model = next
	fit_layers()
	parent.add_child(model)
	player = model.find_child("AnimationPlayer",true,false)
	player.speed_scale = speed
	# An off-tree seek does not update the skin on the first displayed frame.
	if model.is_inside_tree():
		player.advance(0.0)
	mount = model.find_child("Mount_"+active,true,false)
	item = active
	tier(active_grade)
	# Internal movement variants use one public clip ID across gear and LOD.
	clip = String(player.current_animation).get_slice("__",0)
	lod = level
	revision += 1
	return true

# Rebuild the private skin once per rendered change, keeping animation time,
# skeleton and equipment. Look always starts from the original C03A arrays.
func reshape(fullness: float, tail: float, bust: float=.5, values:Dictionary={}) -> void:
	var figure:=Studio.Look.Contours.figure(details)
	var refit: bool = look.build!=fullness or details.get("bust",.5)!=bust
	for key:String in ["muscle","waist","hips"]:
		if values.has(key):
			details[key]=values[key]
	refit=refit or figure!=Studio.Look.Contours.figure(details)
	details.bust = bust
	look.build = fullness
	details.tail = tail
	var body := model.find_child("Body",true,false) as MeshInstance3D
	Studio.Look.reshape(body,body.get_meta("morph"),fullness,tail,bust,Studio.Look.Contours.figure(details))
	if refit:
		fit_layers()

# Move the worn belt, torso plates and pack with the same falloff as the
# tunic. Never stretch the sleeves, hand mounts or the cached shared mesh.
func fit_layers() -> void:
	if not worn:
		return
	var sk := Studio.skeleton(model)
	var waist := lerpf(sk.get_bone_global_rest(sk.find_bone("hips")).origin.y,
		sk.get_bone_global_rest(sk.find_bone("chest")).origin.y,0.4)
	var sternum := sk.get_bone_global_rest(sk.find_bone("chest")).origin.y/waist-.012
	var female: bool = details.get("sex","m")=="f"
	var fullness: float = look.get("build",0.0)
	var bust: float = details.get("bust",.5)
	var figure:=Studio.Look.Contours.figure(details)
	var plate := worn.has("chest")
	for part: MeshInstance3D in sk.find_children("*","MeshInstance3D",true,false):
		if part.name!="Worn" and part.name not in model.get_meta("worn_meshes",[]):
			continue
		if context=="creator" and not part.has_meta("neutral"):
			part.set_meta("neutral",part.mesh)
		var original := part.get_meta("neutral",part.mesh) as ArrayMesh
		var arrays := original.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var stride := joints.size()/vertices.size()
		var fit := {}
		for j in part.skin.get_bind_count():
			var bone := part.skin.get_bind_name(j)
			if bone in [&"hips",&"spine",&"chest",&"backpack",&"belt_l",&"belt_r",&"belt_back"]:
				fit[j] = true
		for i in vertices.size():
			if fit.has(joints[i*stride]):
				if female and plate:
					normals[i] = Studio.Look.Contours.shell_normal(vertices[i],normals[i],waist,sternum,bust)
				vertices[i] = Studio.Look.Contours.silhouette(vertices[i],waist,fullness,female,bust,sternum,false,plate,figure)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		var adjusted := ArrayMesh.new()
		adjusted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		adjusted.surface_set_material(0,original.surface_get_material(0))
		part.mesh = adjusted

func select(active: String, motion: String, duration: float=0, restart: bool=false) -> bool:
	var next := pose(active,motion)
	if not restart and clip==next and active==item and player.is_playing():
		return true
	if not player.has_animation(next) or (active in Studio.SHAFT and next not in Studio.SHAFT_CLIPS):
		return false
	if item!=active:
		if not Studio.mount(model,active,lod):
			return false
		if mount:
			mount.free()
		mount = model.find_child("Mount_"+active,true,false)
		item = active
		revision += 1
	var phase := 0.0
	var gait_change := not restart and clip in Studio.Motion.GAITS and next in Studio.Motion.GAITS
	if gait_change and player.is_playing():
		phase = player.current_animation_position/player.current_animation_length
	Studio.pose_hands(model,active,next)
	clip = next
	player.speed_scale = player.get_animation(clip).length/duration if duration>0 else 1.0
	# Blend in real time. Work and attacks must complete their wind-up
	# before the first contact event, even with a high skill multiplier.
	var fade := minf(.12,duration*.21) if duration>0 else .14
	return Studio.play(model,clip,phase,.09 if gait_change else fade)

static func pixels(viewport: Viewport, size: float, shape: Dictionary) -> float:
	var px := viewport.get_visible_rect().size.y*viewport.get_final_transform().get_scale().y
	return VDRaces.top_height(StringName(shape.race))*float(shape.get("height",1.0))*px/size

# Projected height in screen pixels, with a dead band on each boundary.
static func detail(px: float, previous: int, quality: int) -> int:
	var level := 1 if px>=180 else (2 if px>=90 else 3)
	if previous==1 and px>=153:
		level = 1
	elif previous==2 and px>=76.5 and px<207:
		level = 2
	elif previous==3 and px<103.5:
		level = 3
	return maxi(level,2 if quality==0 else 1)

func resize(px: float, quality: int) -> void:
	var level := detail(px,lod,quality)
	if level==lod or not player.is_playing():
		return
	var phase := player.current_animation_position/maxf(0.001,player.current_animation_length)
	build(model.get_parent(),level,item,clip,phase)
