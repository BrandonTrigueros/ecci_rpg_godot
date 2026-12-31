extends Node
## Fachada de la partida. Cada acción confirma juntos los cambios de varios componentes.
const PASSING_GRADE := AcademicProgress.PASSING_GRADE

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
	character = data.character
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
	return OK


func save() -> void:
	if not saving:
		return
	var error := store.write(snapshot())
	if error != OK:
		push_warning("No se pudo guardar la partida (%s)." % error_string(error))


## Al cambiar de personaje las pizarras permanecen en el edificio.
func restart(new_character: String) -> void:
	character = new_character
	reset(true)


func reset(keep_boards := false) -> void:
	wallet = Wallet.new()
	inventory = Inventory.new()
	academics = AcademicProgress.new()
	records = {}
	if not keep_boards:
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
	save()
	if item.boost_speed == 0:
		return "Un poco mejor."
	Game.speed_up(item.boost_speed, item.boost_seconds)
	return "%s: caminas más rápido por %d s." % [item.name, item.boost_seconds]


func take_sheet() -> bool:
	if not inventory.take_sheet():
		return false
	save()
	return true


func add_print(path: String, code: String, quality: int) -> void:
	academics.add_print(path, code, quality)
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
	if not academics.solve_circuit(id):
		return false
	wallet.earn(reward)
	save()
	return true


func hand_in(sheet: Dictionary, task: Task, grade: int) -> int:
	var payment := academics.hand_in(sheet, task, grade)
	wallet.earn(payment)
	save()
	return payment
