extends RefCounted
## One C03 instance per visible character. Changing hands does not rebuild the body.
const Appearance := preload("res://modules/art/studio_appearance.gd")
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
var editor: Appearance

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
	if active=="spear":
		return "stance_spear"
	if active=="bow":
		return "stance_bow"
	return "stance_2h" if active in Studio.SHAFT else "stance_1h"

func build(parent: Node3D, level: int, active: String, motion: String, phase: float=0) -> bool:
	var data := {"rig_id":"CLHumanoid","race":look.race,"active":active,"offhand":"",
		"worn":worn,"clip":motion,"phase":phase}
	var view := {"schema":1,"type":"gear.view","context_id":context,"state_rev":revision,"data":data}
	var visual := details.duplicate()
	# Keep the original C03 projection for legacy three-index saves.
	var custom := look.has_all(["eyes","covering","hair","hair_color","outfit","build"])
	visual.look = Appearance.geometry(look) if custom else look
	var editing := custom and context=="creator"
	if editing:
		visual.look.build = 0.5
		visual.tail = 1.0
	var next := Studio.from_view(view,level,visual)
	if not next:
		return false
	if custom:
		var skin := Appearance.new()
		var waist := 0.0
		if editing:
			var sk := Studio.skeleton(next)
			waist = lerpf(sk.get_bone_global_rest(sk.find_bone("hips")).origin.y,
				sk.get_bone_global_rest(sk.find_bone("chest")).origin.y,0.64)
		skin.apply(next,look,editing,waist)
		if editing:
			editor = skin
			editor.reshape(look.build,details.get("tail",1.0))
	var speed := player.speed_scale if is_instance_valid(player) else 1.0
	if is_instance_valid(model):
		model.hide()
		model.get_parent().remove_child(model)
		model.queue_free()
	model = next
	parent.add_child(model)
	player = model.find_child("AnimationPlayer",true,false)
	player.speed_scale = speed
	mount = model.find_child("Mount_"+active,true,false)
	item = active
	clip = player.current_animation
	lod = level
	revision += 1
	return true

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
	clip = next
	player.speed_scale = player.get_animation(clip).length/duration if duration>0 else 1.0
	return Studio.play(model,clip)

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
