extends MachineScreen
## Expendedora: se elige en la vitrina, se paga y se recoge de la bandeja.

const SHELF: PackedStringArray = ["refresco", "energizante", "te", "jugo", "agua", "galletas"]
const FALL_SECONDS := 0.9

var _selected: Item
var _falling: Item
var _fall_time := 0.0
var _tray: Item
var _display := "ELIGE"


func _ready() -> void:
	super()
	message = "Señala la bebida que quieras en la vitrina."


func paint(step: float) -> void:
	room("#4a6078", "#435770")
	panel(40, 2, 304, 192, "#b5322f")
	fill("#d9534b", 42, 4, 300, 14)
	centered("Bebidas frías", 140, 7, "#fff3d6")
	_paint_shelf()

	panel(246, 22, 90, 124, "#3b4350")
	panel(251, 27, 80, 18, "#1c2b1a", true)
	centered(_display, 291, 32, "#8dff9b")
	text("SALDO", 254, 54, "#c3cedb")
	text(Game.money(Progress.money), 254, 65)
	fill("#0d1119", 286, 82, 10, 20)
	fill("#c9a227", 283, 80, 16, 24)
	fill("#0d1119", 290, 84, 2, 16)
	primary = "PAGAR"
	button("PAGAR", 253, 116, 76, 22, _pay)
	_paint_tray(step)
	finish_painting()


func _paint_shelf() -> void:
	panel(50, 22, 188, 124, "#12202e", true)
	fill("#274a63", 52, 24, 184, 120)
	for i in SHELF.size():
		var item := Item.find(SHELF[i])
		var x := 56 + (i % 3) * 60
		var y := 27 + (i / 3) * 60
		var spot := hotspot(item.name, x, y, 56, 56, _select.bind(item))
		if _selected == item or spot.hover:
			fill("#4f86a8" if _selected == item else "#376482", x, y, 56, 56)
		icon(item, x + 13, y + 3, 3)
		var drop := minf(_fall_time * 60, 8) if _falling == item else 0.0
		for k in 4:
			fill("#c7ccd2", x + 12 + k * 9, y + 35 + drop / 4, 5, 1)
		fill("#c7ccd2", x, y + 38, 56, 3)
		fill("#f3ead2", x + 2, y + 43, 52, 11)
		text("%s%d" % ["AB"[i / 3], i % 3 + 1], x + 4, y + 44, "#8a2f26")
		var price := str(item.price)
		text(price, x + 54 - price.length() * CHAR, y + 44, "#2a2f3a")
	fill("#ffffff14", 196, 24, 12, 120)
	fill("#ffffff14", 212, 24, 4, 120)


func _paint_tray(step: float) -> void:
	panel(70, 152, 148, 36, "#20262f", true)
	fill("#0d1119", 74, 156, 140, 28)
	if _falling:
		_fall_time += step
		var progress := _fall_time / FALL_SECONDS
		icon(_falling, 129, roundf(20 + minf(progress, 1) ** 2 * 137), 3)
		fill("#20262f", 70, 146, 148, 6)
		if progress >= 1:
			_tray = _falling
			_falling = null
			_display = "RECOGE"
			message = "Ya cayó. Recógelo de la bandeja."
	if _tray:
		primary = "Recoger"
		if hotspot("Recoger", 74, 154, 140, 32, _take).hover:
			fill("#2a3646", 74, 156, 140, 28)
		icon(_tray, 129, 155, 3)


func _select(item: Item) -> void:
	_selected = item
	_display = Game.money(item.price)
	message = "%s: %s" % [item.name, item.description]


func _pay() -> void:
	if _falling or _tray:
		message = "Primero recoge lo que está en la bandeja."
	elif not _selected:
		message = "Todavía no has elegido nada."
	elif Progress.buy(_selected):
		_falling = _selected
		_fall_time = 0.0
		_display = "GRACIAS"
		message = "Clonc..."
	else:
		_display = "SALDO"
		message = "No me alcanza."


func _take() -> void:
	holding = _tray
	_tray = null
	_selected = null
	_display = "ELIGE"
