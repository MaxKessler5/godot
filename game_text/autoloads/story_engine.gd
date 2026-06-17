extends Node
## Loads story data from JSON and drives node-based narrative.
## Story format: { "start": "node_id", "nodes": { "id": { "text": "", "choices": [...] } } }

const STORY_PATH := "res://data/story.json"

signal node_changed(node_data: Dictionary)

var _story: Dictionary = {}
var _current_id: String = ""
var _loaded: bool = false


func _ready() -> void:
	_load_story()


func _load_story() -> void:
	var file := FileAccess.open(STORY_PATH, FileAccess.READ)
	if file == null:
		push_error("StoryEngine: cannot open " + STORY_PATH)
		return
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null or typeof(parsed) != TYPE_DICTIONARY:
		push_error("StoryEngine: invalid JSON in " + STORY_PATH)
		return
	_story = parsed
	_loaded = true


func is_loaded() -> bool:
	return _loaded


func start() -> Dictionary:
	GameState.reset()
	_current_id = _story.get("start", "")
	return get_current_node()


func get_current_node() -> Dictionary:
	if _current_id == "":
		return {}
	return _story.get("nodes", {}).get(_current_id, {})


func get_current_id() -> String:
	return _current_id


func node_count() -> int:
	return _story.get("nodes", {}).size()


func make_choice(index: int) -> Dictionary:
	var node := get_current_node()
	var choices: Array = node.get("choices", [])
	if index < 0 or index >= choices.size():
		push_error("StoryEngine: invalid choice index %d" % index)
		return {}
	var choice: Dictionary = choices[index]
	_current_id = choice.get("next", "")
	GameState.mark_visited(_current_id)
	var next := get_current_node()
	node_changed.emit(next)
	EventBus.choice_made.emit(index)
	return next
