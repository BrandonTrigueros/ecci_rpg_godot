extends Check
## Una partida corta dentro del juego real: conversar, comprar, viajar, imprimir y entregar una tarea.

const SPEED_UP := 6
const PATIENCE_FRAMES := 1200

var _main: Main


func run() -> void:
	Engine.time_scale = SPEED_UP
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	await _frames(5)
	expect(Game.floor_id() == "first" and not Game.is_busy(), "La partida no empieza en el primer piso")
	await _try_people()
	await _try_shop()
	await _try_travel()
	await _try_task()
	await _try_gamepad()
	await _try_computer()
	_try_saving()


## Habla con todas las personas y usa todos los objetos del primer piso sin que nada quede trabado.
func _try_people() -> void:
	var floor_node := Game.floor_node
	var targets: Array[Node3D] = []
	targets.assign(floor_node.npcs)
	targets.append_array(floor_node.usable)
	for target in targets:
		if target is Prop and (target as Prop).screen:
			continue
		_main.interact(target)
		await _press_until_free("%s no termina" % target.name)
		if Game.is_busy():
			return


func _try_shop() -> void:
	var catalog := Item.from(Item.Source.TIENDA)
	if catalog.is_empty():
		errors.append("La tienda no tiene productos para probar una compra")
		return
	var item := catalog[0]
	Progress.wallet.balance = item.price + 137
	var initial_money := Progress.money
	var initial_count := Progress.count(item.id())
	var initial_sheets := Progress.inventory.sheets
	Game.open_screen("shop")
	await _until(func() -> bool: return _main.screens._current != null and not _main.screens._fading)
	await _press("interactuar")
	expect(Progress.money == initial_money - item.price, "Cobro incorrecto al comprar %s (saldo %d)" % [item.name, Progress.money])
	if item.paper_sheets > 0:
		expect(Progress.inventory.sheets == initial_sheets + item.paper_sheets, "No entrega las hojas compradas")
	else:
		expect(Progress.count(item.id()) == initial_count + 1, "No entrega %s al comprar" % item.name)
	await _press("volver")
	await _press_until_free("La tienda no se cierra")
	# La mecánica de energía se prueba incluso si cambia el surtido de la tienda.
	var drink := Item.new()
	drink.stable_id = "prueba_energia"
	drink.boost_speed = 1.5
	drink.boost_seconds = 10
	Game.player.boost_left = 0
	Progress.give(drink.id())
	Progress.use(drink)
	expect(Game.is_boosted() and Progress.count(drink.id()) == 0, "El consumible no da energía")


func _try_travel() -> void:
	var trips := Game.floor_node.portals.map(func(portal: Portal) -> PackedStringArray: return [portal.target_floor, portal.target_portal, portal.name])
	for trip: PackedStringArray in trips:
		await _main.travel(trip[0], trip[1])
		expect(Game.floor_id() == trip[0] and not Game.is_busy(), "No se puede viajar a %s" % trip[0])
		await _main.travel("first", trip[2])
	for id: String in ["campus", "pretil"]:
		_main.load_floor(id)
		var stop := _main._bus_portal()
		var goal := stop.target_floor
		_main.ride_bus(stop)
		await _until(func() -> bool: return Game.floor_id() == goal and not Game.is_busy())
		expect(Game.floor_id() == goal, "El bus de %s no llega a %s" % [id, goal])
	var before := Progress.money
	_main._on_player_hit(Vector2(5, 0))
	await _press_until_free("El atropello no termina")
	expect(Progress.money == maxi(0, before - Main.CLINIC_COST), "La clínica no cobra")
	_main.load_floor("first")


func _try_task() -> void:
	var task := Task.all()[0]
	var solution := TaskSolution.for_task(task)
	if not solution:
		errors.append("Falta la solución de %s" % task.id())
		return
	Progress.add_print(task.file, solution.program(task), 100)
	var before := Progress.money
	Game.talk(load("res://content/dialogue/profesora.dialogue"), "inicio")
	await _until(func() -> bool: return _main.screens._current != null, true)
	await _frames(20)
	expect(Professor.review != null and Professor.review.grade == 100, "La profesora no pone 100 a una tarea perfecta")
	expect(Progress.money == before + task.reward and Progress.academics.prints.is_empty(), "La beca no se paga")
	await _press("volver")
	await _press_until_free("La revisión no se cierra")


## Pide las raquetas a la vendedora usando solo el control.
func _try_gamepad() -> void:
	Progress.give("raquetas", -Progress.count("raquetas"))
	Game.talk(load("res://content/dialogue/vendedora.dialogue"), "inicio")
	await _until(func() -> bool: return get_viewport().gui_get_focus_owner() is Button)
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_A)
	expect(InputDevice.gamepad, "No se detecta el control")
	for i in PATIENCE_FRAMES / 4:
		if not Game.is_busy():
			break
		await _press_button(JOY_BUTTON_A)
	expect(Progress.count("raquetas") == 1, "No se puede elegir una respuesta con el control")


## Resuelve la primera tarea con bloques y usa Probar.
func _try_computer() -> void:
	var task := Task.all()[0]
	var solution := TaskSolution.for_task(task)
	if not solution or not task.starter.contains(solution.placeholder):
		errors.append("Revisa la solución de %s" % task.id())
		return
	Game.open_screen("computer")
	await _until(func() -> bool: return _main.screens._current != null)
	await _frames(20)
	var computer: Computer = _main.screens._current
	computer.open_file(task.file)
	await _frames(2)
	var editor: FileEditor = computer._windows[task.file].get_node("%Body").get_child(-1)
	(editor.get_node("%BlocksToggle") as Button).button_pressed = true
	var line := task.starter.left(task.starter.find(solution.placeholder)).count("\n")
	# Quita el marcador y pulsa los bloques que corresponden a esta tarea.
	editor._code.set_caret_line(line)
	for i in solution.placeholder.count("\n") + 1:
		editor._erase_line()
	editor._code.set_caret_line(line - 1)
	for expected in solution.lines:
		for block: Button in editor.get_node("%BlockList").get_children():
			if block.text == expected:
				block.pressed.emit()
				break
	await editor._test()
	expect((editor.get_node("%Output") as Label).text.begins_with("Cumple"), "Los bloques no resuelven la tarea: %s" % (editor.get_node("%Output") as Label).text)
	var expected_program := "\n".join(FileEditor.indent(solution.program(task).split("\n")))
	expect(ComputerFiles.read(task.file) == expected_program, "El editor no guarda el archivo")
	await _press("volver")
	await _press_until_free("La computadora no se cierra")


func _try_saving() -> void:
	var before := Progress.snapshot().duplicate(true)
	var real_store := Progress.store
	Progress.store = SaveStore.new("user://prueba_%s.cfg" % Time.get_ticks_usec())
	expect(Progress.load_game() == ERR_FILE_NOT_FOUND, "La ruta temporal ya existe")
	Progress.saving = true
	Progress.save()
	Progress.saving = false
	Progress.reset()
	expect(Progress.load_game() == OK and Progress.snapshot() == before, "La partida no sobrevive al guardado y la carga")
	DirAccess.remove_absolute(Progress.store.path)
	Progress.store = real_store


## Avanza la conversación hasta que el juego quede libre.
func _press_until_free(message: String) -> void:
	for i in PATIENCE_FRAMES / 4:
		if not Game.is_busy():
			return
		await _press("volver")
	expect(false, message)


func _press(action: String) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		if action == "interactuar":
			var key := InputEventKey.new()
			key.physical_keycode = KEY_E
			key.pressed = pressed
			Input.parse_input_event(key)
		else:
			Input.parse_input_event(event)
		await _frames(2)


func _press_button(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _until(condition: Callable, pressing := false) -> void:
	for i in PATIENCE_FRAMES:
		if condition.call():
			return
		if pressing:
			await _press("interactuar")
		else:
			await _frames(1)


func _frames(amount: int) -> void:
	for i in amount:
		await get_tree().process_frame
