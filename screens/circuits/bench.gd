class_name CircuitBench extends CircuitScreen
## Banco de circuitos: se cambian piezas sobre la placa, se energiza y se mide con las fórmulas reales.

const METER := Rect2(290, 4, 90, 96)
const METER_COLUMNS := 10

var _circuit: Circuit
## Valor elegido para cada pieza.
var _values: Dictionary[String, float] = {}
var _outcome: Circuit.Outcome
var _picking: Circuit.Part
var _reading := false
var _message := ""
var _message_color := INK
var _time := 0.0


func _ready() -> void:
	super()
	var pending := Circuit.all().filter(func(circuit: Circuit) -> bool: return not Progress.academics.circuits.has(circuit.id))
	if Progress.episode.step == "rescue" and Progress.episode.helpers.has("hint"):
		show_circuit(Circuit.all()[0])
		_say("Esquema de TI. Probá con 390 ohmios y energizá para enviar.")
	else:
		show_circuit(pending[0] if pending else Circuit.all()[0])


func paint(step: float) -> void:
	_time += step
	fill("#7a5233", 0, 0, WIDTH, HEIGHT)
	for y in range(0, HEIGHT, 18):
		fill("#66432a", 0, y, WIDTH, 1)
		for x in range((y * 7) % 60, WIDTH, 90):
			fill("#6e4a2e", x, y + 8, 34, 1)
	_paint_list()

	panel(BOARD.position.x, 0, BOARD.size.x, 52, "#efe6cc")
	text(_circuit.title, BOARD.position.x + 3, 3, "#7a2f1f")
	paragraph(_circuit.goal, BOARD.position.x + 3, 12, 31, "#2a2f3a", 4)
	paint_board(_circuit, _values, _outcome, _time)
	_paint_slots()
	_paint_meter()
	paint_scope(_outcome, METER.position.x, 104, METER.size.x, 67)

	panel(BOARD.position.x, 174, BOARD.size.x, 38, "#141d2a")
	paragraph(_message, BOARD.position.x + 5, 177, 30, _message_color, 3)
	_paint_switch()
	if _picking:
		_paint_drawer()
	if _reading:
		cover()
		panel(52, 40, 280, 120, "#efe6cc")
		text("Teoría", 62, 48, "#7a2f1f")
		paragraph(_circuit.theory, 62, 62, 32, "#2a2f3a", 9)
		button("Cerrar", 250, 138, 74, 16, func() -> void: _reading = false)


func show_circuit(circuit: Circuit) -> void:
	_circuit = circuit
	_values.clear()
	for part in circuit.parts:
		_values[part.key] = part.values[0]
	_outcome = null
	_picking = null
	_say("Toca una pieza de la placa para cambiarla y luego energiza.")


func _say(message: String, color := INK) -> void:
	_message = message
	_message_color = color


func toggle_power() -> void:
	if _outcome:
		_outcome = null
		_say("Circuito apagado.")
		return
	_outcome = _circuit.evaluate.call(_values)
	var sent := _outcome.solved and Progress.episode.step == "rescue"
	var message := _outcome.message
	if _outcome.solved and Progress.solve_circuit(_circuit.id, _circuit.reward):
		message += " Ganaste %s." % Game.money(_circuit.reward)
	if sent:
		message = "¡Envío listo! Defendé en el 101. " + message
	_say(message, "#8dffb0" if _outcome.solved else "#ffb09f")


func _choose(value: float) -> void:
	_values[_picking.key] = value
	_say("%s: %s. Falta energizar." % [_picking.label, _picking.name_of(value)])
	_picking = null
	_outcome = null


func _paint_list() -> void:
	for i in Circuit.all().size():
		var circuit := Circuit.all()[i]
		var y := 4 + i * 27
		var active := circuit == _circuit
		var spot := hotspot(circuit.title, 4, y, 24, 24, show_circuit.bind(circuit))
		panel(4, y, 24, 24, "#e0a33f" if active else "#46607c" if spot.hover else "#2f4359", active)
		text(str(i + 1), 12, y + 8, "#2a1a08" if active else INK)
		if Progress.academics.circuits.has(circuit.id):
			fill("#7dff9b", 20, y + 3, 5, 5)
	button("?", 4, 174, 24, 24, func() -> void: _reading = true, "#3d5f96")


## Esquinas que señalan las piezas que se pueden cambiar.
func _paint_slots() -> void:
	var slots := layout_of(_circuit.drawing).slots
	for i in slots.size():
		var part := _circuit.parts[i]
		var area := Vector2(28, 50) if slots[i].vertical else Vector2(56, 28)
		var corner := (BOARD.position + Vector2(slots[i].x, slots[i].y) - area / 2).round()
		var spot := hotspot("Cambiar %s" % part.label, corner.x, corner.y, area.x, area.y, func() -> void: _picking = part)
		if not spot.hover and (_outcome or int(_time * 2) % 2):
			continue
		var color := "#fff3b8" if spot.hover else "#fff3b880"
		for right: int in [0, 1]:
			for bottom: int in [0, 1]:
				var x := corner.x + right * (area.x - 1)
				var y := corner.y + bottom * (area.y - 1)
				fill(color, x - right * 4, y, 5, 1)
				fill(color, x, y - bottom * 4, 1, 5)


func _paint_meter() -> void:
	panel(METER.position.x, METER.position.y, METER.size.x, METER.size.y, "#d9a92c")
	fill("#26331f", METER.position.x + 4, METER.position.y + 4, METER.size.x - 8, METER.size.y - 14)
	fill("#a9c48a", METER.position.x + 5, METER.position.y + 5, METER.size.x - 10, METER.size.y - 16)
	# Con la calculadora se ven los valores sin tener que energizar.
	var shown := _outcome
	if not shown and Progress.count("calculadora") > 0:
		shown = _circuit.evaluate.call(_values)
	var lines: PackedStringArray = []
	for reading in shown.readings if shown else []:
		if reading[0].length() + reading[1].length() < METER_COLUMNS:
			lines.append(" ".join(reading))
		else:
			lines.append_array(wrap_text(reading[0], METER_COLUMNS))
			lines.append(reading[1].lpad(METER_COLUMNS))
	if lines.is_empty():
		lines.append("---")
	for i in lines.size():
		text(lines[i], METER.position.x + 5, METER.position.y + 8 + i * LINE, "#1b2614")
	fill("#a33b34", METER.position.x + 20, METER.end.y - 7, 6, 4)
	fill("#1d2230", METER.end.x - 26, METER.end.y - 7, 6, 4)


func _paint_switch() -> void:
	var x := METER.position.x
	var on := _outcome != null
	primary = "Interruptor"
	var spot := hotspot("Interruptor", x, 174, METER.size.x, 38, toggle_power)
	panel(x, 174, METER.size.x, 38, "#525c69" if spot.hover else "#434c58")
	text("ON", x + 8, 180, "#7dff9b" if on else "#8a94a1")
	text("OFF", x + 8, 197, "#8a94a1" if on else "#ff9d8f")
	panel(x + 48, 178, 26, 30, "#20262f", true)
	panel(x + 51, 180 if on else 193, 20, 13, "#3fbf72" if on else "#c4483d")


## Gaveta con los valores posibles de la pieza que se está cambiando.
func _paint_drawer() -> void:
	var slot := layout_of(_circuit.drawing).slots[_circuit.parts.find(_picking)]
	cover()
	var x := 52
	var y := 46
	var w := 280
	panel(x, y, w, 26 + ceili(_picking.values.size() / 2.0) * 27, "#6b4a2f")
	text("Gaveta de %s" % _picking.label, x + 8, y + 7, "#ffe6b0")
	for i in _picking.values.size():
		var value := _picking.values[i]
		var left := x + 6 + (i % 2) * 135
		var top := y + 22 + (i / 2) * 27
		var spot := hotspot(_picking.names[i], left, top, 132, 25, _choose.bind(value))
		panel(left, top, 132, 25, "#a87b3f" if _values[_picking.key] == value else "#8a633f" if spot.hover else "#4c3422", true)
		paint_part(slot, left + 30, top + 12, value, _picking.names[i])
		if slot.kind != Kind.GATE:
			text(_picking.names[i], left + 64, top + 9)
	button("X", x + w - 20, y + 4, 15, 14, func() -> void: _picking = null, "#a33b34")
