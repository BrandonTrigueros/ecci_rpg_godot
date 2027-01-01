extends Node
## Fachada de la partida. Cada acción confirma juntos los cambios de varios componentes.
const PASSING_GRADE := AcademicProgress.PASSING_GRADE

var facts := {}
var party := Party.new()
var episode := LastSheet.new()
var character := "player"
var wallet := Wallet.new()
var inventory := Inventory.new()
var academics := AcademicProgress.new()
var boards: Dictionary[String, PackedByteArray] = {}
var records: Dictionary[String, int] = {}
var money: int:
	get: return wallet.balance

var saving := true
var store := SaveStore.new("user://partida.cfg")


func _ready() -> void:
	var error := load_game()
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("Partida incompatible o dañada. Guardado desactivado para proteger el archivo (%s)." % error_string(error))


func snapshot() -> Dictionary:
	return {
		"facts": facts, "party": party.snapshot(), "episode": episode.snapshot(),
		"character": character, "money": money, "sheets": inventory.sheets,
		"items": inventory.items, "files": academics.files, "tasks": academics.tasks,
		"grades": academics.grades, "circuits": academics.circuits,
		"prints": academics.prints, "boards": boards, "records": records,
	}


func load_game() -> Error:
	var data := {}
	var error := store.read(data)
	if error != OK:
		return error
	restore(data)
	return OK


func fact(id: String) -> void:
	facts[id] = true
	save()


func restore(data: Dictionary) -> void:
	facts = data.get("facts", {})
	character = data.character
	party = Party.new()
	party.positions = data.party.positions
	party.inactive = data.party.inactive
	episode = LastSheet.new()
	episode.restore(data.episode)
	wallet.balance = data.money
	inventory.sheets = data.sheets
	inventory.items.assign(data.items)
	academics.files.assign(data.files)
	academics.tasks = data.tasks
	academics.grades.assign(data.grades)
	academics.circuits = data.circuits
	academics.prints.assign(data.prints)
	boards.assign(data.boards)
	records.assign(data.records)


func save() -> void:
	if not saving:
		return
	var error := store.write(snapshot())
	if error != OK:
		push_warning("No se pudo guardar la partida (%s)." % error_string(error))


## El papel, la bandeja, las PC, los circuitos y las pizarras se comparten.
## La primera ficha ya posee los fondos de la partida. El resto empieza sin saldo.
func switch_to(id: String) -> bool:
	if id == character or not Game.people.has(id) or not Game.people[id].playable:
		return false
	party.inactive[character] = {"money": money, "items": inventory.items.duplicate(),
		"tasks": academics.tasks.duplicate(), "grades": academics.grades.duplicate()}
	var incoming: Dictionary = party.inactive.get(id, {})
	character = id
	party.inactive.erase(id)
	wallet.balance = incoming.get("money", 0)
	inventory.items.assign(incoming.get("items", {}))
	academics.tasks = incoming.get("tasks", PackedStringArray())
	academics.grades.assign(incoming.get("grades", {}))
	save()
	return true


func reset() -> void:
	facts = {}
	character = "player"
	party = Party.new()
	episode = LastSheet.new()
	wallet = Wallet.new()
	inventory = Inventory.new()
	academics = AcademicProgress.new()
	records = {}
	boards = {}
	save()


func pay(amount: int) -> int:
	var paid := wallet.pay(amount)
	save()
	return paid


func count(item_id: String) -> int:
	return inventory.count(item_id)


func give(item_id: String, amount := 1) -> void:
	inventory.give(item_id, amount)
	save()


func buy(item: Item) -> bool:
	if not wallet.try_pay(item.price):
		return false
	inventory.receive(item)
	save()
	return true


func use(item: Item) -> String:
	if item.use_hint:
		return item.use_hint
	if not inventory.consume(item):
		return "Ya no te queda."
	if item.boost_speed == 0:
		save()
		return "Un poco mejor."
	Game.speed_up(item.boost_speed, item.boost_seconds)
	save()
	return "%s: caminas más rápido por %d s." % [item.name, item.boost_seconds]


func take_sheet() -> bool:
	if not inventory.take_sheet():
		return false
	save()
	return true


func begin_episode(wait: bool) -> void:
	episode.begin(wait, character)
	save()


func tested_average(code: String) -> void:
	episode.tested(character, code)
	save()


func jam_printer() -> void:
	if episode.step == "printer":
		inventory.take_sheet()
		episode.jam(character)
		save()


func add_print(path: String, code: String, quality: int) -> void:
	academics.add_print(path, code, quality)
	if episode.step == "rescue" and path == Task.find(LastSheet.TASK).file:
		episode.submitted(character, "paper")
		academics.prints[-1].episode = true
	save()


func digital_delivery(method: String) -> void:
	if episode.step != "rescue" or method not in ["support", "circuit"]:
		return
	_queue_digital(method)
	save()


func _queue_digital(method: String) -> void:
	episode.submitted(character, method)
	academics.add_print(Task.find(LastSheet.TASK).file, episode.tested_code, 100)
	academics.prints[-1].episode = true
	academics.prints[-1].digital = true


func share_diagram() -> void:
	if episode.step == "rescue" and not episode.helpers.has("hint"):
		episode.helpers["hint"] = character
		save()


func board_message() -> String:
	if not episode.helpers.has("read"):
		episode.helpers["read"] = character
		save()
	return LastSheetText.NOTES[episode.memory()]


func apologize() -> void:
	if episode.step == "end" and episode.memory() == "broken":
		episode.helpers["apology"] = character
		save()


func finish_episode(wait: bool) -> void:
	episode.finish(character, wait)
	save()


func set_file(path: String, text: String) -> void:
	academics.files[path] = text
	save()


func erase_file(path: String) -> void:
	academics.files.erase(path)
	save()


func draw_on_board(id: String, png: PackedByteArray) -> void:
	boards[id] = png
	save()


func score(game: String, points: int) -> bool:
	if points <= records.get(game, 0):
		return false
	records[game] = points
	save()
	return true


func solve_circuit(id: String, reward: int) -> bool:
	if episode.step == "rescue":
		_queue_digital("circuit")
	var first := academics.solve_circuit(id)
	if first:
		wallet.earn(reward)
	save()
	return first


func hand_in(sheet: Dictionary, task: Task, grade: int) -> int:
	if not academics.prints.has(sheet) or sheet.get("task_id") != task.id():
		return 0
	# Cada participante conserva su nota. Cambiar de protagonista no multiplica becas.
	var best := 0
	for profile: Dictionary in party.inactive.values():
		best = maxi(best, profile.grades.get(task.id(), 0))
	var payment := academics.hand_in(sheet, task, grade, best)
	if sheet.get("episode", false):
		episode.reviewed(character, grade)
	wallet.earn(payment)
	save()
	return payment
