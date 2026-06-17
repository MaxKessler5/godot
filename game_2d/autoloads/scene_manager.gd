extends Node
## Handles all scene transitions. Call change_scene() instead of
## get_tree().change_scene_to_file() directly so transitions stay consistent.

signal scene_changed(path: String)

var _current_scene_path: String = ""


func change_scene(path: String) -> void:
	_current_scene_path = path
	get_tree().change_scene_to_file(path)
	scene_changed.emit(path)


func get_current_scene_path() -> String:
	return _current_scene_path
