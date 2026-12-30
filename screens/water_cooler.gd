extends MachineScreen
## Dispensador: se pone un vaso y se mantiene pulsada una de las dos llaves.

const BOOST_SPEED := 1.12
const BOOST_SECONDS := 30.0
const FLOW := 0.42

var _has_cup := false
var _level := 0.0
var _hot_water := 0.0
var _time := 0.0


func _ready() -> void:
	super()
	message = "Toma un vaso de la torre de la derecha."


func paint(step: float) -> void:
	_time += step
	room("#5f8296", "#557689")
	fill("#0d1119", 118, 0, 104, 62)
	fill("#8fd0ec", 120, 0, 100, 60)
	fill("#b9e6f7", 126, 0, 8, 56)
	fill("#6fb6d8", 206, 0, 12, 60)
	panel(104, 60, 132, 134, "#e6ecef")
	fill("#c3ccd2", 220, 62, 14, 130)
	panel(114, 82, 112, 98, "#2b3440", true)
	panel(122, 168, 96, 10, "#5d6672")

	var cold := _paint_tap("Llave fría", 134, "#3d7fd0", "#a8dcf5", step, false)
	var warm := _paint_tap("Llave caliente", 186, "#cf4238", "#dff0f7", step, true)
	var pouring := cold or warm
	if pouring:
		for i in 4:
			disc("#d8f2fc", 146 + i * 17, 54 - fmod(_time * 40 + i * 13, 50), 2)
	if _has_cup:
		_paint_cup(pouring)

	var tower := hotspot("Tomar un vaso", 262, 62, 44, 114, _take_cup)
	panel(258, 54, 52, 8, "#8a94a1")
	for i in 11:
		fill("#0d1119", 266, 62 + i * 9, 36, 10)
		fill("#ffffff" if tower.hover else "#edf3f5", 267, 62 + i * 9, 34, 8)
		fill("#7cc7ea", 267, 67 + i * 9, 34, 1)
	centered("VASOS", 284, 170, "#eaf4f8")
	centered("Fría", 58, 86, "#a8d4ff")
	centered("Caliente", 58, 100, "#ffb3a6")
	finish_painting()


## Devuelve true si está cayendo agua en el vaso.
func _paint_tap(label: String, x: int, color: String, stream: String, step: float, is_hot: bool) -> bool:
	var spot := hotspot(label, x - 12, 66, 36, 36, func() -> void: if not _has_cup: message = "Sin vaso se moja el piso.")
	var top := 78 if spot.held else 72
	panel(x, 84, 12, 14, "#8a94a1")
	panel(x - 6, top, 24, 14, color)
	if spot.hover:
		fill("#ffffff33", x - 5, top + 1, 22, 12)
	if not spot.held or not _has_cup:
		return false
	fill(stream, x + 4 + roundf(sin(_time * 30)), 98, 4, 66 - minf(_level, 1) * 34)
	_level += step * FLOW
	if is_hot:
		_hot_water += step * FLOW
	if _level > 1.12:
		_level = 1.0
		_hot_water = minf(_hot_water, 1)
		message = "¡Se desbordó! Suelta la llave."
	elif _level < 1:
		message = "Glu, glu, glu..."
	return true


func _paint_cup(pouring: bool) -> void:
	primary = "Beber"
	var spot := hotspot("Beber", 138, 126, 64, 42, _drink)
	var depth := roundf(minf(_level, 1) * 34)
	fill("#0d1119", 141, 128, 58, 40)
	fill("#ffffff" if spot.hover else "#edf3f5", 143, 128, 54, 38)
	fill("#cfe3ea" if _hot_water / maxf(_level, 0.01) > 0.6 else "#7cc7ea", 146, 164 - depth, 48, depth)
	fill("#ffffffb3", 146, 164 - depth, 48, 2 if depth > 0 else 0)
	if not pouring:
		message = "Mantén pulsada una llave para servir." if _level == 0 else "Pulsa el vaso para beber, o sigue llenando."


func _take_cup() -> void:
	if _has_cup:
		message = "Ya tengo un vaso."
		return
	_has_cup = true
	_level = 0.0
	_hot_water = 0.0


func _drink() -> void:
	if _level < 0.15:
		message = "El vaso está casi vacío."
		return
	var heat := _hot_water / _level
	if not Game.is_boosted():
		Game.speed_up(BOOST_SPEED, roundf(BOOST_SECONDS * minf(_level, 1)))
	message = "¡Quema! Debí mezclarla con fría." if heat > 0.7 else "Tibia. Perfecta para la garganta." if heat > 0.25 else "Agua fría. Justo lo que necesitaba."
	_has_cup = false
