extends Control

@onready var _story_text: RichTextLabel = $VBox/StoryText
@onready var _choices: VBoxContainer = $VBox/ChoiceContainer


func _ready() -> void:
	StoryEngine.node_changed.connect(_display_node)
	_display_node(StoryEngine.start())


func _display_node(node_data: Dictionary) -> void:
	_story_text.text = node_data.get("text", "")

	for child in _choices.get_children():
		child.queue_free()

	var choices: Array = node_data.get("choices", [])
	for i in choices.size():
		var btn := Button.new()
		btn.text = choices[i].get("text", "")
		btn.pressed.connect(_on_choice.bind(i))
		_choices.add_child(btn)

	if choices.is_empty():
		var btn := Button.new()
		btn.text = "Play again"
		btn.pressed.connect(_on_restart)
		_choices.add_child(btn)


func _on_choice(index: int) -> void:
	StoryEngine.make_choice(index)


func _on_restart() -> void:
	_display_node(StoryEngine.start())
