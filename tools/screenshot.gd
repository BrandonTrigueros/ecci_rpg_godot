extends Node
## Captura el juego en varios puntos, sin tocar la partida guardada. Uso:
##   godot --path . res://tools/screenshot.tscn -- lista.json carpeta
## La lista es [{ "name", "floor", "x", "z", "facing" (0-3), "wait", "screen", "press": [acciones] }].

var _main: Main


func _ready() -> void:
	Progress.saving = false
	var arguments := OS.get_cmdline_user_args()
	var shots: Array = JSON.parse_string(FileAccess.get_file_as_string(arguments[0]))
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	for shot: Dictionary in shots:
		await _take(shot, arguments[1])
	get_tree().quit()


func _take(shot: Dictionary, folder: String) -> void:
	if shot.has("floor") and shot.floor != Game.floor_id():
		_main.load_floor(shot.floor)
	if shot.has("x"):
		_main._put_player(Vector3(shot.x, 0, shot.z), int(shot.get("facing", 0)))
	for field: String in shot.get("progress", {}):
		var value: Variant = shot.progress[field]
		match field:
			"money": Progress.wallet.balance = int(value)
			"items", "sheets": Progress.inventory.set(field, value)
			"files", "tasks", "grades", "circuits", "prints": Progress.academics.set(field, value)
			_: Progress.set(field, value)
	if shot.has("screen"):
		Game.open_screen(shot.screen)
	if shot.has("eval"):
		var expression := Expression.new()
		expression.parse(shot.eval, ["main", "game", "progress"])
		expression.execute([_main, Game, Progress])
	await get_tree().create_timer(shot.get("wait", 1.0)).timeout
	for action: String in shot.get("press", []):
		for pressed: bool in [true, false]:
			var event := InputEventAction.new()
			event.action = action
			event.pressed = pressed
			Input.parse_input_event(event)
			await get_tree().process_frame
		await get_tree().create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("%s.png" % shot.name))
	print("%s: %d fps" % [shot.name, Engine.get_frames_per_second()])
