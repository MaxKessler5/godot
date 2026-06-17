extends Node
## Integration test: verifies story loads and state initializes correctly.
## Exits 0 on all pass, 1 on any failure.

var _passed := 0
var _failed := 0


func _ready() -> void:
	print("\n=== [game_text] Integration: startup ===")

	_check("EventBus autoload accessible",               _test_event_bus_accessible)
	_check("GameState autoload accessible",              _test_game_state_accessible)
	_check("StoryEngine autoload accessible",            _test_story_engine_accessible)
	_check("StoryEngine loaded story data",              _test_story_loaded)
	_check("Story has at least one node",                _test_story_has_nodes)
	_check("Story starts at 'intro' node",               _test_story_start)
	_check("First node has choices",                     _test_first_node_choices)
	_check("Making a choice advances the story",         _test_make_choice)
	_check("GameState tracks visited nodes",             _test_visited_tracking)
	_check("GameState.set_flag() / get_flag() round-trip", _test_flags)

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


func _test_story_engine_accessible() -> bool:
	return is_instance_valid(StoryEngine)


func _test_story_loaded() -> bool:
	return StoryEngine.is_loaded()


func _test_story_has_nodes() -> bool:
	return StoryEngine.node_count() > 0


func _test_story_start() -> bool:
	var node := StoryEngine.start()
	return node.has("text") and StoryEngine.get_current_id() == "intro"


func _test_first_node_choices() -> bool:
	StoryEngine.start()
	var choices: Array = StoryEngine.get_current_node().get("choices", [])
	return choices.size() >= 1


func _test_make_choice() -> bool:
	StoryEngine.start()
	var next := StoryEngine.make_choice(0)
	return next.has("text") and StoryEngine.get_current_id() != "intro"


func _test_visited_tracking() -> bool:
	StoryEngine.start()
	StoryEngine.make_choice(0)
	return GameState.visited_nodes.size() > 0


func _test_flags() -> bool:
	GameState.reset()
	GameState.set_flag("test_key", 42)
	return GameState.get_flag("test_key") == 42
