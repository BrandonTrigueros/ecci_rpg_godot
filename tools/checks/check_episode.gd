extends "res://tools/checks/check_play.gd"
## Prueba el episodio con los mismos nodos y señales que recibe el jugador.


func run() -> void:
	await _frames(2)
	Progress.reset()
	var aspect := get_window().content_scale_aspect
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	Engine.time_scale = SPEED_UP
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	await _frames(5)
	expect(Progress.party.positions.size() == 4, "Faltan puntos de inicio")
	var home := Game.player.global_position
	_main.menu.open()
	_main.menu._show_characters()
	(_main.menu._character_list.get_node("purple") as Button).pressed.emit()
	await _frames(4)
	expect(Progress.character == "purple" and not Game.is_busy(), "El menú no cambió a BT")
	_main.change_friend("player")
	expect(Progress.money == Wallet.STARTING_MONEY, "El menú perdió el dinero de Jose")
	Progress.give("cafe", 2)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_TAB
	key.pressed = true
	expect(key.is_action_pressed("grupo"), "Tab no abre el grupo")
	Input.parse_input_event(key)
	await _until(_screen_ready)
	if not _screen_ready():
		errors.append("El grupo no abre con Tab")
		return
	_main.change_friend("red")
	expect(Progress.character == "player", "Se cambió de personaje durante una transacción")
	_check_layout()
	await _press("interactuar")
	await _until(_free)
	expect(Progress.episode.step == "debug" and Progress.episode.promise, "Se perdió la respuesta inicial")
	await _press_button(JOY_BUTTON_X)
	await _until(_screen_ready)
	if not _screen_ready():
		errors.append("El grupo no abre con X")
		return
	(_main.screens._current.get_node("%Contacts/red") as Button).pressed.emit()
	await _until(_free)
	expect(Progress.character == "red" and Progress.money == 0 and Progress.count("cafe") == 0, "Perfil de Dav contaminado")
	_check_friends()
	var task := Task.find(LastSheet.TASK)
	Progress.set_file(task.file, "intento propio")
	_main.interact(Game.floor_node.get_node("lab103/station-1-1"))
	await _until(_free, true)
	expect(Progress.episode.step == "printer" and Progress.episode.helpers.get("code") == "red", "No se valida el programa guiado")
	expect(ComputerFiles.read("documentos/intento_1.c") == "intento propio", "Se perdió el intento personal")
	_main.interact(Game.floor_node.get_node("lab103/printer"))
	await _until(_screen_ready)
	if not _screen_ready():
		errors.append("No abrió la impresora")
		return
	_main.screens._current.call("_start")
	expect(Progress.episode.step == "rescue" and Progress.inventory.sheets == 0, "La impresora no atascó la hoja")
	await _press_until_free("No se cerró la impresora")
	_main.change_friend("marquito")
	_check_friends()
	_try_saving()
	_main.start_game()
	expect(Progress.character == "marquito" and Progress.episode.step == "rescue", "No se reanudó la crisis")
	_main.change_friend("purple")
	_main.interact(Game.floor_node.get_node("ti-room/soporte"))
	await _until(_free, true)
	expect(Progress.episode.route == "support" and Progress.episode.helpers.get("delivery") == "purple", "TI no envió el archivo")
	_try_saving()
	_main.change_friend("player")
	expect(Game.player.global_position.is_equal_approx(home) and Progress.count("cafe") == 2, "Se perdió el punto de Jose o su mochila")
	_main.interact(Game.floor_node.get_node("lab101/profesora"))
	await _until(_screen_ready, true)
	expect(Progress.episode.step == "bus" and Progress.episode.grade == 100, "La defensa de Jose no aprobó")
	await _press_until_free("No se cerró la revisión")
	if Progress.episode.step != "bus":
		return
	await _main.travel("campus", "ecci")
	var outside := Game.player.global_position
	_main.change_friend("red")
	expect(Game.floor_id() == "first", "Dav apareció en el campus")
	Progress.add_print(task.file, Progress.episode.tested_code, 100)
	expect(Progress.hand_in(Progress.academics.prints[0], task, 100) == 0, "El cambio de amigo duplicó la beca")
	_main.change_friend("player")
	expect(Game.floor_id() == "campus" and Game.player.global_position.is_equal_approx(outside), "Jose perdió el piso al cambiar")
	_main.interact(Game.floor_node.get_node("campus-sidewalk/stop"))
	await _until(_free, true)
	expect(Progress.episode.step == "end" and Progress.episode.memory() == "kept" and Game.floor_id() == "pretil", "No se cumplió la promesa en el bus")
	_check_friends()
	_try_saving()
	_main._open_group()
	await _until(_screen_ready)
	_check_layout()
	await _press_until_free("No se cerró el grupo")
	await _other_routes(task)
	Progress.reset()
	get_window().content_scale_aspect = aspect
	Engine.time_scale = 1


func _other_routes(task: Task) -> void:
	Progress.reset()
	_main.start_game()
	Progress.begin_episode(false)
	Game.open_screen("computer")
	await _until(_screen_ready)
	var pc := _main.screens._current as Computer
	if not pc or not pc._windows.has(task.file):
		errors.append("No se abrió el promedio en el editor")
		return
	var editor: FileEditor = pc._windows[task.file].get_node("%Body").get_child(-1)
	await editor._test()
	expect(Progress.episode.step == "debug", "Un archivo incompleto se aceptó")
	editor._code.text = TaskSolution.for_task(task).program(task)
	await editor._test()
	expect(Progress.episode.step == "printer", "Probar no conecta con el episodio")
	await _press_until_free("No se cerró el editor")
	Progress.jam_printer()
	_main.change_friend("purple")
	_main.interact(Game.floor_node.get_node("ti-room/soporte"))
	await _choose_second()
	expect(Progress.episode.helpers.get("hint") == "purple", "El esquema de TI no llegó al grupo")
	_main.change_friend("marquito")
	_main._open_group()
	await _until(_screen_ready)
	_check_layout()
	await _press_until_free("No se cerró el grupo durante el rescate")
	Game.open_screen("bench")
	await _until(_screen_ready)
	var bench := _main.screens._current as CircuitBench
	expect(bench._circuit.id == "led" and bench._message.contains("390"), "Marquito no recibió el esquema de BT")
	bench._values.r = 390.0
	bench.toggle_power()
	expect(Progress.episode.route == "circuit" and Progress.money == 500, "El LED no habilitó la entrega")
	await _press_until_free("No se cerró el banco")
	Progress.hand_in(Professor.offers()[0], task, 100)
	Progress.finish_episode(false)
	expect(Progress.episode.memory() == "warned", "No se recordó el aviso")
	Progress.reset()
	_main.start_game()
	Progress.begin_episode(true)
	Game.fix_average()
	Progress.jam_printer()
	for item in Item.from(Item.Source.TIENDA):
		if item.paper_sheets > 0:
			Progress.buy(item)
			break
	Game.open_screen("printer")
	await _until(_screen_ready)
	var printer := _main.screens._current
	printer.call("_start")
	printer.call("_drop_sheet")
	printer.set("_skew", 0.0)
	printer.set("_good_time", 6.0)
	printer.call("_finish")
	expect(Progress.episode.route == "paper" and not Professor.offers().is_empty(), "No se puede reimprimir con papel nuevo")
	await _press_until_free("No se cerró la impresora")
	Progress.hand_in(Professor.offers()[0], task, 60)
	expect(Progress.episode.step == "debug", "Una mala entrega no deja reintentar")
	Game.fix_average()
	Progress.jam_printer()
	Progress.digital_delivery("support")
	Progress.hand_in(Professor.offers()[0], task, 100)
	await _main.travel("campus", "ecci")
	_main.interact(Game.floor_node.get_node("campus-sidewalk/stop"))
	await _choose_second()
	expect(Progress.episode.memory() == "broken" and Game.floor_id() == "pretil", "No viajó solo")
	_main.change_friend("red")
	expect(Game.floor_id() == "first", "El bus se llevó al resto sin permiso")
	_main.interact(Game.floor_node.get_node("lab101/wall_board_1"))
	await _until(_free, true)
	expect(Progress.episode.memory() == "repaired" and Progress.episode.helpers.get("apology") == "red", "No se pudo responder el recado")
	_try_saving()
	for promised: bool in [true, false]:
		var ep := LastSheet.new()
		ep.begin(promised)
		ep.tested("player", "prueba")
		ep.jam("red")
		ep.submitted("purple", "support")
		ep.reviewed("marquito", 80)
		ep.finish("player", not promised)
		expect(ep.memory() == ("broken" if promised else "surprise"), "No se recordó el cambio de planes")


func _choose_second() -> void:
	await _until(func() -> bool: return _main.balloon._choices.get_child_count() > 1, true)
	if _main.balloon._choices.get_child_count() > 1:
		(_main.balloon._choices.get_child(1) as Button).pressed.emit()
	await _until(_free, true)


func _screen_ready() -> bool:
	return _main.screens._current != null and not _main.screens._fading


func _free() -> bool:
	return not Game.is_busy()


func _check_friends() -> void:
	var seen := [Progress.character]
	for npc in Game.floor_node.npcs:
		if npc.person.playable:
			expect(not seen.has(npc.person.stable_id), "Amigo duplicado")
			seen.append(npc.person.stable_id)
	expect(seen.size() == 4, "Falta un amigo en el primer piso")


func _check_layout() -> void:
	var phone := _main.screens._current
	for column: Control in [phone.get_node("%Contacts"), phone.get_node("%Chat")]:
		var corner := column.get_global_rect().end
		var bounds := get_viewport().get_visible_rect().size
		expect(corner.x <= bounds.x and corner.y <= bounds.y and column.get_combined_minimum_size().y <= 565, "Se sale el teléfono de pantalla %s" % corner)


func _until(condition: Callable, pressing := false) -> void:
	for i in (100 if pressing else 400):
		if condition.call():
			return
		if pressing:
			await _press("interactuar")
		else:
			await _frames(1)
	errors.append("No se alcanzó %s en %s" % [condition.get_method(), Progress.episode.step])
