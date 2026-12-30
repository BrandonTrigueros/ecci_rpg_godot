class_name CMachine
## Computadora de pila que ejecuta lo que produce CCompiler. Cada instrucción es una función de esta
## clase con un solo argumento; los valores intermedios viven en una pila.

const TIME_LIMIT_MS := 3000
const OUTPUT_LIMIT := 20_000
const MEMORY_LIMIT := 1_000_000
const CALL_LIMIT := 20_000


## Función escrita en el programa.
class Function:
	var name: String
	var result: CType
	var parameters: Array[CType] = []
	## Primera instrucción; -1 mientras solo esté declarada.
	var entry := -1
	## Casillas que necesitan sus variables.
	var size := 0


## Llamada a una función de CLibrary.
class LibraryCall:
	var function: Callable
	var types: Array[CType] = []
	var returns := false


var code: Array[Callable] = []
var arguments: Array = []
var lines: PackedInt32Array = []

## Una casilla por número o puntero; null si nunca se le dio valor. La 0 es NULL.
var memory: Array = [null]
var input := ""
var input_position := 0
var output := ""
var error := ""

var _stack: Array = []
## Por cada llamada: instrucción de regreso y primera casilla de quien llamó.
var _calls: Array[Vector2i] = []
## Primera casilla de la función actual.
var _frame := 0
var _next := 0
var _running := false


## Agrega una instrucción y devuelve su posición.
func emit(instruction: Callable, argument: Variant, line: int) -> int:
	code.append(instruction)
	arguments.append(argument)
	lines.append(line)
	return code.size() - 1


## Descarta las instrucciones desde `position`.
func rewind(position: int) -> void:
	code.resize(position)
	arguments.resize(position)
	lines.resize(position)


func run() -> void:
	var deadline := Time.get_ticks_msec() + TIME_LIMIT_MS
	var steps := 0
	_running = true
	while _running:
		var current := _next
		_next += 1
		code[current].call(arguments[current])
		steps += 1
		if steps & 4095 == 0 and Time.get_ticks_msec() > deadline:
			fail("El programa tardó demasiado: ¿hay un ciclo infinito?", false)


## Detiene el programa con un error de la línea actual.
func fail(message: String, with_line := true) -> void:
	_running = false
	if not error:
		error = "Línea %d: %s" % [lines[_next - 1], message] if with_line else message


func write(text: String) -> void:
	output += text
	if output.length() > OUTPUT_LIMIT:
		fail("El programa imprimió demasiado texto.", false)


## Lee una casilla comprobando que sea válida.
func read_cell(address: int) -> Variant:
	if address <= 0 or address >= memory.size():
		fail("se lee memoria que no es del programa. Revisa los punteros y los índices.")
		return 0
	var value: Variant = memory[address]
	if value == null:
		fail("se usa un valor que nunca se asignó.")
		return 0
	return value


func write_cell(address: int, value: Variant) -> void:
	if address <= 0 or address >= memory.size():
		fail("se escribe en memoria que no es del programa. Revisa los punteros y los índices.")
		return
	memory[address] = value


## Texto que empieza en `address` y termina en un 0.
func read_text(address: int) -> String:
	var text := ""
	while _running:
		var letter: int = read_cell(address)
		if letter == 0:
			break
		text += char(letter)
		address += 1
	return text


func write_text(address: int, text: String) -> void:
	for i in text.length():
		write_cell(address + i, text.unicode_at(i))
	write_cell(address + text.length(), 0)


# --- Valores y memoria ---

func push(value: Variant) -> void:
	_stack.push_back(value)


func push_local(offset: int) -> void:
	_stack.push_back(_frame + offset)


func drop(_unused: Variant) -> void:
	_stack.pop_back()


func duplicate_top(_unused: Variant) -> void:
	_stack.push_back(_stack.back())


func swap(_unused: Variant) -> void:
	var top: Variant = _stack.pop_back()
	_stack.push_back(top)
	_stack.push_back(_stack.pop_at(-2))


func load_value(_unused: Variant) -> void:
	_stack.push_back(read_cell(_stack.pop_back()))


## [dirección, valor] -> valor
func store(_unused: Variant) -> void:
	var value: Variant = _stack.pop_back()
	write_cell(_stack.pop_back(), value)
	_stack.push_back(value)


func convert(type: CType) -> void:
	_stack.push_back(type.fit(_stack.pop_back()))


## [dirección, índice] -> dirección del elemento. `shape` es (casillas por elemento, cantidad o 0 si no se sabe).
func index(shape: Vector2i) -> void:
	var position: int = _stack.pop_back()
	if shape.y > 0 and (position < 0 or position >= shape.y):
		fail("el índice %d se sale del arreglo, que va de 0 a %d." % [position, shape.y - 1])
	_stack.push_back(_stack.pop_back() + position * shape.x)


## [dirección] -> valor; `step` dice cuánto sumar y si se usa el valor de antes.
func increment(step: Dictionary) -> void:
	var address: int = _stack.pop_back()
	var before: Variant = read_cell(address)
	var after: Variant = step.type.fit(before + step.amount)
	write_cell(address, after)
	_stack.push_back(before if step.after_use else after)


## Pone en cero las casillas de un arreglo.
func clear(cells: int) -> void:
	var address: int = _stack.pop_back()
	for i in cells:
		write_cell(address + i, 0)


## [cantidad] -> dirección de un arreglo nuevo cuyo tamaño solo se sabe al ejecutar.
func allocate(cells_each: int) -> void:
	var amount: int = _stack.pop_back()
	_stack.push_back(memory.size())
	if amount <= 0:
		fail("un arreglo no puede tener tamaño %d." % amount)
	else:
		_grow(amount * cells_each)


func _grow(cells: int) -> void:
	if memory.size() + cells > MEMORY_LIMIT:
		fail("el programa necesita demasiada memoria.")
	else:
		memory.resize(memory.size() + cells)


# --- Operaciones ---

func add(type: CType) -> void:
	var b: Variant = _stack.pop_back()
	_stack.push_back(type.fit(_stack.pop_back() + b))


func subtract(type: CType) -> void:
	var b: Variant = _stack.pop_back()
	_stack.push_back(type.fit(_stack.pop_back() - b))


func multiply(type: CType) -> void:
	var b: Variant = _stack.pop_back()
	_stack.push_back(type.fit(_stack.pop_back() * b))


func divide(type: CType) -> void:
	var b: Variant = _stack.pop_back()
	var a: Variant = _stack.pop_back()
	if b == 0:
		fail("división entre cero.")
		b = 1
	_stack.push_back(type.fit(a / b))


func modulo(type: CType) -> void:
	var b: int = _stack.pop_back()
	var a: int = _stack.pop_back()
	if b == 0:
		fail("residuo de una división entre cero.")
		b = 1
	_stack.push_back(type.fit(a % b))


func bit_and(type: CType) -> void:
	_stack.push_back(type.fit(_stack.pop_back() & _stack.pop_back()))


func bit_or(type: CType) -> void:
	_stack.push_back(type.fit(_stack.pop_back() | _stack.pop_back()))


func bit_xor(type: CType) -> void:
	_stack.push_back(type.fit(_stack.pop_back() ^ _stack.pop_back()))


func shift_left(type: CType) -> void:
	var b: int = _stack.pop_back() & 63
	_stack.push_back(type.fit(_stack.pop_back() << b))


func shift_right(type: CType) -> void:
	var b: int = _stack.pop_back() & 63
	_stack.push_back(type.fit(_stack.pop_back() >> b))


func less(_type: CType) -> void:
	_stack.push_back(int(_stack.pop_back() > _stack.pop_back()))


func less_equal(_type: CType) -> void:
	_stack.push_back(int(_stack.pop_back() >= _stack.pop_back()))


func greater(_type: CType) -> void:
	_stack.push_back(int(_stack.pop_back() < _stack.pop_back()))


func greater_equal(_type: CType) -> void:
	_stack.push_back(int(_stack.pop_back() <= _stack.pop_back()))


func equal(_type: CType) -> void:
	_stack.push_back(int(_stack.pop_back() == _stack.pop_back()))


func different(_type: CType) -> void:
	_stack.push_back(int(_stack.pop_back() != _stack.pop_back()))


## Distancia entre dos punteros, en elementos.
func distance(cells_each: int) -> void:
	var b: int = _stack.pop_back()
	_stack.push_back((_stack.pop_back() - b) / cells_each)


func negate(type: CType) -> void:
	_stack.push_back(type.fit(-_stack.pop_back()))


func complement(type: CType) -> void:
	_stack.push_back(type.fit(~_stack.pop_back()))


func is_zero(_unused: Variant) -> void:
	_stack.push_back(int(_stack.pop_back() == 0))


func is_true(_unused: Variant) -> void:
	_stack.push_back(int(_stack.pop_back() != 0))


# --- Saltos y llamadas ---

func nothing(_unused: Variant) -> void:
	pass


func jump(target: int) -> void:
	_next = target


func jump_if_zero(target: int) -> void:
	if _stack.pop_back() == 0:
		_next = target


## Para && y ||: si el primer valor ya decide, lo deja como resultado y salta; si no, lo quita.
func decide_and(target: int) -> void:
	if _stack.back() == 0:
		_next = target
	else:
		_stack.pop_back()


func decide_or(target: int) -> void:
	if _stack.back() != 0:
		_stack[-1] = 1
		_next = target
	else:
		_stack.pop_back()


## Los argumentos están en la pila, el último arriba.
func call_function(function: Function) -> void:
	if _calls.size() >= CALL_LIMIT:
		fail("%s se llama a sí misma sin parar: ¿le falta un caso base?" % function.name)
		return
	_calls.push_back(Vector2i(_next, _frame))
	_frame = memory.size()
	_grow(function.size)
	if _running:
		for i in range(function.parameters.size() - 1, -1, -1):
			memory[_frame + i] = _stack.pop_back()
		_next = function.entry


## El valor devuelto, si hay, se queda en la pila.
func return_from(_unused: Variant) -> void:
	memory.resize(_frame)
	var caller: Vector2i = _calls.pop_back()
	_next = caller.x
	_frame = caller.y


func missing_return(function_name: String) -> void:
	fail("la función %s terminó sin un return." % function_name)


func call_library(library_call: LibraryCall) -> void:
	var values: Array = []
	for i in library_call.types.size():
		values.push_front(_stack.pop_back())
	var result: Variant = library_call.function.call(self, values, library_call.types)
	if library_call.returns:
		_stack.push_back(result)


func halt(_unused: Variant) -> void:
	_running = false
