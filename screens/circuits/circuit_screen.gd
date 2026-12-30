class_name CircuitScreen extends PixelScreen
## Dibujo de las piezas, la placa y el osciloscopio del banco de circuitos.

enum Kind { RESISTOR, CAPACITOR, GATE }


## Lugar de una pieza sobre la placa.
class Slot:
	var key: String
	var kind: Kind
	var x: int
	var y: int
	var vertical := false

	func _init(new_key: String, new_kind: Kind, new_x: int, new_y: int, is_vertical := false) -> void:
		key = new_key
		kind = new_kind
		x = new_x
		y = new_y
		vertical = is_vertical


class Layout:
	var supply := ""
	## Cables: cada uno, una lista de puntos en el sentido de la corriente.
	var wires: Array[PackedVector2Array] = []
	var slots: Array[Slot] = []
	var lamp := ""
	var lamp_at := Vector2.ZERO


const BOARD := Rect2(32, 53, 252, 118)
## Código de colores de las resistencias.
const BANDS: PackedStringArray = ["#1b1512", "#7a3f1d", "#d0382f", "#ee7f22", "#f2cf33", "#3b9b48", "#2f62c9", "#8a47b8", "#8d9299", "#f3f1ea"]
const WIRES: Dictionary[Circuit.Drawing, Array] = {
	Circuit.Drawing.LED: [[30, 42, 30, 20, 80, 20], [124, 20, 180, 20, 180, 50], [180, 72, 180, 100, 30, 100, 30, 78]],
	Circuit.Drawing.DIVIDER: [[30, 42, 30, 20, 70, 20], [114, 20, 136, 20, 136, 40], [136, 84, 136, 100, 30, 100, 30, 78], [136, 30, 222, 30, 222, 50], [222, 72, 222, 100, 136, 100]],
	Circuit.Drawing.PARALLEL: [[30, 42, 30, 20, 190, 20, 190, 40], [100, 20, 100, 40], [100, 84, 100, 100], [190, 84, 190, 100, 30, 100, 30, 78]],
	Circuit.Drawing.RC: [[30, 42, 30, 20, 80, 20], [124, 20, 180, 20, 180, 48], [180, 72, 180, 100, 30, 100, 30, 78]],
	Circuit.Drawing.FILTER: [[30, 42, 30, 20, 80, 20], [124, 20, 180, 20, 180, 48], [180, 72, 180, 100, 30, 100, 30, 78]],
	Circuit.Drawing.ADDER: [[34, 30, 104, 30], [34, 84, 104, 84], [52, 30, 52, 72, 104, 72], [70, 84, 70, 42, 104, 42], [156, 36, 212, 36], [156, 78, 212, 78]],
}

static var _layouts: Dictionary[Circuit.Drawing, Layout] = {}


static func layout_of(drawing: Circuit.Drawing) -> Layout:
	if not _layouts.has(drawing):
		_layouts[drawing] = _create_layout(drawing)
	return _layouts[drawing]


static func _create_layout(drawing: Circuit.Drawing) -> Layout:
	var layout := Layout.new()
	for coordinates: Array in WIRES[drawing]:
		var wire: PackedVector2Array = []
		for i in range(0, coordinates.size(), 2):
			wire.append(Vector2(coordinates[i], coordinates[i + 1]))
		layout.wires.append(wire)
	match drawing:
		Circuit.Drawing.LED:
			layout.supply = "9V"
			layout.slots = [Slot.new("r", Kind.RESISTOR, 102, 20)]
			layout.lamp = "LED"
			layout.lamp_at = Vector2(180, 60)
		Circuit.Drawing.DIVIDER:
			layout.supply = "12V"
			layout.slots = [Slot.new("r1", Kind.RESISTOR, 92, 20), Slot.new("r2", Kind.RESISTOR, 136, 62, true)]
			layout.lamp = "SENSOR"
			layout.lamp_at = Vector2(222, 60)
		Circuit.Drawing.PARALLEL:
			layout.supply = "5V"
			layout.slots = [Slot.new("r1", Kind.RESISTOR, 100, 62, true), Slot.new("r2", Kind.RESISTOR, 190, 62, true)]
		Circuit.Drawing.RC, Circuit.Drawing.FILTER:
			layout.supply = "MIC" if drawing == Circuit.Drawing.FILTER else "5V"
			layout.slots = [Slot.new("r", Kind.RESISTOR, 102, 20), Slot.new("c", Kind.CAPACITOR, 180, 60)]
		Circuit.Drawing.ADDER:
			layout.slots = [Slot.new("s", Kind.GATE, 130, 36), Slot.new("c", Kind.GATE, 130, 78)]
	return layout


func paint_part(slot: Slot, x: float, y: float, value: float, part_name: String, vertical := false) -> void:
	match slot.kind:
		Kind.RESISTOR: _paint_resistor(x, y, value, vertical)
		Kind.CAPACITOR: _paint_capacitor(x, y, value)
		Kind.GATE: _paint_gate(x, y, part_name)


## Placa con el circuito montado, en las coordenadas de BOARD.
func paint_board(circuit: Circuit, values: Dictionary, outcome: Circuit.Outcome, time: float) -> void:
	var layout := layout_of(circuit.drawing)
	begin_group(BOARD.position.x, BOARD.position.y)
	panel(0, 0, BOARD.size.x, BOARD.size.y, "#1f6b4c")
	for x in range(10, int(BOARD.size.x) - 6, 8):
		for y in range(9, int(BOARD.size.y) - 6, 8):
			fill("#17543b", x, y, 1, 1)
	for corner: Vector2 in [Vector2(4, 4), Vector2(BOARD.size.x - 9, 4), Vector2(4, BOARD.size.y - 9), BOARD.size - Vector2(9, 9)]:
		fill("#c9a227", corner.x, corner.y, 5, 5)
		fill("#0d1119", corner.x + 1, corner.y + 1, 3, 3)

	_paint_wires(layout, outcome != null, time)
	if layout.supply:
		_paint_supply(30, 60, layout.supply)
	for i in layout.slots.size():
		_paint_labelled(layout.slots[i], circuit.parts[i], values[circuit.parts[i].key])
	if layout.lamp:
		_paint_lamp(layout.lamp_at, outcome.glow if outcome else 0.0, layout.lamp, time)
	if circuit.drawing == Circuit.Drawing.ADDER:
		_paint_pins(outcome, time)
	end_group()


## Osciloscopio con la curva o la tabla de verdad del circuito.
func paint_scope(outcome: Circuit.Outcome, x: float, y: float, w: float, h: float) -> void:
	panel(x, y, w, h, "#59636f")
	var left := x + 4
	var top := y + 4
	var width := w - 8
	var height := h - 8
	fill("#0a1a14", left, top, width, height)
	if outcome and outcome.table:
		for i in 4:
			text("ABSC"[i], left + 6 + i * 20, top + 3, "#8fd8b0")
		for line in outcome.table.size():
			var row := outcome.table[line]
			for i in 4:
				text(str(row[i]), left + 6 + i * 20, top + 15 + line * 11, "#7dff9b" if row[0] + row[1] == row[3] * 2 + row[2] else "#ff8c7a")
		return
	for i in range(1, 6):
		fill("#143528", left + width * i / 6, top, 1, height)
		fill("#143528", left, top + height * i / 6, width, 1)
	if not outcome or outcome.curve.is_empty():
		fill("#2f8a5c", left, top + height / 2, width, 1)
		return
	var row_of := func(value: float) -> float: return top + roundf((height - 4) * (1 - value)) + 1
	var previous: float = row_of.call(outcome.curve[0])
	for column in int(width):
		var row: float = row_of.call(outcome.curve[roundi(column / (width - 1) * (outcome.curve.size() - 1))])
		fill("#7dff9b", left + column, minf(row, previous), 1, absf(row - previous) + 2)
		previous = row
	var target := Vector2(left + roundf(width * outcome.target.x), row_of.call(outcome.target.y))
	fill("#ffd866", target.x - 4, target.y, 9, 1)
	fill("#ffd866", target.x, target.y - 4, 1, 9)


func _paint_labelled(slot: Slot, part: Circuit.Part, value: float) -> void:
	var value_name := part.name_of(value)
	paint_part(slot, slot.x, slot.y, value, value_name, slot.vertical)
	if slot.kind == Kind.GATE:
		centered(part.label, slot.x, slot.y + (-26 if slot.key == "s" else 17), "#c9f2d8")
	elif slot.vertical or slot.kind == Kind.CAPACITOR:
		text(part.label, slot.x + 14, slot.y - 9, "#c9f2d8")
		text(value_name, slot.x + 14, slot.y + 2)
	else:
		centered("%s %s" % [part.label, value_name], slot.x + 6, slot.y + 11)


## Resistencia con el código de colores real de su valor.
func _paint_resistor(x: float, y: float, value: float, vertical: bool) -> void:
	var put := func(color: String, dx: int, dy: int, w: int, h: int) -> void:
		if vertical: fill(color, x + dy, y + dx, h, w)
		else: fill(color, x + dx, y + dy, w, h)
	put.call("#c7ccd2", -22, -1, 44, 2)
	put.call("#5b3a22", -15, -6, 30, 12)
	put.call("#d9b487", -14, -5, 28, 10)
	put.call("#f0d3ab", -14, -5, 28, 2)
	var exponent := floori(log(value) / log(10) + 1e-9) - 1
	var digits := roundi(value / 10.0 ** exponent)
	var bands := [digits / 10, digits % 10, exponent]
	for i in 3:
		put.call(BANDS[bands[i]], -10 + i * 6, -5, 3, 10)
	put.call("#c9a227", 9, -5, 2, 10)


## Cerámico para valores pequeños y electrolítico para los grandes, como en la realidad.
func _paint_capacitor(x: float, y: float, value: float) -> void:
	fill("#c7ccd2", x - 1, y - 12, 2, 24)
	if value < 1e-6:
		disc("#7a3d12", x, y, 8)
		disc("#e08a33", x, y, 7)
		fill("#f5b266", x - 4, y - 5, 4, 2)
		return
	fill("#0e1a33", x - 9, y - 10, 18, 20)
	fill("#2a4f94", x - 8, y - 9, 16, 18)
	fill("#4b78c4", x - 8, y - 9, 4, 18)
	fill("#d5dbe4", x + 4, y - 9, 3, 18)
	for i in 3:
		fill("#2a4f94", x + 5, y - 6 + i * 5, 1, 2)


func _paint_gate(x: float, y: float, gate_name: String) -> void:
	for i in 6:
		fill("#c7ccd2", x - 21 + i * 8, y - 14, 3, 4)
		fill("#c7ccd2", x - 21 + i * 8, y + 10, 3, 4)
	panel(x - 25, y - 11, 50, 22, "#22262e")
	fill("#0d1119", x - 24, y - 2, 3, 4)
	centered(gate_name, x + 1, y - 4, "#d9e2ea")


func _paint_supply(x: float, y: float, supply: String) -> void:
	if supply == "MIC":
		fill("#5d6672", x - 3, y + 2, 6, 14)
		disc("#0d1119", x, y - 4, 11)
		disc("#8a94a1", x, y - 4, 10)
		for i in range(-6, 7, 3):
			for j in range(-6, 7, 3):
				if i * i + j * j < 60:
					fill("#3b444f", x + i, y - 4 + j, 1, 1)
		return
	fill("#c7ccd2", x - 7, y - 18, 5, 4)
	fill("#c7ccd2", x + 2, y - 18, 5, 4)
	panel(x - 14, y - 15, 28, 32, "#2b303a")
	fill("#d98a2b", x - 13, y + 2, 26, 14)
	centered(supply, x, y + 5, "#20150a")
	text("+", x - 8, y - 11, "#ff8c7a")


## Bombilla o LED: `glow` por encima de 1 lo quema si es un LED.
func _paint_lamp(at: Vector2, glow: float, label: String, time: float) -> void:
	var burnt := label == "LED" and glow > 1
	var level := 0.0 if burnt else minf(glow, 1)
	if level > 0:
		for radius: int in [24, 18, 13]:
			disc("#ff7a55%02x" % roundi(0.16 * level * 255), at.x, at.y, roundi(radius * (0.6 + level * 0.4)))
	fill("#c7ccd2", at.x - 1, at.y - 12, 2, 24)
	disc("#0d1119", at.x, at.y, 9)
	disc("#3a3f47" if burnt else "#ff5a45" if level > 0.6 else "#c23b30" if level > 0.2 else "#7d2a26", at.x, at.y, 8)
	fill("#59606a" if burnt else "#ffe0c9" if level > 0.6 else "#e07b6c", at.x - 4, at.y - 5, 3, 3)
	if burnt:
		for i in 3:
			var rise := fmod(time * 14 + i * 9, 27)
			disc("#9aa2adaa", at.x + roundf(sin(rise / 4 + i) * 3), at.y - 10 - roundf(rise), 2 + roundi(rise / 12))
	if label == "LED":
		text(label, at.x + 14, at.y - 4, "#c9f2d8")
	else:
		centered(label, at.x, 17, "#c9f2d8")


func _paint_wires(layout: Layout, powered: bool, time: float) -> void:
	for wire in layout.wires:
		for i in range(1, wire.size()):
			var area := Rect2(wire[i - 1], Vector2.ZERO).expand(wire[i])
			fill("#0f3b2b", area.position.x - 1, area.position.y - 1, area.size.x + 4, area.size.y + 4)
			fill("#d9a441", area.position.x, area.position.y, area.size.x + 2, area.size.y + 2)
	if not powered:
		return
	for wire in layout.wires:
		var travelled := 0.0
		for i in range(1, wire.size()):
			var length := wire[i - 1].distance_to(wire[i])
			var at := fposmod(time * 40 - travelled, 14)
			while at < length:
				var point := wire[i - 1].lerp(wire[i], at / length)
				fill("#fff6c2", point.x, point.y, 2, 2)
				at += 14
			travelled += length


## Entradas y salidas del sumador, que recorren los cuatro casos.
func _paint_pins(outcome: Circuit.Outcome, time: float) -> void:
	var row: PackedInt32Array = outcome.table[int(time) % 4] if outcome else PackedInt32Array([0, 0, 0, 0])
	var places: PackedVector2Array = [Vector2(28, 30), Vector2(28, 84), Vector2(220, 36), Vector2(220, 78)]
	for i in 4:
		var at := places[i]
		disc("#0d1119", at.x, at.y, 7)
		disc("#ff5a45" if row[i] else "#5f2724", at.x, at.y, 6)
		text("ABSC"[i], at.x - 20 if at.x < 100 else at.x + 11, at.y - 4, "#c9f2d8")
