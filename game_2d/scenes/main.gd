extends Node2D

func _ready() -> void:
	GameState.reset()

	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.12, 0.18)
	bg.size = Vector2(640, 480)
	add_child(bg)

	var label := Label.new()
	label.text = "Game 2D — ready"
	label.position = Vector2(240, 220)
	add_child(label)

	_maybe_capture_screenshot()


func _maybe_capture_screenshot() -> void:
	if not "--screenshot" in OS.get_cmdline_user_args():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	var path := ProjectSettings.globalize_path("res://") + "../screenshots/2d/latest.png"
	img.save_png(path)
	print("screenshot -> " + path)
	get_tree().quit()
