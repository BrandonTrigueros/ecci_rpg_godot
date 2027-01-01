extends Node
## Captura el juego en varios puntos, sin tocar la partida guardada. Uso:
##   godot --path . res://tools/screenshot.tscn -- lista.json carpeta
## La lista es [{ "name", "floor", "x", "z", "facing" (0-3), "wait", "screen", "press": [acciones] }].

var _main: Main


func _ready() -> void:
	Progress.saving = false
	Progress.reset()
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 2 or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(arguments[1])) != OK:
		printerr("Indicá lista.json y la carpeta de destino.")
		get_tree().quit(1)
		return
	var shots: Variant = JSON.parse_string(FileAccess.get_file_as_string(arguments[0]))
	if shots is not Array or shots.is_empty():
		printerr("Se necesita una lista de capturas.")
		get_tree().quit(1)
		return
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.audio.enabled = false
	add_child(_main)
	for shot: Dictionary in shots:
		if not shot.has("name") or shot.name is not String or not shot.name.is_valid_filename() \
				or (shot.has("floor") and not CampusCatalog.available(shot.floor)):
			printerr("Nombre o piso de captura inválido.")
			get_tree().quit(1)
			return
		await _take(shot, arguments[1])
	if _main.screens._current and not _main.screens._fading:
		_main.screens._current.close()
		await get_tree().create_timer(0.75).timeout
	_main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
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
	var sky := _main.weather
	sky.override_time = int(shot.get("hour", -1))
	sky.override_rain = int(shot.get("rain", -1))
	sky.sun_enabled = shot.get("sun", true)
	sky.depth_enabled = shot.get("depth", true)
	sky.texture_detail = shot.get("detail", true)
	sky.refresh(_main._light, _main.audio, true)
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
	var error := get_viewport().get_texture().get_image().save_png(folder.path_join("%s.png" % shot.name))
	if error != OK:
		push_error("No se guardó %s" % shot.name)
		get_tree().quit(1)
		return
	print("%s: %d fps" % [shot.name, Engine.get_frames_per_second()])
