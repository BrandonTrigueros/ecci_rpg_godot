extends Check
## Que todo lo que se nombra exista: pantallas, diálogos, páginas y portales. Además abre cada pantalla.

const SCREENS := "res://scenes/screens"
const DIALOGUES := "res://content/dialogue"
const OPENS_SCREEN := r"Game\.open_screen\(\"(\w+)\"\)"
const LEAVES_FACT := r"Progress\.fact\(\"(\w+)\"\)"
const TRIED_ACTIONS: PackedStringArray = ["abajo", "continuar", "derecha", "continuar", "arriba"]


func run() -> void:
	for folder: String in [Item.FOLDER, Task.FOLDER, Game.PEOPLE_FOLDER, Memory.FOLDER]:
		var ids := {}
		var paths := {}
		for file in ResourceLoader.list_directory(folder):
			if not file.ends_with(".tres"):
				continue
			var resource: Resource = load(folder.path_join(file))
			var id: String = resource.get("stable_id")
			_check_id(ids, id, resource.resource_path)
			if resource is Task:
				_check_id(paths, resource.file, resource.resource_path)
			if resource is Item:
				expect(resource.price >= 0, "Precio negativo en %s" % file)
	_check_exports()
	_check_floors()
	_check_finishes()
	_check_events()
	_check_dialogues()
	_check_pages()
	await _check_screens()


func _check_id(seen: Dictionary, id: String, location: String) -> void:
	if id.strip_edges().is_empty() or id != id.strip_edges():
		errors.append("Identificador vacío o con espacios en %s" % location)
	elif seen.has(id):
		errors.append("Identificador duplicado '%s' en %s y %s" % [id, location, seen[id]])
	else:
		seen[id] = location


## Con `PackedStringArray = []` el valor inicial es un Array común: el Inspector y la exportación
## pierden en silencio lo que se guarde en esa variable.
func _check_exports() -> void:
	for item in ProjectSettings.get_global_class_list():
		if item.path.begins_with("res://addons/"):
			continue
		var script: Script = load(item.path)
		for property in script.get_script_property_list():
			var initial: Variant = script.get_property_default_value(property.name)
			if property.usage & PROPERTY_USAGE_EDITOR and initial != null:
				expect(typeof(initial) == property.type, "%s: el valor inicial de %s no es del tipo declarado. Si es una lista, quitale `= []`" % [item.path, property.name])


## Las maquetas usan los acabados por su posición y los modelos importados, por su nombre.
func _check_finishes() -> void:
	var table: FinishSet = load(FinishSet.PATH)
	var names := table.finishes.map(func(finish: Finish) -> String: return finish.name)
	expect(names.size() > Maquette.G.LOUVER, "Faltan acabados en %s" % FinishSet.PATH)
	for model in table.models:
		expect(table.models[model] in names, "El modelo %s usa el acabado «%s», que no existe" % [model, table.models[model]])


func _check_events() -> void:
	var seen := {}
	for rule: Dictionary in CampusStory.EVENTS:
		_check_id(seen, rule.id, "CampusStory.EVENTS")


## Que el recuerdo se pueda despertar, terminar y guardar en el álbum.
func _check_memories(floors: Dictionary[String, Floor]) -> void:
	var left := {}
	for file in ResourceLoader.list_directory(DIALOGUES):
		for found in RegEx.create_from_string(LEAVES_FACT).search_all(FileAccess.get_file_as_string(DIALOGUES.path_join(file))):
			left[found.get_string(1)] = file
	for memory in Memory.all():
		var id := memory.stable_id
		for field: String in ["title", "place", "together"] + Array(LastSheet.FRIENDS):
			expect(str(memory.get(field)).strip_edges() != "", "Al recuerdo %s le falta %s" % [id, field])
		expect(memory.step in ["siempre"] + LastSheet.STEPS, "%s espera un hito que no existe" % id)
		if not floors.has(memory.floor_id):
			errors.append("%s ocurre en %s, que no existe o está en pausa" % [id, memory.floor_id])
			continue
		var here := floors[memory.floor_id].usable.filter(func(prop: Prop) -> bool: return memory.room in ["", String(prop.get_parent().name)])
		for object: String in [memory.object] + ([memory.ending_object] if memory.ending_object else []):
			expect(here.any(func(prop: Prop) -> bool: return prop.id() == object), "%s: no hay nada que abra «%s» en %s/%s" % [id, object, memory.floor_id, memory.room])
		if memory.dialogue:
			expect(_has_cue(memory.dialogue, memory.ending), "%s: falta la conversación %s del desenlace" % [id, memory.ending])
			for fact: String in [memory.reward] + memory.captions.keys():
				expect(left.has(fact), "%s: ningún diálogo deja el hecho «%s»" % [id, fact])
		expect(memory.dialogue != null or memory.reward == "", "%s tiene recompensa, pero no desenlace" % id)
		expect(memory.postcard == null or memory.reward != "", "%s tiene postal, pero ningún hecho que la abra" % id)
	for id in floors:
		for node in floors[id].find_children("*", "Node3D"):
			if node is Keepsake:
				expect(left.has(node.fact), "%s/%s espera el hecho «%s», que nadie deja" % [id, node.name, node.fact])


func _check_floors() -> void:
	var boards := {}
	var floors: Dictionary[String, Floor] = {}
	for file in CampusCatalog.files():
		var item: Floor = (load(CampusCatalog.DIR.path_join(file)) as PackedScene).instantiate()
		item.process_mode = PROCESS_MODE_DISABLED
		add_child(item)
		floors[file.get_basename()] = item
	_check_memories(floors)
	# Los pisos en pausa no se juegan, pero tienen que seguir abriendo.
	for id: String in CampusCatalog.PAUSED:
		(load(CampusCatalog.DIR.path_join(id + ".tscn")) as PackedScene).instantiate().free()
	for id in floors:
		for prop in floors[id].props:
			if prop is Whiteboard:
				_check_id(boards, prop.board_id, "%s/%s" % [id, floors[id].get_path_to(prop)])
		for portal in floors[id].portals:
			var exists := floors.has(portal.target_floor) and floors[portal.target_floor].find_portal(portal.target_portal)
			expect(exists, "%s: el portal %s lleva a %s/%s, que no existe" % [id, portal.name, portal.target_floor, portal.target_portal])
			if exists and portal.only_by_code:
				var other: Portal = floors[portal.target_floor].find_portal(portal.target_portal)
				var group := other.get_node_or_null("Grupo")
				expect(other.only_by_code and other.target_floor == id, "%s: falta el regreso en bus" % id)
				if id == "campus":
					expect(group != null and group.get_child_count() == LastSheet.FRIENDS.size()-1, "Faltan asientos al final de La última hoja")
		for prop in floors[id].usable:
			if prop.cue == "bus":
				var bus := floors[id].find_portal("bus")
				expect(bus != null and bus.only_by_code and floors[id].traffic != null, "%s: parada sin portal bus o tráfico" % id)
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
