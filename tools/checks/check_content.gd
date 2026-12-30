extends Check
## Que todo lo que se nombra exista: pantallas, diálogos, páginas y portales. Además abre cada pantalla.

const FLOORS := "res://scenes/floors"
const SCREENS := "res://scenes/screens"
const DIALOGUES := "res://content/dialogue"
const OPENS_SCREEN := r"Game\.open_screen\(\"(\w+)\"\)"
const TRIED_ACTIONS: PackedStringArray = ["abajo", "continuar", "derecha", "continuar", "arriba"]


func run() -> void:
	_check_floors()
	_check_dialogues()
	_check_pages()
	await _check_screens()


func _check_floors() -> void:
	var floors: Dictionary[String, Floor] = {}
	for file in ResourceLoader.list_directory(FLOORS):
		var item: Floor = (load(FLOORS.path_join(file)) as PackedScene).instantiate()
		item.process_mode = PROCESS_MODE_DISABLED
		add_child(item)
		floors[file.get_basename()] = item
	for id in floors:
		for portal in floors[id].portals:
			var exists := floors.has(portal.target_floor) and floors[portal.target_floor].find_portal(portal.target_portal)
			expect(exists, "%s: el portal %s lleva a %s/%s, que no existe" % [id, portal.name, portal.target_floor, portal.target_portal])
		for prop in floors[id].usable:
			var works := prop.screen != "" or prop.dialogue != null or (prop.get_script() as Script) != preload("res://world/prop.gd")
			expect(works, "%s: %s tiene texto, pero no hace nada" % [id, prop.name])
			if prop.screen:
				expect(_screen_exists(prop.screen), "%s: %s abre la pantalla %s, que no existe" % [id, prop.name, prop.screen])
			elif prop.dialogue:
				expect(_has_cue(prop.dialogue, prop.cue), "%s: %s usa la conversación %s, que no existe" % [id, prop.name, prop.cue])
		for npc in floors[id].npcs:
			expect(npc.person != null, "%s: a %s le falta su persona" % [id, npc.name])
			if npc.person:
				expect(npc.person.dialogue != null, "%s no tiene diálogo" % npc.person.name)
				expect(_has_cue(npc.person.dialogue, "inicio") or _has_cue(npc.person.dialogue, "charla"), "%s no tiene ~ inicio ni ~ charla_1" % npc.person.name)
		floors[id].queue_free()


func _check_dialogues() -> void:
	var names: Array = Game.people.values().map(func(person: Person) -> String: return person.name)
	for file in ResourceLoader.list_directory(DIALOGUES):
		var dialogue: DialogueResource = load(DIALOGUES.path_join(file))
		for found in RegEx.create_from_string(OPENS_SCREEN).search_all(FileAccess.get_file_as_string(DIALOGUES.path_join(file))):
			expect(_screen_exists(found.get_string(1)), "%s abre la pantalla %s, que no existe" % [file, found.get_string(1)])
		for character in dialogue.character_names:
			expect(character == "Yo" or character in names, "%s: no hay nadie llamado %s en content/people" % [file, character])


func _check_pages() -> void:
	var urls: Array = WebPage.all().map(func(page: WebPage) -> String: return page.url) + ["tareas.ecci", "tienda.ecci"]
	for task in Task.all():
		expect(task.theory + WebPage.DOMAIN in urls, "Tarea %s: falta la página %s" % [task.id(), task.theory])
	for page in WebPage.all():
		for block in page.blocks:
			expect(not block.begins_with("> ") or block.substr(2) in urls, "%s enlaza a %s, que no existe" % [page.url, block.substr(2)])


## Abre cada pantalla, la deja pintar y pulsa unas teclas. Los errores de script salen en la consola.
func _check_screens() -> void:
	Game.player = (load("res://scenes/world/player.tscn") as PackedScene).instantiate()
	add_child(Game.player)
	Game.player.person = Game.people.player
	Progress.give("calculadora")
	Professor.review = Grading.grade(Task.all()[0], Task.all()[0].starter, 80)
	for file in ResourceLoader.list_directory(SCREENS):
		var screen := (load(SCREENS.path_join(file)) as PackedScene).instantiate() as Screen
		expect(screen != null, "%s no usa un script que herede de Screen" % file)
		if not screen:
			continue
		expect(screen.title != "", "%s no tiene título" % file)
		add_child(screen)
		if screen is CircuitBench:
			await _light_circuits(screen)
		for action in TRIED_ACTIONS:
			for pressed: bool in [true, false]:
				var event := InputEventAction.new()
				event.action = action
				event.pressed = pressed
				Input.parse_input_event(event)
				for i in 3:
					await get_tree().process_frame
		remove_child(screen)
		screen.free()
	Game.player = null


func _light_circuits(bench: CircuitBench) -> void:
	for circuit in Circuit.all():
		bench.show_circuit(circuit)
		bench.toggle_power()
		for i in 3:
			await get_tree().process_frame


static func _screen_exists(id: String) -> bool:
	return ResourceLoader.exists("%s/%s.tscn" % [SCREENS, id])


static func _has_cue(dialogue: DialogueResource, cue: String) -> bool:
	return dialogue != null and (dialogue.cues.has(cue) or dialogue.cues.has(cue + "_1"))
