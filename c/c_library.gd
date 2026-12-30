class_name CLibrary
## Funciones de la biblioteca estándar de C que admite el compilador de la escuela.


class Entry:
	var header: String
	var result: CType
	var parameters: Array[CType]
	## Acepta más argumentos después de los fijos, como printf.
	var variadic := false
	## Recibe (máquina, valores, tipos).
	var run: Callable

	func _init(new_header: String, new_result: CType, new_parameters: Array[CType], new_run: Callable, is_variadic := false) -> void:
		header = new_header
		result = new_result
		parameters = new_parameters
		run = new_run
		variadic = is_variadic


const WHITE := " \t\r\n"

static var _entries: Dictionary[String, Entry] = {}
static var _conversion := RegEx.create_from_string(r"%([-+ 0#]*)(\d*)(?:\.(\d+))?(hh|h|ll|l|L)?(.)|%")


## null si no existe.
static func find(name: String) -> Entry:
	if _entries.is_empty():
		_fill()
	return _entries.get(name)


static func _fill() -> void:
	var text := CType.pointer_to(CType.char_type)
	var integer := CType.int_type
	var decimal := CType.double_type
	_entries = {
		"printf": Entry.new("stdio.h", integer, [text], _printf, true),
		"scanf": Entry.new("stdio.h", integer, [text], _scanf, true),
		"puts": Entry.new("stdio.h", integer, [text], func(machine: CMachine, values: Array, _types: Array) -> int:
			machine.write(machine.read_text(values[0]) + "\n")
			return 1),
		"putchar": Entry.new("stdio.h", integer, [integer], func(machine: CMachine, values: Array, _types: Array) -> int:
			machine.write(char(values[0]))
			return values[0]),
		"getchar": Entry.new("stdio.h", integer, [], func(machine: CMachine, _values: Array, _types: Array) -> int:
			machine.input_position += 1
			return machine.input.unicode_at(machine.input_position - 1) if machine.input_position <= machine.input.length() else -1),
		"abs": Entry.new("stdlib.h", integer, [integer], func(_machine: CMachine, values: Array, _types: Array) -> int: return absi(values[0])),
		"sqrt": Entry.new("math.h", decimal, [decimal], func(_machine: CMachine, values: Array, _types: Array) -> float: return sqrt(values[0])),
		"pow": Entry.new("math.h", decimal, [decimal, decimal], func(_machine: CMachine, values: Array, _types: Array) -> float: return pow(values[0], values[1])),
		"fabs": Entry.new("math.h", decimal, [decimal], func(_machine: CMachine, values: Array, _types: Array) -> float: return absf(values[0])),
		"floor": Entry.new("math.h", decimal, [decimal], func(_machine: CMachine, values: Array, _types: Array) -> float: return floorf(values[0])),
		"ceil": Entry.new("math.h", decimal, [decimal], func(_machine: CMachine, values: Array, _types: Array) -> float: return ceilf(values[0])),
		"round": Entry.new("math.h", decimal, [decimal], func(_machine: CMachine, values: Array, _types: Array) -> float: return roundf(values[0])),
		"strlen": Entry.new("string.h", integer, [text], func(machine: CMachine, values: Array, _types: Array) -> int: return machine.read_text(values[0]).length()),
		"strcmp": Entry.new("string.h", integer, [text, text], func(machine: CMachine, values: Array, _types: Array) -> int: return machine.read_text(values[0]).casecmp_to(machine.read_text(values[1]))),
		"strcpy": Entry.new("string.h", text, [text, text], func(machine: CMachine, values: Array, _types: Array) -> int:
			machine.write_text(values[0], machine.read_text(values[1]))
			return values[0]),
	}


static func _printf(machine: CMachine, values: Array, types: Array[CType]) -> int:
	var format := machine.read_text(values[0])
	var result := ""
	var used := 1
	var copied := 0
	for found in _conversion.search_all(format):
		result += format.substr(copied, found.get_start() - copied)
		copied = found.get_end()
		var letter := found.get_string(5)
		if letter == "%":
			result += "%"
			continue
		if used >= values.size():
			machine.fail("printf tiene más % que valores.")
			return 0
		result += _pad(_format_value(machine, found, values[used], types[used]), found.get_string(1), found.get_string(2).to_int())
		used += 1
	if used < values.size():
		machine.fail("printf recibe más valores que %.")
	result += format.substr(copied)
	machine.write(result)
	return result.length()


static func _format_value(machine: CMachine, found: RegExMatch, value: Variant, type: CType) -> String:
	var letter := found.get_string(5)
	var precision := found.get_string(3).to_int() if found.get_string(3) else -1
	var text := ""
	match letter:
		"d", "i", "u", "c", "x", "X", "o":
			if type.is_decimal() or type.is_pointer():
				machine.fail("%%%s espera un entero y recibió un %s." % [letter, type.describe()])
				return ""
			match letter:
				"c": return char(value)
				"x": text = String.num_uint64(value & 0xFFFFFFFF, 16)
				"X": text = String.num_uint64(value & 0xFFFFFFFF, 16, true)
				"o": text = String.num_uint64(value & 0xFFFFFFFF, 8)
				"u": text = str(value & 0xFFFFFFFF if value < 0 else value)
				_: text = str(value)
		"f", "e", "g":
			if not type.is_decimal():
				machine.fail("%%%s espera un decimal y recibió un %s." % [letter, type.describe()])
				return ""
			if is_nan(value) or is_inf(value):
				text = "nan" if is_nan(value) else "inf" if value > 0 else "-inf"
			elif letter == "g":
				text = String.num(value, 6)
			elif letter == "e":
				var exponent := floori(log(absf(value)) / log(10)) if value else 0
				text = "%.*fe%s%02d" % [6 if precision < 0 else precision, value / 10.0 ** exponent, "-" if exponent < 0 else "+", absi(exponent)]
			else:
				text = "%.*f" % [6 if precision < 0 else precision, value]
		"s":
			if not type.is_pointer() or type.target.kind != CType.Kind.CHAR:
				machine.fail("%%s espera un texto y recibió un %s." % type.describe())
				return ""
			text = machine.read_text(value)
			return text.left(precision) if precision >= 0 else text
		"p":
			text = "0x%x" % value
		_:
			machine.fail("printf no entiende %s. Para escribir un %% se usa %%%%." % found.get_string())
			return ""
	return "+" + text if found.get_string(1).contains("+") and not text.begins_with("-") else text


static func _pad(text: String, flags: String, width: int) -> String:
	if flags.contains("-"):
		return text.rpad(width)
	if flags.contains("0"):
		var sign_length := 1 if text.begins_with("-") or text.begins_with("+") else 0
		return text.left(sign_length) + text.substr(sign_length).lpad(width - sign_length, "0")
	return text.lpad(width)


static func _scanf(machine: CMachine, values: Array, types: Array[CType]) -> int:
	var format := machine.read_text(values[0])
	var read := 0
	var i := 0
	while i < format.length():
		if format[i] in WHITE:
			_skip_white(machine)
			i += 1
			continue
		if format[i] != "%":
			_skip_white(machine)
			if not _next_is(machine, format[i]):
				return read
			i += 1
			continue
		var found := _conversion.search(format, i)
		i = found.get_end()
		var letter := found.get_string(5)
		if read + 1 >= values.size():
			machine.fail("scanf tiene más % que variables.")
			return read
		var type := types[read + 1]
		if not type.is_pointer():
			machine.fail("scanf necesita la dirección de la variable: ¿falta un &?")
			return read
		if letter != "c":
			_skip_white(machine)
		if machine.input_position >= machine.input.length():
			return read if read > 0 else -1
		if not _scan_value(machine, letter, found.get_string(4), found.get_string(2).to_int(), values[read + 1], type.target):
			return read
		read += 1
	if read + 1 < values.size():
		machine.fail("scanf recibe más variables que %.")
	return read


## Lee un valor de la entrada y lo guarda; devuelve false si no era del tipo pedido.
static func _scan_value(machine: CMachine, letter: String, size: String, width: int, address: int, type: CType) -> bool:
	var expected := { "d": [CType.Kind.INT, CType.Kind.UNSIGNED], "i": [CType.Kind.INT], "u": [CType.Kind.UNSIGNED, CType.Kind.INT], "f": [CType.Kind.FLOAT], "c": [CType.Kind.CHAR], "s": [CType.Kind.CHAR] }
	if not expected.has(letter):
		machine.fail("scanf no entiende %%%s." % letter)
		return false
	var kinds: Array = expected[letter]
	if size:
		kinds = [CType.Kind.DOUBLE] if letter == "f" else [CType.Kind.LONG]
	if type.kind not in kinds:
		machine.fail("%%%s%s no sirve para leer un %s." % [size, letter, type.describe()])
		return false

	if letter == "c":
		machine.write_cell(address, machine.input.unicode_at(machine.input_position))
		machine.input_position += 1
		return true
	var pattern := r"\G\S+" if letter == "s" else r"\G[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?" if letter == "f" else r"\G[+-]?\d+"
	var found := RegEx.create_from_string(pattern).search(machine.input, machine.input_position)
	if not found:
		return false
	var text := found.get_string()
	if width > 0:
		text = text.left(width)
	machine.input_position += text.length()
	if letter == "s":
		machine.write_text(address, text)
	else:
		machine.write_cell(address, type.fit(text.to_float() if letter == "f" else text.to_int()))
	return true


static func _skip_white(machine: CMachine) -> void:
	while machine.input_position < machine.input.length() and machine.input[machine.input_position] in WHITE:
		machine.input_position += 1


static func _next_is(machine: CMachine, letter: String) -> bool:
	if machine.input_position >= machine.input.length() or machine.input[machine.input_position] != letter:
		return false
	machine.input_position += 1
	return true
