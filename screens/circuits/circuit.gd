class_name Circuit
## Un reto del banco de circuitos: sus piezas y la fórmula real con la que se mide.

enum Drawing { LED, DIVIDER, PARALLEL, RC, FILTER, ADDER }


## Pieza que se puede cambiar y sus valores posibles.
class Part:
	var key: String
	var label: String
	var values: PackedFloat64Array
	var names: PackedStringArray

	func name_of(value: float) -> String:
		return names[values.find(value)]


## Lo que marcan los instrumentos al energizar.
class Outcome:
	## Pares [nombre, valor].
	var readings: Array[PackedStringArray] = []
	## Energía de la salida, de 0 a más de 1 si se quema.
	var glow := 0.0
	var solved := false
	var message := ""
	## Curva del osciloscopio, de 0 a 1, y el punto por el que debe pasar.
	var curve: PackedFloat64Array = []
	var target := Vector2.ZERO
	## Tabla de verdad: filas de A, B, suma y acarreo.
	var table: Array[PackedInt32Array] = []


const SAMPLES := 80
const PREFIXES: Array[Array] = [[1e6, "M"], [1e3, "k"], [1.0, ""], [1e-3, "m"], [1e-6, "µ"], [1e-9, "n"]]
const GATES: PackedStringArray = ["AND", "OR", "XOR", "NAND", "NOR"]

var id: String
var title: String
var reward: int
var drawing: Drawing
var theory: String
var goal: String
var parts: Array[Part] = []
## Recibe los valores elegidos por pieza y devuelve un Outcome.
var evaluate: Callable

static var _all: Array[Circuit] = []


static func all() -> Array[Circuit]:
	if _all.is_empty():
		_all = [_led(), _divider(), _parallel(), _delay(), _filter(), _adder()]
	return _all


static func _led() -> Circuit:
	var it := _new("led", "1. Encender un LED", 500, Drawing.LED)
	it.theory = "Ley de Ohm: V = I · R. El LED se queda con unos 2 V; el resto cae en la resistencia, así que I = (Vfuente − Vled) / R."
	it.goal = "Con una fuente de 9 V, haz pasar entre 15 mA y 20 mA por el LED. Más de 20 mA lo queman."
	it._add_part("r", "R", "Ω", [100, 220, 330, 390, 470, 680, 1000])
	it.evaluate = func(v: Dictionary) -> Outcome:
		var out := Outcome.new()
		var current: float = (9 - 2) / v.r
		out.solved = current >= 0.015 and current <= 0.02
		out.readings = [["Corriente", units(current, "A")], ["Voltaje en R", units(7, "V")]]
		out.glow = current / 0.02
		out.message = "Brilla perfecto y dentro de su límite." if out.solved else "¡Se quemó! Demasiada corriente: sube R." if current > 0.02 else "Brilla muy poco: baja R."
		return out
	return it


static func _divider() -> Circuit:
	var it := _new("divisor", "2. Divisor de tensión", 700, Drawing.DIVIDER)
	it.theory = "Dos resistencias en serie reparten el voltaje según su valor: Vsalida = Vfuente · R2 / (R1 + R2)."
	it.goal = "Un sensor necesita 3.3 V (±5 %) a partir de 12 V, gastando menos de 2 mA."
	for label: String in ["R1", "R2"]:
		it._add_part(label.to_lower(), label, "Ω", [470, 1000, 1500, 2200, 3900, 5600, 10000, 22000])
	it.evaluate = func(v: Dictionary) -> Outcome:
		var out := Outcome.new()
		var voltage: float = 12 * v.r2 / (v.r1 + v.r2)
		var current: float = 12 / (v.r1 + v.r2)
		var accurate := _within(voltage, 3.3, 0.05)
		out.solved = accurate and current < 0.002
		out.readings = [["Vsalida", units(voltage, "V")], ["Corriente", units(current, "A")]]
		out.glow = minf(voltage / 3.3, 1.4)
		if out.solved: out.message = "El sensor enciende y casi no gasta."
		elif accurate: out.message = "El voltaje está bien, pero gasta demasiado: usa valores más grandes con la misma proporción."
		elif voltage > 3.3: out.message = "Demasiado voltaje: R2 debe ser menor respecto a R1."
		else: out.message = "Falta voltaje: R2 debe ser mayor respecto a R1."
		return out
	return it


static func _parallel() -> Circuit:
	var it := _new("paralelo", "3. Resistencias en paralelo", 800, Drawing.PARALLEL)
	it.theory = "En paralelo todas reciben el mismo voltaje y las corrientes se suman (ley de corrientes de Kirchhoff). 1/Req = 1/R1 + 1/R2."
	it.goal = "Con 5 V, la fuente debe entregar entre 7 mA y 7.5 mA en total, sin pasar de 5.1 mA en ninguna rama."
	for label: String in ["R1", "R2"]:
		it._add_part(label.to_lower(), label, "Ω", [470, 680, 1000, 1500, 2200, 3300, 4700])
	it.evaluate = func(v: Dictionary) -> Outcome:
		var out := Outcome.new()
		var first: float = 5 / v.r1
		var second: float = 5 / v.r2
		var total := first + second
		var overload := maxf(first, second) > 0.0051
		out.solved = not overload and total >= 0.007 and total <= 0.0075
		out.readings = [["I1", units(first, "A")], ["I2", units(second, "A")], ["I total", units(total, "A")], ["Req", units(v.r1 * v.r2 / (v.r1 + v.r2), "Ω")]]
		out.glow = total / 0.0073
		if out.solved: out.message = "Kirchhoff estaría orgulloso."
		elif overload: out.message = "Una rama lleva demasiada corriente: sube su resistencia."
		else: out.message = "Demasiada corriente total." if total > 0.0075 else "Falta corriente total."
		return out
	return it


static func _delay() -> Circuit:
	var it := _new("rc", "4. Carga de un capacitor", 1000, Drawing.RC)
	it.theory = "Un capacitor se carga como V(t) = Vf · (1 − e^(−t/τ)), con τ = R · C. Al pasar un τ llega al 63.2 %."
	it.goal = "Diseña un retardo: con 5 V, el capacitor debe llegar a 3.16 V al cabo de 1 s (±10 %)."
	it._add_part("r", "R", "Ω", [1000, 4700, 10000, 47000, 100000])
	it._add_part("c", "C", "F", [1e-6, 4.7e-6, 22e-6, 100e-6, 470e-6])
	it.evaluate = func(v: Dictionary) -> Outcome:
		var out := Outcome.new()
		var tau: float = v.r * v.c
		out.solved = _within(tau, 1, 0.1)
		out.readings = [["τ", units(tau, "s")], ["V en 1 s", units(5 * (1 - exp(-1 / tau)), "V")]]
		out.glow = 1 - exp(-1 / tau)
		out.message = "El retardo es de un segundo." if out.solved else "Carga muy lento: reduce R o C." if tau > 1.1 else "Carga muy rápido: aumenta R o C."
		out.curve = _sample(func(t: float) -> float: return 1 - exp(-t * 3 / tau))
		out.target = Vector2(1 / 3.0, 0.632)
		return out
	return it


static func _filter() -> Circuit:
	var it := _new("filtro", "5. Filtro pasa bajos", 1200, Drawing.FILTER)
	it.theory = "Un RC deja pasar las frecuencias bajas. En la frecuencia de corte fc = 1 / (2π · R · C) la salida baja al 70.7 % (−3 dB)."
	it.goal = "Quita el pitido de un audio: coloca la frecuencia de corte en 1 kHz (±10 %)."
	it._add_part("r", "R", "Ω", [470, 1000, 1500, 3300, 10000])
	it._add_part("c", "C", "F", [1e-9, 10e-9, 47e-9, 100e-9, 1e-6])
	it.evaluate = func(v: Dictionary) -> Outcome:
		var out := Outcome.new()
		var cutoff: float = 1 / (TAU * v.r * v.c)
		var gain := func(frequency: float) -> float: return 1 / sqrt(1 + (frequency / cutoff) ** 2)
		out.solved = _within(cutoff, 1000, 0.1)
		out.readings = [["fc", units(cutoff, "Hz")], ["Ganancia a 10 kHz", "%d %%" % roundi(gain.call(10000) * 100)]]
		out.glow = 1.0 if out.solved else 0.4
		if out.solved: out.message = "El pitido desapareció y la voz se oye clara."
		elif cutoff > 1100: out.message = "El pitido sigue pasando: baja fc aumentando R o C."
		else: out.message = "También cortaste la voz: sube fc reduciendo R o C."
		out.curve = _sample(func(t: float) -> float: return gain.call(10 ** (1 + t * 4)))
		out.target = Vector2(0.5, 0.707)
		return out
	return it


static func _adder() -> Circuit:
	var it := _new("sumador", "6. Medio sumador", 1200, Drawing.ADDER)
	it.theory = "Sumar dos bits da un resultado y un acarreo: 1 + 1 = 10 en binario. Cada salida es una compuerta lógica distinta."
	it.goal = "Elige las compuertas para que Suma y Acarreo sean correctos en los cuatro casos."
	for pair: Array in [["s", "Suma"], ["c", "Acarreo"]]:
		var part := Part.new()
		part.key = pair[0]
		part.label = pair[1]
		part.values = range(GATES.size())
		part.names = GATES
		it.parts.append(part)
	it.evaluate = func(v: Dictionary) -> Outcome:
		var out := Outcome.new()
		var right := 0
		for bits in 4:
			var a := bits >> 1
			var b := bits & 1
			var row: PackedInt32Array = [a, b, _gate(int(v.s), a, b), _gate(int(v.c), a, b)]
			out.table.append(row)
			if a + b == row[3] * 2 + row[2]:
				right += 1
		out.solved = right == 4
		out.readings = [["Casos correctos", "%d de 4" % right]]
		out.glow = right / 4.0
		out.message = "Así suma un procesador, bit por bit." if out.solved else "Compara cada fila: A + B debe ser igual a Acarreo·2 + Suma."
		return out
	return it


static func _gate(kind: int, a: int, b: int) -> int:
	match kind:
		0: return a & b
		1: return a | b
		2: return a ^ b
		3: return 1 - (a & b)
		_: return 1 - (a | b)


## Valor con tres cifras y su prefijo: 4700 -> "4.7 kΩ".
static func units(value: float, unit: String) -> String:
	if value == 0:
		return "0 %s" % unit
	var chosen: Array = PREFIXES.back()
	for prefix in PREFIXES:
		if absf(value) >= prefix[0] * 0.9995:
			chosen = prefix
			break
	var scaled: float = value / chosen[0]
	var decimals := 2 - floori(log(absf(scaled)) / log(10) + 1e-9)
	return "%s %s%s" % [String.num(snappedf(scaled, 10.0 ** -decimals), maxi(decimals, 0)).trim_suffix(".0"), chosen[1], unit]


static func _new(new_id: String, new_title: String, new_reward: int, new_drawing: Drawing) -> Circuit:
	var it := Circuit.new()
	it.id = new_id
	it.title = new_title
	it.reward = new_reward
	it.drawing = new_drawing
	return it


func _add_part(key: String, label: String, unit: String, values: PackedFloat64Array) -> void:
	var part := Part.new()
	part.key = key
	part.label = label
	part.values = values
	for value in values:
		part.names.append(units(value, unit))
	parts.append(part)


static func _within(value: float, target: float, tolerance: float) -> bool:
	return absf(value - target) <= target * tolerance


static func _sample(formula: Callable) -> PackedFloat64Array:
	var points: PackedFloat64Array = []
	for i in SAMPLES:
		points.append(formula.call(i / float(SAMPLES - 1)))
	return points
