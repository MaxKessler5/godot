extends Node
## Tracks player progress through the story: flags, inventory, visited nodes.

signal state_changed

var flags: Dictionary = {}
var inventory: Array[String] = []
var visited_nodes: Array[String] = []
var _initialized: bool = false


func _ready() -> void:
	_initialized = true


func is_initialized() -> bool:
	return _initialized


func reset() -> void:
	flags.clear()
	inventory.clear()
	visited_nodes.clear()
	state_changed.emit()


func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value
	state_changed.emit()


func get_flag(key: String, default: Variant = false) -> Variant:
	return flags.get(key, default)


func mark_visited(node_id: String) -> void:
	if node_id not in visited_nodes:
		visited_nodes.append(node_id)


func add_item(item: String) -> void:
	if item not in inventory:
		inventory.append(item)
		state_changed.emit()
