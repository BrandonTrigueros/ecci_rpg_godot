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
	Progress.money = 1000
	Game.open_screen("shop")
	await _until(func() -> bool: return _main.screens._current != null)
	await _frames(30)
	await _press("interactuar")
	expect(Progress.count("cafe") == 1 and Progress.money == 400, "La tienda no vende con la tecla de interactuar")
	await _press("volver")
	await _press_until_free("La tienda no se cierra")
	Game.player.boost_left = 0
	Progress.use(Item.find("cafe"))
	expect(Game.is_boosted() and Progress.count("cafe") == 0, "El café no da energía")


func _try_travel() -> void:
	var trips := Game.floor_node.portals.map(func(portal: Portal) -> PackedStringArray: return [portal.target_floor, portal.target_portal, portal.name])
	for trip: PackedStringArray in trips:
		await _main.travel(trip[0], trip[1])
		expect(Game.floor_id() == trip[0] and not Game.is_busy(), "No se puede viajar a %s" % trip[0])
		await _main.travel("first", trip[2])
	for id: String in ["campus", "food"]:
		_main.load_floor(id)
		var stop := _main._bus_portal()
		var goal := stop.target_floor
		_main.ride_bus(stop)
		await _until(func() -> bool: return Game.floor_id() == goal and not Game.is_busy())
		expect(Game.floor_id() == goal, "El bus de %s no llega a %s" % [id, goal])
	Progress.money = 700
	_main._on_player_hit(Vector2(5, 0))
	await _press_until_free("El atropello no termina")
	expect(Progress.money == 200, "La clínica no cobra")
	_main.load_floor("first")


func _try_task() -> void:
	var task := Task.all()[0]
	Progress.prints = [{ "file": task.file, "quality": 100, "code": "#include <stdio.h>\nint main() { printf(\"Hola, ECCI!\\n\"); return 0; }" }]
	var before := Progress.money
	Game.talk(load("res://content/dialogue/profesora.dialogue"), "inicio")
	await _until(func() -> bool: return _main.screens._current != null, true)
	await _frames(20)
	expect(Professor.review != null and Professor.review.grade == 100, "La profesora no pone 100 a una tarea perfecta")
	expect(Progress.money == before + task.reward and Progress.prints.is_empty(), "La beca no se paga")
	await _press("volver")
	await _press_until_free("La revisión no se cierra")


## Pide las raquetas a la vendedora usando solo el control.
func _try_gamepad() -> void:
	Progress.items.erase("raquetas")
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
	Game.open_screen("computer")
	await _until(func() -> bool: return _main.screens._current != null)
	await _frames(20)
	var task := Task.all()[0]
	var computer: Computer = _main.screens._current
	computer.open_file(task.file)
	await _frames(2)
	var editor: FileEditor = computer._windows[task.file].get_node("%Body").get_child(-1)
	(editor.get_node("%BlocksToggle") as Button).button_pressed = true
	for block in editor.get_node("%BlockList").get_children():
		if (block as Button).text.contains("\"Hola, ECCI!"):
			(block as Button).pressed.emit()
	await editor._test()
	expect((editor.get_node("%Output") as Label).text.begins_with("Cumple"), "Los bloques no resuelven la tarea: %s" % (editor.get_node("%Output") as Label).text)
	expect(ComputerFiles.read(task.file).contains("  printf(\"Hola, ECCI!"), "El editor no guarda el archivo")
	await _press("volver")
	await _press_until_free("La computadora no se cierra")


func _try_saving() -> void:
	var before := {}
	for field in Progress.FIELDS:
		before[field] = Progress.get(field)
	Progress.path = "user://prueba.cfg"
	Progress.saving = true
	Progress.save()
	Progress.saving = false
	Progress.reset()
	Progress.load_game()
	for field in Progress.FIELDS:
		expect(Progress.get(field) == before[field], "No se guarda bien: %s" % field)
	DirAccess.remove_absolute(Progress.path)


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
