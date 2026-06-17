extends Node2D

func _ready():
	var bg = ColorRect.new()
	bg.color = Color(0.15, 0.2, 0.35)
	bg.size = Vector2(640, 480)
	add_child(bg)

	var label = Label.new()
	label.text = "Hello from Godot 4.6"
	label.position = Vector2(200, 210)
	add_child(label)

	# Wait two frames so the renderer has time to draw
	await get_tree().process_frame
	await get_tree().process_frame

	_save_screenshot()
	get_tree().quit()


func _save_screenshot():
	var tex = get_viewport().get_texture()
	if tex == null:
		push_error("screenshot: no viewport texture (headless mode?)")
		return
	var image = tex.get_image()
	if image == null:
		push_error("screenshot: get_image() returned null")
		return
	var base = ProjectSettings.globalize_path("res://")
	var path = base + "../screenshots/latest.png"
	var err = image.save_png(path)
	if err == OK:
		print("screenshot -> " + path)
	else:
		push_error("screenshot: save_png failed (err=" + str(err) + ")")
