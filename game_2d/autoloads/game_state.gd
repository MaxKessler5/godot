extends Node
## Authoritative game state. Persists across scene changes.
## All mutable game data lives here; scenes read it, never own it.

signal state_reset

var score: int = 0
var lives: int = 3
var current_level: String = ""
var _initialized: bool = false


func _ready() -> void:
	_initialized = true


func is_initialized() -> bool:
	return _initialized


func reset() -> void:
	score = 0
	lives = 3
	current_level = ""
	state_reset.emit()


func add_score(amount: int) -> void:
	score += amount
	EventBus.score_changed.emit(score)
