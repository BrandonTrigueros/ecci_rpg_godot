extends Node
## Avance de la partida: dinero, mochila, tareas y archivos. Se guarda solo con cada cambio.

const SECTION := "partida"
const STARTING_MONEY := 3000
const STARTING_SHEETS := 2
const SHEETS_PER_PACK := 5
const PASSING_GRADE := 70
## Lo que se guarda.
const FIELDS: PackedStringArray = ["character", "money", "sheets", "items", "files", "tasks", "grades", "circuits", "prints", "boards", "records"]

## Archivo de content/people, sin extensión.
var character := "player"
var money := STARTING_MONEY
var sheets := STARTING_SHEETS
## Cantidad de cada objeto, por su archivo de content/items.
var items: Dictionary[String, int] = {}
## Archivos de la computadora: ruta y contenido.
var files: Dictionary[String, String] = {}
## Tareas aprobadas.
var tasks: PackedStringArray = []
## Mejor nota de cada tarea entregada.
var grades: Dictionary[String, int] = {}
## Circuitos resueltos.
var circuits: PackedStringArray = []
## Hojas impresas: { file, code, quality }, con la calidad de 0 a 100.
var prints: Array[Dictionary] = []
## Dibujos de las pizarras, como PNG.
var boards: Dictionary[String, PackedByteArray] = {}
## Mejor puntaje en cada juego.
var records: Dictionary[String, int] = {}

## Las pruebas trabajan sin tocar la partida real.
var saving := true
var path := "user://partida.cfg"


func _ready() -> void:
	load_game()


func load_game() -> void:
	var stored := ConfigFile.new()
	if stored.load(path) != OK:
		return
	for field in FIELDS:
		set(field, stored.get_value(SECTION, field, get(field)))


## Partida nueva. Las pizarras son del edificio y se conservan.
func restart(new_character: String) -> void:
	var kept := boards
	reset()
	character = new_character
	boards = kept
	save()


## Partida nueva desde cero, también sin dibujos en las pizarras. Conserva el personaje.
func reset() -> void:
	money = STARTING_MONEY
	sheets = STARTING_SHEETS
	items = {}
	files = {}
	tasks = []
	grades = {}
	circuits = []
	prints = []
	boards = {}
	records = {}
	save()


func save() -> void:
	if not saving:
		return
	var stored := ConfigFile.new()
	for field in FIELDS:
		stored.set_value(SECTION, field, get(field))
	var error := stored.save(path)
	if error:
		push_warning("No se pudo guardar la partida: %s." % error_string(error))


func earn(amount: int) -> void:
	money += amount
	save()


## Paga `amount` o, si no alcanza, todo lo que haya. Devuelve lo pagado.
func pay(amount: int) -> int:
	var paid := mini(amount, money)
	money -= paid
	save()
	return paid


func count(item_id: String) -> int:
	return items.get(item_id, 0)


## Agrega objetos a la mochila; con un número negativo los quita.
func give(item_id: String, amount := 1) -> void:
	items[item_id] = maxi(count(item_id) + amount, 0)
	save()


func buy(item: Item) -> bool:
	if money < item.price:
		return false
	money -= item.price
	if item.id() == "hojas":
		sheets += SHEETS_PER_PACK
	else:
		items[item.id()] = count(item.id()) + 1
	save()
	return true


## Usa un objeto de la mochila y devuelve lo que pasó.
func use(item: Item) -> String:
	match item.id():
		"calculadora": return "La calculadora se usa sola en los bancos de circuitos."
		"raquetas": return "Se usan en la mesa de ping pong de la asocia. Luego se devuelven en la tienda."
	if count(item.id()) == 0:
		return "Ya no te queda."
	give(item.id(), -1)
	if item.boost_speed == 0:
		return "Un poco mejor."
	Game.speed_up(item.boost_speed, item.boost_seconds)
	return "%s: caminas más rápido por %d s." % [item.name, item.boost_seconds]


func set_file(path: String, text: String) -> void:
	files[path] = text
	save()


## Guarda el puntaje si supera el anterior y dice si fue récord.
func score(game: String, points: int) -> bool:
	if points <= records.get(game, 0):
		return false
	records[game] = points
	save()
	return true


## Marca un circuito como resuelto; solo la primera vez paga y devuelve true.
func solve_circuit(id: String, reward: int) -> bool:
	if circuits.has(id):
		return false
	circuits.append(id)
	earn(reward)
	return true


## Entrega una impresión con su nota; paga lo que mejore la anterior y devuelve el pago.
func hand_in(sheet: Dictionary, task: Task, grade: int) -> int:
	var best: int = grades.get(task.id(), 0)
	var payment := maxi(_scholarship(task.reward, grade) - _scholarship(task.reward, best), 0)
	prints.erase(sheet)
	grades[task.id()] = maxi(best, grade)
	if grade >= PASSING_GRADE and not tasks.has(task.id()):
		tasks.append(task.id())
	earn(payment)
	return payment


## Beca de una tarea según su nota; sin aprobar no paga.
static func _scholarship(reward: int, grade: int) -> int:
	return roundi(reward * grade / 100.0) if grade >= PASSING_GRADE else 0
