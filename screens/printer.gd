extends PixelScreen
## Impresora: centrar la hoja y mantener la presión del rodillo mientras se imprime.

enum Phase { IDLE, ALIGN, PRESS }

const PRESSURE_SECONDS := 6.0
const JAM_QUALITY := 35
## Zona verde del rodillo, de 0 a 1.
const ZONE_MIN := 0.45
const ZONE_MAX := 0.7
const PAPER_WIDTH := 70
const PAPER_HEIGHT := 88
const PRINT_ROWS := 25
const FILES_PER_PAGE := 11
const MACHINE_X := 220

var _files: PackedStringArray
var _file: String
var _page := 0
var _phase := Phase.IDLE
var _time := 0.0
var _skew := 0.0
var _level := 0.5
var _speed := 0.0
var _good_time := 0.0
## Filas impresas: true si salieron nítidas.
var _rows: Array[bool] = []
## Calidad de la hoja que acaba de salir; -1 si no hay.
var _quality := -1
var _message := "Elige un documento de la lista y pulsa IMPRIMIR."


func _ready() -> void:
	super()
	_files = ComputerFiles.paths()
	_files.reverse()
	_file = _files[0]
	if Progress.episode.step in ["printer", "rescue"]:
		_choose(Task.find(LastSheet.TASK).file)
		_page = floori(float(_files.find(_file)) / FILES_PER_PAGE)
		_message = "Promedio elegido. Pulsá IMPRIMIR para la entrega del grupo."


func paint(step: float) -> void:
	fill("#54708a", 0, 0, WIDTH, HEIGHT)
	for x in range(0, WIDTH, 32):
		fill("#4c6780", x, 0, 1, 150)
	fill("#3a2b22", 0, 148, WIDTH, HEIGHT - 148)
	fill("#8a6242", 0, 150, WIDTH, HEIGHT - 150)
	fill("#a37a55", 0, 150, WIDTH, 3)
	_paint_files()
	_paint_machine()
	_paint_gauge()
	panel(4, 178, WIDTH - 8, 34, "#141d2a")
	paragraph(_message, 10, 183, 45, INK, 2)

	var pressing := false
	if _phase != Phase.IDLE:
		# Mientras se imprime, toda la pantalla es un solo botón.
		primary = "Rodillo"
		pressing = hotspot("Rodillo", 0, 0, WIDTH, HEIGHT, _drop_sheet).held
	_advance(step, pressing)


func _start() -> void:
	if Progress.episode.step == "printer" and _file == Task.find(LastSheet.TASK).file:
		var empty := Progress.inventory.sheets == 0
		Progress.jam_printer()
		_message = ("Sin hojas." if empty else "¡Se atascó la hoja!") + " Buscá a TI, un circuito o más papel."
		return
	if not Progress.take_sheet():
		_message = "No hay hojas. Se compran en la tienda del segundo piso."
		return
	_quality = -1
	_phase = Phase.ALIGN
	_time = 0.0
	_message = "Pulsa cuando la hoja quede dentro del marco verde."


func _drop_sheet() -> void:
	if _phase != Phase.ALIGN:
		return
	_skew = _swing()
	_phase = Phase.PRESS
	_time = 0.0
	_level = 0.5
	_speed = 0.0
	_good_time = 0.0
	_rows = []
	_message = "Mantén pulsado para subir la presión y suelta para bajarla. ¡Zona verde!"


func _advance(step: float, pressing: bool) -> void:
	_time += step
	if _phase != Phase.PRESS:
		return
	_speed += ((1.7 if pressing else -1.7) + sin(_time * 3.1) * 0.5) * step
	_level += _speed * step
	if _level < 0 or _level > 1:
		_level = clampf(_level, 0, 1)
		_speed = 0.0
	var good := _level >= ZONE_MIN and _level <= ZONE_MAX
	if good:
		_good_time += step
	if _rows.size() < _time / PRESSURE_SECONDS * PRINT_ROWS:
		_rows.append(good)
	if _time >= PRESSURE_SECONDS:
		_finish()


func _finish() -> void:
	_quality = roundi(100 * (0.35 * (1 - absf(_skew)) + 0.65 * minf(_good_time / PRESSURE_SECONDS, 1)))
	_phase = Phase.IDLE
	var left := "Quedan %d hojas." % Progress.inventory.sheets
	if _quality < JAM_QUALITY:
		_message = "Calidad %d %%: la hoja se atascó. %s" % [_quality, left]
		return
	Progress.add_print(_file, ComputerFiles.read(_file), _quality)
	_message = "Impresa con %d %% de calidad. %s" % [_quality, left]


## Posición de la hoja que se balancea, de -1 a 1.
func _swing() -> float:
	return sin(_time * 2.6)


func _paint_files() -> void:
	panel(4, 6, 118, 152, "#8a5f3a")
	fill("#f3ead2", 9, 16, 108, 137)
	panel(42, 2, 42, 12, "#a9b4c2")
	var pages := ceili(float(_files.size()) / FILES_PER_PAGE)
	var shown := _files.slice(_page * FILES_PER_PAGE, (_page + 1) * FILES_PER_PAGE)
	for i in shown.size():
		var path := shown[i]
		var y := 20 + i * 11
		var spot := hotspot(path, 10, y - 2, 106, 11, _choose.bind(path))
		if path == _file or spot.hover:
			fill("#2f5d8c" if path == _file else "#d9cba6", 10, y - 2, 106, 11)
		text(path.get_file().left(13), 12, y, "#ffffff" if path == _file else "#2a2f3a")
	if pages > 1:
		button("Más %d/%d" % [_page + 1, pages], 26, 140, 72, 13, func() -> void: _page = (_page + 1) % pages, "#6b7686")


func _choose(path: String) -> void:
	if _phase == Phase.IDLE:
		_file = path
		_quality = -1


func _paint_machine() -> void:
	var left := MACHINE_X - 80
	# Bandeja de entrada con la hoja que se balancea.
	fill("#0d1119", left + 24, 52, 112, 14)
	fill("#39424e", left + 25, 53, 110, 12)
	if _phase == Phase.ALIGN:
		var offset := _swing() * 62
		_paint_sheet(MACHINE_X - PAPER_WIDTH / 2.0 + offset, 8, [], 54)
		var color := "#7dff9b" if absf(offset) < 6 else "#4fbf8b"
		for x: float in [MACHINE_X - PAPER_WIDTH / 2.0 - 3, MACHINE_X + PAPER_WIDTH / 2.0 + 1]:
			fill(color, x, 6, 2, 56)
		fill(color, MACHINE_X - PAPER_WIDTH / 2.0 - 3, 6, PAPER_WIDTH + 6, 2)

	panel(left, 62, 160, 62, "#c9d0d6")
	fill("#e4e9ec", left + 2, 64, 156, 5)
	fill("#9aa4ae", left + 2, 112, 156, 10)
	panel(left + 8, 72, 84, 24, "#26331f", true)
	text(["LISTA", "CENTRA", "IMPRIME"][_phase], left + 12, 75, "#b7e08a")
	text("HOJAS %d" % Progress.inventory.sheets, left + 12, 85, "#b7e08a")
	fill("#6fe08f" if _phase == Phase.IDLE else "#ffb35c", left + 98, 74, 5, 5)
	if _phase == Phase.IDLE:
		primary = "IMPRIMIR"
		button("IMPRIMIR", left + 84, 98, 72, 15, _start, "#2f7d5d")
	else:
		panel(left + 84, 100, 72, 12, "#7b8590", true)

	# La hoja sale por delante mientras se imprime.
	fill("#0d1119", left + 34, 116, 92, 6)
	if _phase == Phase.PRESS:
		_paint_sheet(MACHINE_X - PAPER_WIDTH / 2.0 + roundf(sin(_time * 40) * 0.6), 119, _rows, maxf(_time / PRESSURE_SECONDS * 55, 3))
	elif _quality >= 0:
		_paint_sheet(MACHINE_X - PAPER_WIDTH / 2.0, 119, _rows, 55)
		panel(MACHINE_X + 14, 132, 44, 16, "#f6f1e2")
		centered("%d%%" % _quality, MACHINE_X + 36, 136, "#2f8a4f" if _quality >= 80 else "#c07a1e" if _quality >= JAM_QUALITY else "#c0392b")


## Hoja con el código en miniatura: cada letra es un píxel.
func _paint_sheet(x: float, y: float, rows: Array[bool], visible_height: float) -> void:
	fill("#0d1119", x - 1, y, PAPER_WIDTH + 2, visible_height)
	fill("#f6f1e2", x, y, PAPER_WIDTH, visible_height - 1)
	var lines := ComputerFiles.read(_file).split("\n")
	for i in mini(rows.size(), lines.size()):
		var top := 5 + i * 3
		if top > visible_height - 4:
			return
		for column in mini(lines[i].length(), 58):
			if lines[i][column] != " ":
				var slant := roundf(column / 58.0 * _skew * 4)
				fill("#2a3140" if rows[i] else "#b9bcb8", x + 6 + column, y + top + slant, 1, 2 if rows[i] else 1)


func _paint_gauge() -> void:
	panel(330, 20, 40, 132, "#59636f")
	fill("#0c131b", 338, 28, 14, 112)
	var high := 140 - ZONE_MAX * 112
	var low := 140 - ZONE_MIN * 112
	fill("#a33b34", 338, 28, 14, high - 28)
	fill("#3f9e6d", 338, high, 14, low - high)
	fill("#3f5f8c", 338, low, 14, 140 - low)
	for i in 9:
		fill("#c7ccd2", 354, 28 + i * 14, 3 if i % 4 else 6, 1)
	var needle := 140 - (_level if _phase == Phase.PRESS else 0.0) * 112
	fill("#0d1119", 335, needle - 2, 22, 5)
	fill("#ffd866", 336, needle - 1, 20, 3)
