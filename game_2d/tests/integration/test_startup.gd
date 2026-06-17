extends Node
## Integration test: verifies the game initializes correctly.
## Exits 0 on all pass, 1 on any failure.

var _passed := 0
var _failed := 0


func _ready() -> void:
	print("\n=== [game_2d] Integration: startup ===")

	_check("EventBus autoload accessible",              _test_event_bus_accessible)
	_check("GameState autoload accessible",             _test_game_state_accessible)
	_check("SceneManager autoload accessible",          _test_scene_manager_accessible)
	_check("GameState initializes with 3 lives",        _test_initial_lives)
	_check("GameState initializes with 0 score",        _test_initial_score)
	_check("GameState.reset() fires state_reset signal",_test_reset_signal)
	_check("SceneManager.get_current_scene_path() is string", _test_scene_path_type)

	print("\n--- %d passed  %d failed ---\n" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _check(name: String, fn: Callable) -> void:
	var ok: bool = fn.call()
	print(("  [PASS] " if ok else "  [FAIL] ") + name)
	if ok:
		_passed += 1
	else:
		_failed += 1


func _test_event_bus_accessible() -> bool:
	return is_instance_valid(EventBus)


func _test_game_state_accessible() -> bool:
	return is_instance_valid(GameState)


func _test_scene_manager_accessible() -> bool:
	return is_instance_valid(SceneManager)


func _test_initial_lives() -> bool:
	return GameState.lives == 3


func _test_initial_score() -> bool:
	return GameState.score == 0


func _test_reset_signal() -> bool:
	var fired := [false]
	GameState.state_reset.connect(func(): fired[0] = true, CONNECT_ONE_SHOT)
	GameState.reset()
	return fired[0]


func _test_scene_path_type() -> bool:
	return typeof(SceneManager.get_current_scene_path()) == TYPE_STRING
