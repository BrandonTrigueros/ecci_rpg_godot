extends MachineScreen
## Cafetera: se pulsa un botón, cae el vaso, se llena y se toma.

const DRINKS: Array[Dictionary] = [
	{ "item": "cafe", "name": "Café", "color": "#4a2715" },
	{ "item": "capuchino", "name": "Capuchino", "color": "#b98552" },
	{ "item": "chocolate", "name": "Chocolate", "color": "#5b2f22" },
]
const POUR_SECONDS := 2.4

var _order: Dictionary = {}
var _order_time := 0.0
var _time := 0.0


func _ready() -> void:
	super()
	message = "Elige una bebida caliente."


func paint(step: float) -> void:
	_time += step
	room("#6b5a4c", "#5f4f43")
	panel(60, 4, 264, 190, "#4a3a34")
	fill("#6d564b", 62, 6, 260, 16)
	centered("Café de la ECCI", 192, 11, "#ffe0b0")

	panel(70, 30, 118, 156, "#241c1a", true)
	panel(96, 32, 66, 22, "#8a94a1")
	fill("#5d6672", 124, 54, 10, 8)
	panel(82, 164, 94, 18, "#5d6672")
	for x in range(88, 170, 8):
		fill("#20262f", x, 168, 4, 9)
	if _order:
		_order_time += step
		_paint_cup()

	panel(198, 30, 116, 156, "#33292a")
	for i in DRINKS.size():
		var drink := DRINKS[i]
		var y := 36 + i * 34
		var spot := hotspot(drink.name, 203, y, 106, 30, _choose.bind(drink))
		panel(203, y, 106, 30, "#7a5e4d" if spot.hover else "#5f493d", spot.held or _order == drink)
		disc("#0d1119", 216, y + 15, 9)
		disc(drink.color, 216, y + 15, 7)
		text(drink.name, 229, y + 5)
		text(Game.money(Item.find(drink.item).price), 229, y + 17, "#ffdf9a")
	text("SALDO", 206, 146, "#c3cedb")
	text(Game.money(Progress.money), 206, 158)
	finish_painting()


func _paint_cup() -> void:
	var fall := minf(_order_time / 0.4, 1)
	var level := clampf((_order_time - 0.6) / POUR_SECONDS, 0, 1)
	var top := roundf(70 + fall * fall * 44)
	var ready_to_take := level == 1
	if level > 0 and not ready_to_take:
		fill(_order.color, 127, 62, 4, 98 - level * 34)
	var hover := ready_to_take and hotspot("Tomar el vaso", 100, top - 4, 58, 56, _take).hover
	fill("#0d1119", 103, top, 52, 50)
	fill("#ffffff" if hover else "#f3ead2", 105, top, 48, 48)
	fill("#d9cba6", 145, top, 8, 48)
	fill("#b5322f", 105, top + 18, 48, 12)
	var depth := roundf(level * 8)
	fill("#0d1119", 105, top, 48, 9)
	fill(_order.color, 106, top + 9 - depth, 46, depth)
	if not ready_to_take:
		return
	primary = "Tomar el vaso"
	message = "Listo. Toma el vaso, que quema."
	for i in 3:
		var rise := fmod(_time * 12 + i * 8, 24)
		draw_rect(Rect2(roundf(116 + i * 12 + sin(_time * 3 + i) * 2), roundf(top - 6 - rise), 3, 5), Color(1, 1, 1, 0.5 - rise / 50))


func _choose(drink: Dictionary) -> void:
	if _order:
		message = "Espera: hay un vaso en la máquina."
	elif Progress.buy(Item.find(drink.item)):
		_order = drink
		_order_time = 0.0
		message = "Preparando: %s..." % drink.name
	else:
		message = "No me alcanza."


func _take() -> void:
	holding = Item.find(_order.item)
	_order = {}
