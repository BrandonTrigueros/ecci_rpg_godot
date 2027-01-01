extends Check
## Compatibilidad de partidas y reglas que no necesitan abrir una pantalla.
var _path := "user://prueba_guardado_%d.cfg" % Time.get_ticks_usec()


func run() -> void:
	var old_store := Progress.store
	var previous_character := Progress.character
	Progress.store = SaveStore.new(_path)
	Progress.reset()
	_check_rules()
	_check_upgrade()
	_check_version_one()
	_check_version_two()
	_check_retired_stops()
	_check_incompatible()
	Progress.store = old_store
	Progress.character = previous_character
	Progress.reset()
	for suffix: String in ["", ".v0.bak", ".v1.bak", ".v2.bak", ".v3.bak", ".tmp"]:
		if FileAccess.file_exists(_path + suffix):
			DirAccess.remove_absolute(_path + suffix)


func _check_rules() -> void:
	var pack := Item.new()
	pack.stable_id = "papel_de_prueba"
	pack.paper_sheets = 7
	pack.price = Progress.money + 1
	var before := Progress.snapshot().duplicate(true)
	expect(not Progress.buy(pack) and before == Progress.snapshot(), "Una compra rechazada modificó la partida")
	pack.price = Progress.money
	expect(Progress.buy(pack) and Progress.money == 0, "Debe poder gastarse el saldo exacto")
	expect(Progress.inventory.sheets == before.sheets + pack.paper_sheets, "No se respeta el tamaño del paquete")
	for i in Progress.inventory.sheets:
		expect(Progress.take_sheet(), "No se pudo consumir una hoja")
	expect(not Progress.take_sheet() and Progress.inventory.sheets == 0, "El papel no puede quedar en negativo")
	expect(Progress.solve_circuit("prueba", 60) and not Progress.solve_circuit("prueba", 60) and Progress.money == 60, "Premio de circuito duplicado")
	var task := Task.all()[0]
	Progress.add_print(task.file, "prueba", 100)
	var sheet := Progress.academics.prints[0]
	expect(Progress.hand_in(sheet, task, 100) == task.reward, "Falta el premio de la primera entrega")
	expect(Progress.hand_in(sheet, task, 100) == 0, "Una impresión gastada se volvió a cobrar")
	Progress.add_print(task.file, "otro intento", 100)
	expect(Progress.hand_in(Progress.academics.prints[0], task, 90) == 0 and Progress.academics.grades[task.id()] == 100, "Una nota inferior reemplazó la mejor")
	Progress.draw_on_board("aula", PackedByteArray([1, 2]))
	Progress.switch_to("purple")
	expect(Progress.boards.has("aula") and Progress.academics.tasks.is_empty(), "La pizarra es compartida y el expediente es personal")


func _check_upgrade() -> void:
	# Estructura exacta previa a la versión 1, sin metadatos ni task_id.
	var old := ConfigFile.new()
	var sheets: Array[Dictionary] = [{"file": "tareas/1_hola.c", "quality": 88, "code": "programa"}]
	old.set_value("partida", "character", "purple")
	old.set_value("partida", "money", 2350)
	old.set_value("partida", "sheets", 4)
	old.set_value("partida", "items", {"cafe": 2, "retirado": 1})
	old.set_value("partida", "tasks", PackedStringArray(["hola"]))
	old.set_value("partida", "grades", {"hola": 87})
	old.set_value("partida", "files", {"tareas/1_hola.c": "programa"})
	old.set_value("partida", "circuits", PackedStringArray(["prueba"]))
	old.set_value("partida", "prints", sheets)
	old.set_value("partida", "records", {"snake": 15})
	old.set_value("partida", "boards", {"first/lab101/wall_board_1": PackedByteArray([1, 2, 3])})
	expect(old.save(_path) == OK, "No se pudo preparar la partida antigua")
	var original := FileAccess.get_file_as_bytes(_path)
	if Progress.load_game() != OK:
		errors.append("No se pudo migrar la partida de la versión anterior")
		return
	expect(Game.people.has(Progress.character) and Progress.character == "purple", "Se perdió el protagonista")
	expect(Progress.money == 2350 and Progress.count("cafe") == 2 and Progress.count("retirado") == 1, "Se perdió el inventario anterior")
	expect(Progress.academics.prints[0].task_id == "hola" and Progress.academics.grades.hola == 87, "Se perdió la tarea anterior")
	var expected := Progress.snapshot().duplicate(true)
	expect(Progress.store.write(expected) == OK, "No se pudo guardar la migración")
	expect(FileAccess.get_file_as_bytes(_path + ".v0.bak") == original, "El respaldo no coincide con la partida antigua")
	var current := ConfigFile.new()
	expect(current.load(_path) == OK and current.get_value("meta", "version") == SaveStore.VERSION, "Falta la versión del archivo")
	Progress.reset()
	expect(Progress.load_game() == OK and Progress.snapshot() == expected, "El guardado migrado no es estable")


func _check_version_one() -> void:
	var version_one := ConfigFile.new()
	version_one.set_value("meta", "version", 1)
	var saved := Progress.snapshot()
	for key: String in saved:
		if key not in ["party", "episode"]:
			version_one.set_value("partida", key, saved[key])
	expect(version_one.save(_path) == OK, "No se preparó el formato 1")
	var original := FileAccess.get_file_as_bytes(_path)
	Progress.reset()
	expect(Progress.load_game() == OK and Progress.snapshot() == saved, "Se perdió el progreso del formato 1")
	expect(Progress.store.write(saved) == OK and FileAccess.get_file_as_bytes(_path + ".v1.bak") == original, "Falta el respaldo del formato 1")


func _check_version_two() -> void:
	var old := ConfigFile.new()
	old.set_value("meta", "version", 2)
	Progress.party.remember("player", "first", Vector3(4,0,28.5), 0, "Entrada")
	Progress.party.remember("red", "second", Vector3(42,0,9), 0, "Tienda")
	Progress.party.remember("purple", "first", Vector3(-5,0,4), 0, "101")
	Progress.party.remember("marquito", "first", Vector3(45,0,3.5), 0, "Pasillo")
	var saved := Progress.snapshot()
	for key: String in saved:
		old.set_value("partida", key, saved[key])
	old.save(_path)
	var original := FileAccess.get_file_as_bytes(_path)
	expect(Progress.load_game() == OK, "Error al compactar pasillos")
	var pos := Progress.party.positions
	expect(pos.player.at.z == 26.5 and pos.red.at.z == 7 and pos.purple.at.z == 4 and pos.marquito.at.z == 2.5, "Posiciones antiguas mal trasladadas")
	expect(Progress.store.write(Progress.snapshot()) == OK and FileAccess.get_file_as_bytes(_path + ".v2.bak") == original, "Falta respaldo del mapa anterior")


func _check_retired_stops() -> void:
	var old := ConfigFile.new()
	old.set_value("meta", "version", 3)
	for i in 4:
		Progress.party.remember(LastSheet.FRIENDS[i], ["food","lucy","chou","subway"][i], Vector3.ZERO, 2, "Local")
	var saved := Progress.snapshot().duplicate(true)
	for key: String in saved:
		old.set_value("partida", key, saved[key])
	old.save(_path)
	var original := FileAccess.get_file_as_bytes(_path)
	expect(Progress.load_game() == OK, "No migró el barrio en pausa")
	var spots: Array[Vector3] = []
	for spot: Dictionary in Progress.party.positions.values():
		expect(spot.floor == "campus" and spot.at.z == 15 and spot.at not in spots, "Llegada incorrecta")
		spots.append(spot.at)
	expect(spots.size() == 4 and Progress.money == saved.money, "Se perdió el grupo o su plata")
	expect(Progress.store.write(Progress.snapshot()) == OK and FileAccess.get_file_as_bytes(_path + ".v3.bak") == original, "Falta respaldo v3")


func _check_incompatible() -> void:
	var before := Progress.snapshot().duplicate(true)
	for version: int in [SaveStore.VERSION + 1, SaveStore.VERSION]:
		var invalid := ConfigFile.new()
		invalid.set_value("meta", "version", version)
		invalid.set_value("partida", "money", "error")
		invalid.save(_path)
		var original := FileAccess.get_file_as_bytes(_path)
		var error := ERR_FILE_UNRECOGNIZED if version > SaveStore.VERSION else ERR_FILE_CORRUPT
		expect(Progress.load_game() == error, "No se detectó una partida incompatible")
		expect(Progress.snapshot() == before, "Una lectura fallida modificó el estado")
		expect(Progress.store.write(before) != OK and FileAccess.get_file_as_bytes(_path) == original, "Se sobrescribió una partida incompatible")
