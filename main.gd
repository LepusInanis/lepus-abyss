extends Node

const Settings := preload("res://modules/core/settings.gd")
var settings := Settings.new()

func _ready() -> void:
	settings.read()
	settings.apply(get_viewport())
	var title := Label.new()
	title.text = "LEPUS    /    ABYSS"
	add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
