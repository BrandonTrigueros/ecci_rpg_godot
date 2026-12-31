extends Node
## Lo que objetos, diálogos y pantallas pueden pedirle al juego. Disponible en todas partes como `Game`.

const PEOPLE_FOLDER := "res://content/people"

var requested_friend := ""
var main: Main
var player: Player
var floor_node: Floor
## Objeto o persona con quien se está interactuando.
var target: Node3D
## Todas las personas por su clave permanente.
var people: Dictionary[String, Person] = {}

var _locks := 0
var _turns: Dictionary[String, int] = {}
var _dialogue: DialogueResource


func _ready() -> void:
	for file in ResourceLoader.list_directory(PEOPLE_FOLDER):
		if not file.ends_with(".tres"):
			continue
		var person: Person = load(PEOPLE_FOLDER.path_join(file))
		people[person.stable_id] = person


## Mientras haya un bloqueo el jugador no se mueve ni interactúa.
func lock() -> void:
	_locks += 1


func unlock() -> void:
	_locks -= 1


func is_busy() -> bool:
	return _locks > 0


## Muestra una conversación desde `cue`. Si solo existen `cue_1`, `cue_2`..., cada vez toca la siguiente.
func talk(dialogue: DialogueResource, cue: String) -> void:
	lock()
	var previous := _dialogue
	_dialogue = dialogue
	var line := await dialogue.get_next_dialogue_line(cue if dialogue.cues.has(cue) else next(cue))
	while line:
		var following: String = await main.balloon.show_line(line, _speaker(line.character))
		line = await dialogue.get_next_dialogue_line(following)
	_dialogue = previous
	unlock()


## Siguiente variante de una conversación: next("charla") recorre charla_1, charla_2... En un diálogo: => {{Game.next("charla")}}
func next(cue: String) -> String:
	var count := 0
	while _dialogue.cues.has("%s_%d" % [cue, count + 1]):
		count += 1
	assert(count > 0, "%s no tiene la conversación %s." % [_dialogue.resource_path, cue])
	var key := "%s:%s" % [_dialogue.resource_path, cue]
	var turn: int = _turns.get(key, 0)
	_turns[key] = turn + 1
	return "%s_%d" % [cue, turn % count + 1]


## Un pensamiento suelto del propio personaje.
func think(text: String) -> void:
	lock()
	await main.balloon.show_text(text, player.person)
	unlock()


## Abre una pantalla de scenes/screens y termina cuando se cierra.
func open_screen(id: String) -> void:
	await main.screens.open(id)


func speed_up(speed: float, seconds: float) -> void:
	player.speed_up(speed, seconds)
	if Progress.party.positions.has(Progress.character):
		var spot: Dictionary = Progress.party.positions[Progress.character]
		spot.speed = speed
		spot.left = seconds


func is_boosted() -> bool:
	return player.boost_left > 0


## Nombre del archivo del piso actual.
func floor_id() -> String:
	return floor_node.scene_file_path.get_file().get_basename()


## Llama al bus interno en la parada que se está usando y viaja en él.
func ride_bus() -> void:
	await main.ride_bus(target as Node3D)


## La alternativa guiada genera el mismo archivo que el editor, sin borrar un intento manual.
func fix_average() -> void:
	var task := Task.find(LastSheet.TASK)
	var code := ""
	for block in task.blocks:
		var candidate := task.starter.replace("return 0;", block + "\n  return 0;")
		if Grading.grade(task, candidate, 100).grade == 100:
			code = candidate
			break
	if code.is_empty():
		return
	var previous := ComputerFiles.read(task.file)
	if previous != task.starter and previous != code:
		var n := 1
		while ComputerFiles.exists("documentos/intento_%d.c" % n):
			n += 1
		Progress.set_file("documentos/intento_%d.c" % n, previous)
	Progress.set_file(task.file, code)
	Progress.tested_average(code)


## El cierre solo se confirma al llegar a la otra parada.
func last_bus(wait: bool) -> void:
	await main.ride_bus(target, wait)
	Progress.finish_episode(wait)
	await talk(load("res://content/dialogue/ultima_hoja.dialogue"), "espera" if wait else "solo")


static func money(amount: int) -> String:
	var digits := str(absi(amount))
	for i in range(digits.length() - 3, 0, -3):
		digits = digits.insert(i, " ")
	return ("-₡" if amount < 0 else "₡") + digits


## En los diálogos, `Yo:` es el personaje que se está jugando; el resto se busca por su nombre.
func _speaker(character: String) -> Person:
	for id in people:
		if people[id].name == character:
			return people[id]
	return player.person
