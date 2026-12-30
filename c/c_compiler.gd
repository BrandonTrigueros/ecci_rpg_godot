class_name CCompiler
## Lee un programa de C de arriba hacia abajo y escribe las instrucciones de CMachine en una sola
## pasada. Cada expresión deja su valor en la pila de la máquina.


class Variable:
	var type: CType
	## Casilla de memoria, contada desde el inicio de su función si es local.
	var place := 0
	var is_global := false


## Lo que se sabe del valor que acaba de quedar en la pila.
class Value:
	var type: CType
	## En la pila está la dirección de una variable, no su contenido.
	var is_address := false
	## Es el número 0, que también vale como puntero nulo.
	var is_null := false

	func _init(new_type: CType, address := false) -> void:
		type = new_type
		is_address = address


const TYPE_WORDS: PackedStringArray = ["void", "char", "short", "int", "long", "float", "double", "unsigned", "signed", "const", "bool", "static"]
const KEYWORDS: PackedStringArray = ["if", "else", "for", "while", "do", "switch", "case", "default", "return", "break", "continue", "sizeof"]
const UNSUPPORTED: PackedStringArray = ["struct", "union", "enum", "typedef", "goto"]
## De menor a mayor prioridad.
const LEVELS: Array[Array] = [["||"], ["&&"], ["|"], ["^"], ["&"], ["==", "!="], ["<", "<=", ">", ">="], ["<<", ">>"], ["+", "-"], ["*", "/", "%"]]
const ASSIGNMENTS: PackedStringArray = ["+=", "-=", "*=", "/=", "%=", "&=", "|=", "^=", "<<=", ">>="]
const ONLY_INTEGERS: PackedStringArray = ["%", "&", "|", "^", "<<", ">>"]
const COMPARISONS: PackedStringArray = ["==", "!=", "<", "<=", ">", ">="]

var error := ""

var _machine: CMachine
var _tokens: Array[CLexer.Token]
var _headers: PackedStringArray
var _position := 0
var _token: CLexer.Token
## Variables visibles: la primera capa es la global y cada bloque agrega otra.
var _scopes: Array[Dictionary] = [{}]
var _functions: Dictionary[String, CMachine.Function] = {}
var _function: CMachine.Function
## Casillas ocupadas en la función actual.
var _used := 0
## Saltos pendientes de cada ciclo o switch abierto.
var _breaks: Array[PackedInt32Array] = []
var _continues: Array[PackedInt32Array] = []
var _operations: Dictionary[String, Callable]


func _init(code: String, machine: CMachine) -> void:
	_machine = machine
	_operations = {
		"+": machine.add, "-": machine.subtract, "*": machine.multiply, "/": machine.divide, "%": machine.modulo,
		"&": machine.bit_and, "|": machine.bit_or, "^": machine.bit_xor, "<<": machine.shift_left, ">>": machine.shift_right,
		"==": machine.equal, "!=": machine.different, "<": machine.less, "<=": machine.less_equal, ">": machine.greater, ">=": machine.greater_equal,
	}
	var lexer := CLexer.new(code)
	error = lexer.error
	_tokens = lexer.tokens
	_headers = lexer.headers
	_token = _tokens[0]
	while not error and _token.kind != CLexer.Kind.END:
		_top_level()
	if not error:
		_finish()


# --- Programa ---

func _top_level() -> void:
	var base := _type()
	if _accept(";"):
		return
	while not error:
		var type := _stars(base)
		var name := _name()
		if _is("("):
			_define_function(type, name)
			return
		_declare(type, name)
		if not _accept(","):
			_expect(";")
			return


## Los parámetros y el cuerpo; sin cuerpo es solo un aviso de que la función existe.
func _define_function(result: CType, name: String) -> void:
	var line := _token.line
	var function: CMachine.Function = _functions.get(name)
	if CLibrary.find(name) or (function and function.entry >= 0):
		_fail("la función %s ya existe." % name)
		return
	if not function:
		function = CMachine.Function.new()
	function.name = name
	function.result = result
	function.parameters = []
	_functions[name] = function
	_used = 0
	_scopes.append({})
	_expect("(")
	if _is("void") and _tokens[_position + 1].text == ")":
		_advance()
	while not error and not _is(")"):
		var type := _stars(_type())
		var parameter_name := _name() if _token.kind == CLexer.Kind.WORD else "(sin nombre %d)" % _used
		type = _array_parameter(type)
		function.parameters.append(type)
		_function = function
		_add_variable(type, parameter_name)
		if not _accept(","):
			break
	_expect(")")
	_function = function
	if _is("{"):
		# Lo que está fuera de las funciones se ejecuta de corrido, así que se salta el cuerpo.
		var skip := _emit(_machine.jump)
		function.entry = _here()
		_block()
		if result.kind == CType.Kind.VOID:
			_emit(_machine.return_from)
		elif name == "main":
			_emit(_machine.push, 0)
			_emit(_machine.return_from)
		else:
			_emit(_machine.missing_return, name)
		_land(skip)
	else:
		_expect(";")
	_function = null
	_scopes.pop_back()
	if result.is_number() and name == "main" and result.kind != CType.Kind.INT:
		_fail_at(line, "main debe ser de tipo int.")


## Un parámetro `int v[]` es en realidad un puntero.
func _array_parameter(type: CType) -> CType:
	if not _accept("["):
		return type
	while not error and not _accept("]"):
		_advance()
		if _token.kind == CLexer.Kind.END:
			_fail("falta ].")
	return CType.pointer_to(_array_dimensions(type))


## Llama a main cuando ya se leyó todo.
func _finish() -> void:
	for name in _functions:
		if _functions[name].entry < 0:
			error = "La función %s está anunciada, pero le falta el cuerpo." % name
			return
	if not _functions.has("main"):
		error = "Falta la función main."
		return
	var main := _functions["main"]
	for i in main.parameters.size():
		_emit(_machine.push, 0)
	_emit(_machine.call_function, main)
	_emit(_machine.halt)


# --- Declaraciones ---

func _type() -> CType:
	if _token.text in UNSUPPORTED:
		_fail("este compilador no admite %s." % _token.text)
		return CType.int_type
	if not _at_type():
		if _token.kind == CLexer.Kind.WORD and _scopes.size() == 1:
			_fail("no se conoce el tipo \"%s\"." % _token.text)
		else:
			_fail("se esperaba un tipo como int y hay %s." % _token.text)
		return CType.int_type
	var words: PackedStringArray = []
	while _at_type():
		words.append(_token.text)
		_advance()
	if words.has("void"): return CType.void_type
	if words.has("double"): return CType.double_type
	if words.has("float"): return CType.float_type
	if words.has("char"): return CType.char_type
	if words.has("long"): return CType.long_type
	return CType.unsigned_type if words.has("unsigned") else CType.int_type


func _at_type() -> bool:
	return _token.kind == CLexer.Kind.WORD and _token.text in TYPE_WORDS


func _stars(type: CType) -> CType:
	while _accept("*"):
		type = CType.pointer_to(type)
	return type


func _name() -> String:
	var name := _token.text
	if _token.kind != CLexer.Kind.WORD or name in TYPE_WORDS or name in KEYWORDS:
		_fail("se esperaba un nombre y hay %s." % name)
	else:
		_advance()
	return name


## Variables locales: `int a = 1, *p, v[5];`
func _declaration() -> void:
	var base := _type()
	while not error:
		var type := _stars(base)
		_declare(type, _name())
		if not _accept(","):
			break
	_expect(";")


## Lo que sigue al nombre de una variable: dimensiones y valor inicial.
func _declare(type: CType, name: String) -> void:
	if type.kind == CType.Kind.VOID:
		_fail("una variable no puede ser void.")
		return
	if _accept("["):
		_declare_array(type, name)
		return
	var variable := _add_variable(type, name)
	if _accept("="):
		_push_address(variable)
		_convert(_load(_assignment()), type, "%s es de tipo" % name)
		_emit(_machine.store)
		_emit(_machine.drop)


func _declare_array(element: CType, name: String) -> void:
	var length := 0
	if not _accept("]"):
		var start := _here()
		var size := _load(_assignment())
		_expect("]")
		if size.type.is_decimal() or not size.type.is_number():
			_fail("el tamaño de un arreglo debe ser un entero.")
		if error:
			return
		if _here() > start + 1:
			_declare_dynamic_array(element, name)
			return
		if _machine.code[start] != _machine.push:
			_declare_dynamic_array(element, name)
			return
		length = _machine.arguments[start]
		_machine.rewind(start)
		if length <= 0:
			_fail("un arreglo no puede tener tamaño %d." % length)
	element = _array_dimensions(element)
	# El tamaño puede salir de los valores iniciales, así que la variable se registra al final.
	var type := CType.array_of(element, length)
	var variable := Variable.new()
	variable.type = type
	variable.is_global = _function == null
	variable.place = _machine.memory.size() if variable.is_global else _used
	if _accept("="):
		if variable.is_global and length == 0:
			type.length = _count_values()
		_push_address(variable)
		var clear := _emit(_machine.clear)
		if variable.is_global:
			_reserve(type)
		_array_values(variable, type, 0)
		_machine.arguments[clear] = type.cells()
	elif length == 0:
		_fail("falta el tamaño del arreglo %s." % name)
	elif variable.is_global:
		_reserve(type)
	if not error:
		_register(variable, name)


## `int v[n]`: el espacio se pide al ejecutar y la variable guarda dónde quedó.
func _declare_dynamic_array(element: CType, name: String) -> void:
	if not _function:
		_fail("fuera de las funciones, el tamaño de un arreglo debe ser un número.")
	if _is("[") or _is("="):
		_fail("un arreglo de tamaño variable solo puede tener una dimensión y no lleva valores iniciales.")
	_emit(_machine.allocate, element.cells())
	var variable := _add_variable(CType.pointer_to(element), name)
	_push_address(variable)
	_emit(_machine.swap)
	_emit(_machine.store)
	_emit(_machine.drop)


## Las dimensiones que siguen a la primera: en `int m[3][4]`, el [4].
func _array_dimensions(element: CType) -> CType:
	if not _accept("["):
		return element
	var size: Variant = _token.value
	if _token.kind != CLexer.Kind.NUMBER or not size is int or size <= 0:
		_fail("el tamaño de un arreglo debe ser un número.")
		return element
	_advance()
	_expect("]")
	return CType.array_of(_array_dimensions(element), size)


## Valores de un arreglo desde la casilla `offset`. Si `type` no tiene tamaño, lo toma de la cantidad de valores.
func _array_values(variable: Variable, type: CType, offset: int) -> void:
	if _token.kind == CLexer.Kind.TEXT and type.target.kind == CType.Kind.CHAR:
		var text: String = _token.value
		_advance()
		if type.length == 0:
			type.length = text.length() + 1
		if text.length() > type.length:
			_fail("el texto no cabe en el arreglo.")
		for i in text.length():
			_store_element(variable, offset + i, text.unicode_at(i))
		return
	_expect("{")
	var count := 0
	while not error and not _is("}"):
		if type.length > 0 and count >= type.length:
			_fail("hay más valores que espacios en el arreglo.")
			return
		var place := offset + count * type.target.cells()
		if type.target.kind == CType.Kind.ARRAY:
			_array_values(variable, type.target, place)
		else:
			_push_address(variable, place)
			_convert(_load(_assignment()), type.target, "el arreglo guarda")
			_emit(_machine.store)
			_emit(_machine.drop)
		count += 1
		if not _accept(","):
			break
	_expect("}")
	if type.length == 0:
		type.length = count


func _store_element(variable: Variable, place: int, value: int) -> void:
	_push_address(variable, place)
	_emit(_machine.push, value)
	_emit(_machine.store)
	_emit(_machine.drop)


## Cuántos valores hay en las llaves que siguen, sin compilarlos.
func _count_values() -> int:
	if _token.kind == CLexer.Kind.TEXT:
		return (_token.value as String).length() + 1
	var depth := 0
	var count := 1
	for i in range(_position, _tokens.size()):
		var text := _tokens[i].text if _tokens[i].kind == CLexer.Kind.SYMBOL else ""
		if text in ["{", "(", "["]:
			depth += 1
		elif text in ["}", ")", "]"]:
			depth -= 1
			if depth == 0:
				return count
		elif text == "," and depth == 1 and _tokens[i + 1].text != "}":
			count += 1
	return count


func _add_variable(type: CType, name: String) -> Variable:
	var variable := Variable.new()
	variable.type = type
	variable.is_global = _function == null
	variable.place = _machine.memory.size() if variable.is_global else _used
	if variable.is_global:
		_reserve(type)
	_register(variable, name)
	return variable


func _register(variable: Variable, name: String) -> void:
	if _scopes.back().has(name):
		_fail("%s ya está declarada." % name)
	_scopes.back()[name] = variable
	if not variable.is_global:
		_used += variable.type.cells()
		_function.size = maxi(_function.size, _used)


## Espacio de una variable global, que empieza en cero.
func _reserve(type: CType) -> void:
	for i in type.cells():
		_machine.memory.append(0)


func _push_address(variable: Variable, offset := 0) -> void:
	_emit(_machine.push if variable.is_global else _machine.push_local, variable.place + offset)


# --- Instrucciones ---

func _block() -> void:
	var used := _used
	_scopes.append({})
	_expect("{")
	while not error and not _is("}"):
		if _token.kind == CLexer.Kind.END:
			_fail("falta cerrar una llave }.")
			return
		_statement()
	_expect("}")
	_scopes.pop_back()
	_used = used


func _statement() -> void:
	match _token.text if _token.kind != CLexer.Kind.TEXT else "":
		"{": _block()
		"if": _if()
		"while": _while()
		"do": _do_while()
		"for": _for()
		"switch": _switch()
		"return": _return()
		"break", "continue": _leave_loop()
		"else": _fail("este else no tiene un if. ¿Sobra un ; o faltan llaves?")
		_:
			if _accept(";"):
				return
			if _at_type() or _token.text in UNSUPPORTED:
				_declaration()
			else:
				_expression_statement()
				_expect(";")


func _if() -> void:
	_advance()
	var skip := _condition()
	_statement()
	if not _accept("else"):
		_land(skip)
		return
	var end := _emit(_machine.jump)
	_land(skip)
	_statement()
	_land(end)


func _while() -> void:
	_advance()
	var start := _here()
	var exit := _condition()
	_loop_body(start)
	_emit(_machine.jump, start)
	_land(exit)
	_close_breaks()


func _do_while() -> void:
	_advance()
	var start := _here()
	_breaks.append(PackedInt32Array())
	_continues.append(PackedInt32Array())
	_statement()
	for place in _continues.pop_back():
		_land(place)
	if not _is("while"):
		_fail("a este do le falta su while.")
	_advance()
	var exit := _condition()
	_expect(";")
	_emit(_machine.jump, start)
	_land(exit)
	_close_breaks()


func _for() -> void:
	var used := _used
	_scopes.append({})
	_advance()
	_expect("(")
	if _at_type():
		_declaration()
	elif not _accept(";"):
		_expression_statement()
		_expect(";")
	var check := _here()
	if _is(";"):
		_emit(_machine.push, 1)
	else:
		_load(_expression())
	_expect(";")
	var exit := _emit(_machine.jump_if_zero)
	var body := _emit(_machine.jump)
	var step := _here()
	if not _is(")"):
		_expression_statement()
	_expect(")")
	_emit(_machine.jump, check)
	_land(body)
	_loop_body(step)
	_emit(_machine.jump, step)
	_land(exit)
	_close_breaks()
	_scopes.pop_back()
	_used = used


## Cuerpo de un ciclo; `continue` salta a `next_turn`.
func _loop_body(next_turn: int) -> void:
	_breaks.append(PackedInt32Array())
	_continues.append(PackedInt32Array())
	_statement()
	for place in _continues.pop_back():
		_machine.arguments[place] = next_turn


func _close_breaks() -> void:
	for place in _breaks.pop_back():
		_land(place)


## El cuerpo se escribe de corrido y al final van las comparaciones que saltan a cada caso.
func _switch() -> void:
	_advance()
	_expect("(")
	var used := _used
	_scopes.append({})
	var subject := _add_variable(CType.long_type, "(switch)")
	_push_address(subject)
	_convert(_load(_expression()), CType.long_type, "switch compara")
	_emit(_machine.store)
	_emit(_machine.drop)
	_expect(")")
	var choose := _emit(_machine.jump)
	var cases: Dictionary[int, int] = {}
	var default := -1
	_breaks.append(PackedInt32Array())
	_expect("{")
	while not error and not _is("}"):
		if _accept("case"):
			cases[_case_value()] = _here()
			_expect(":")
		elif _accept("default"):
			default = _here()
			_expect(":")
		elif _token.kind == CLexer.Kind.END:
			_fail("falta cerrar una llave }.")
		else:
			_statement()
	_expect("}")
	_breaks[-1].append(_emit(_machine.jump))
	_land(choose)
	for value in cases:
		_push_address(subject)
		_emit(_machine.load_value)
		_emit(_machine.push, value)
		_emit(_machine.different)
		_emit(_machine.jump_if_zero, cases[value])
	if default >= 0:
		_emit(_machine.jump, default)
	_close_breaks()
	_scopes.pop_back()
	_used = used


func _case_value() -> int:
	var factor := -1 if _accept("-") else 1
	if _token.kind != CLexer.Kind.NUMBER or not _token.value is int:
		_fail("case necesita un entero.")
		return 0
	var value: int = _token.value * factor
	_advance()
	return value


func _return() -> void:
	_advance()
	if _function.result.kind == CType.Kind.VOID:
		if not _is(";"):
			_fail("%s es void: su return no lleva valor." % _function.name)
	elif _is(";"):
		_fail("a este return le falta el valor.")
	else:
		_convert(_load(_expression()), _function.result, "%s devuelve" % _function.name)
	_expect(";")
	_emit(_machine.return_from)


func _leave_loop() -> void:
	var pending := _breaks if _token.text == "break" else _continues
	if pending.is_empty():
		_fail("%s solo sirve dentro de un ciclo." % _token.text)
		return
	_advance()
	pending[-1].append(_emit(_machine.jump))
	_expect(";")


## Condición entre paréntesis. Devuelve el salto que se toma si es falsa.
func _condition() -> int:
	_expect("(")
	_load(_expression())
	_expect(")")
	return _emit(_machine.jump_if_zero)


func _expression_statement() -> void:
	if _expression().type.kind != CType.Kind.VOID:
		_emit(_machine.drop)


# --- Expresiones ---

func _expression() -> Value:
	var value := _assignment()
	while _accept(","):
		if value.type.kind != CType.Kind.VOID:
			_emit(_machine.drop)
		value = _assignment()
	return value


func _assignment() -> Value:
	var left := _ternary()
	var symbol := _token.text if _token.kind == CLexer.Kind.SYMBOL else ""
	if symbol != "=" and symbol not in ASSIGNMENTS:
		return left
	if not left.is_address or left.type.kind == CType.Kind.ARRAY:
		_fail("a la izquierda de %s debe ir una variable." % symbol)
		return left
	_advance()
	var value: Value
	if symbol == "=":
		value = _load(_assignment())
	else:
		_emit(_machine.duplicate_top)
		var current := _load(left)
		value = _operate(symbol.trim_suffix("="), current, _load(_assignment()))
	_convert(value, left.type, "la variable es de tipo")
	_emit(_machine.store)
	return Value.new(left.type)


func _ternary() -> Value:
	var condition := _binary(0)
	if not _is("?"):
		return condition
	_load(condition)
	_advance()
	var skip := _emit(_machine.jump_if_zero)
	var first := _load(_expression())
	var adapt := _emit(_machine.nothing)
	var end := _emit(_machine.jump)
	_expect(":")
	_land(skip)
	var second := _load(_ternary())
	if first.type.is_number() and second.type.is_number():
		# El primer valor ya se escribió: se completa su conversión ahora que se conocen ambos tipos.
		var type := _common(first.type, second.type)
		_machine.code[adapt] = _machine.convert
		_machine.arguments[adapt] = type
		_emit(_machine.convert, type)
		first = Value.new(type)
	_land(end)
	return first


func _binary(level: int) -> Value:
	if level == LEVELS.size():
		return _unary()
	var left := _binary(level + 1)
	while not error and _token.kind == CLexer.Kind.SYMBOL and _token.text in LEVELS[level]:
		var symbol := _token.text
		_advance()
		left = _load(left)
		if symbol in ["&&", "||"]:
			var decided := _emit(_machine.decide_and if symbol == "&&" else _machine.decide_or)
			_load(_binary(level + 1))
			_emit(_machine.is_true)
			_land(decided)
			left = Value.new(CType.int_type)
		else:
			left = _operate(symbol, left, _load(_binary(level + 1)))
	return left


## Los dos valores ya están en la pila.
func _operate(symbol: String, left: Value, right: Value) -> Value:
	if left.type.is_pointer() or right.type.is_pointer():
		return _operate_pointers(symbol, left, right)
	var type := _common(left.type, right.type)
	if symbol in ONLY_INTEGERS and type.is_decimal():
		_fail("%s solo funciona con enteros." % symbol)
	_emit(_operations[symbol], type)
	return Value.new(CType.int_type if symbol in COMPARISONS else type)


func _operate_pointers(symbol: String, left: Value, right: Value) -> Value:
	var both := left.type.is_pointer() and right.type.is_pointer()
	if symbol in COMPARISONS and (both or left.is_null or right.is_null):
		_emit(_operations[symbol], CType.int_type)
		return Value.new(CType.int_type)
	if symbol == "-" and both:
		_emit(_machine.distance, left.type.target.cells())
		return Value.new(CType.long_type)
	if symbol in ["+", "-"] and left.type.is_pointer() and not right.type.is_decimal():
		_emit(_machine.index, Vector2i(left.type.target.cells() * (1 if symbol == "+" else -1), 0))
		return Value.new(left.type)
	if symbol == "+" and right.type.is_pointer() and not left.type.is_decimal():
		_emit(_machine.swap)
		_emit(_machine.index, Vector2i(right.type.target.cells(), 0))
		return Value.new(right.type)
	_fail("no se puede usar %s con un puntero. ¿Falta un * para leer su valor?" % symbol)
	return left


static func _common(a: CType, b: CType) -> CType:
	var kind := maxi(maxi(a.kind, b.kind), CType.Kind.INT)
	return [CType.int_type, CType.unsigned_type, CType.long_type, CType.float_type, CType.double_type][mini(kind, CType.Kind.DOUBLE) - CType.Kind.INT]


func _unary() -> Value:
	if _token.kind != CLexer.Kind.SYMBOL:
		return _sizeof() if _is("sizeof") else _postfix()
	var symbol := _token.text
	match symbol:
		"(":
			_advance()
			if _at_type():
				return _cast()
			_position -= 1
			_token = _tokens[_position]
			return _postfix()
		"-", "+", "~":
			_advance()
			var value := _load(_unary())
			if not value.type.is_number():
				_fail("%s necesita un número." % symbol)
			var type := _common(value.type, CType.int_type)
			if symbol != "+":
				_negate(type) if symbol == "-" else _emit(_machine.complement, type)
			return Value.new(type)
		"!":
			_advance()
			_load(_unary())
			_emit(_machine.is_zero)
			return Value.new(CType.int_type)
		"&":
			_advance()
			var value := _unary()
			if not value.is_address:
				_fail("& necesita una variable.")
			return Value.new(CType.pointer_to(value.type))
		"*":
			_advance()
			var value := _load(_unary())
			if not value.type.is_pointer():
				_fail("* necesita un puntero.")
				return value
			return Value.new(value.type.target, true)
		"++", "--":
			_advance()
			return _increment(_unary(), symbol, false)
	return _postfix()


## Un número negativo queda como una sola instrucción.
func _negate(type: CType) -> void:
	if _machine.code[-1] == _machine.push:
		_machine.arguments[-1] = -_machine.arguments[-1]
	else:
		_emit(_machine.negate, type)


func _cast() -> Value:
	var type := _stars(_type())
	_expect(")")
	var value := _load(_unary())
	if type.is_number() and value.type.is_number():
		_emit(_machine.convert, type)
	elif type.kind == CType.Kind.VOID:
		_emit(_machine.drop)
	elif not (type.is_pointer() and value.type.is_pointer()):
		_fail("no se puede convertir %s en %s." % [value.type.describe(), type.describe()])
	return Value.new(type)


func _sizeof() -> Value:
	_advance()
	var type: CType
	var start := _here()
	if _is("(") and _tokens[_position + 1].text in TYPE_WORDS:
		_advance()
		type = _stars(_type())
		_expect(")")
	else:
		type = _unary().type
	_machine.rewind(start)
	_emit(_machine.push, type.bytes())
	return Value.new(CType.long_type)


func _postfix() -> Value:
	var value := _primary()
	while not error:
		if _accept("["):
			var length := value.type.length if value.type.kind == CType.Kind.ARRAY else 0
			var base := _load(value)
			if not base.type.is_pointer():
				_fail("[ ] solo sirve con arreglos y punteros.")
				return value
			var position := _load(_expression())
			if position.type.is_decimal() or not position.type.is_number():
				_fail("el índice de un arreglo debe ser un entero.")
			_expect("]")
			_emit(_machine.index, Vector2i(base.type.target.cells(), length))
			value = Value.new(base.type.target, true)
		elif _is("++") or _is("--"):
			var symbol := _token.text
			_advance()
			value = _increment(value, symbol, true)
		else:
			break
	return value


func _increment(value: Value, symbol: String, after_use: bool) -> Value:
	if not value.is_address or value.type.kind == CType.Kind.ARRAY:
		_fail("%s necesita una variable." % symbol)
		return value
	var amount := value.type.target.cells() if value.type.is_pointer() else 1
	_emit(_machine.increment, { "type": value.type, "amount": amount if symbol == "++" else -amount, "after_use": after_use })
	return Value.new(value.type)


func _primary() -> Value:
	var token := _token
	_advance()
	match token.kind:
		CLexer.Kind.NUMBER:
			_emit(_machine.push, token.value)
			var is_letter := token.text.begins_with("'")
			var type := CType.double_type if token.value is float else CType.int_type
			if token.value is int and (absi(token.value) > 0xFFFFFFFF or token.text.to_lower().ends_with("l")):
				type = CType.long_type
			var value := Value.new(type)
			value.is_null = not is_letter and token.value is int and token.value == 0
			return value
		CLexer.Kind.TEXT:
			return _text(token.value)
		CLexer.Kind.WORD:
			if _is("(") and token.text not in KEYWORDS:
				return _call(token)
			for i in range(_scopes.size() - 1, -1, -1):
				if _scopes[i].has(token.text):
					var variable: Variable = _scopes[i][token.text]
					_push_address(variable)
					return Value.new(variable.type, true)
			_fail_at(token.line, "falta algo antes de %s." % token.text if token.text in KEYWORDS else "\"%s\" no está declarada." % token.text)
		CLexer.Kind.SYMBOL when token.text == "(":
			var value := _expression()
			_expect(")")
			return value
		_:
			_fail_at(token.line, "no se esperaba %s aquí. Revisa también la línea anterior." % token.text)
	return Value.new(CType.int_type)


## Los textos viven en la memoria global, terminados en 0.
func _text(text: String) -> Value:
	while _token.kind == CLexer.Kind.TEXT:
		text += _token.value
		_advance()
	_emit(_machine.push, _machine.memory.size())
	for i in text.length():
		_machine.memory.append(text.unicode_at(i))
	_machine.memory.append(0)
	return Value.new(CType.pointer_to(CType.char_type))


func _call(name: CLexer.Token) -> Value:
	var entry := CLibrary.find(name.text)
	var function: CMachine.Function = _functions.get(name.text)
	if not entry and not function:
		_fail_at(name.line, "\"%s\" no está declarada. ¿Está bien escrita y antes de donde se usa?" % name.text)
		return Value.new(CType.int_type)
	if entry and entry.header not in _headers:
		_fail_at(name.line, "para usar %s falta #include <%s>." % [name.text, entry.header])
	var parameters := entry.parameters if entry else function.parameters
	var types: Array[CType] = []
	_expect("(")
	while not error and not _is(")"):
		var value := _load(_assignment())
		if types.size() < parameters.size():
			_convert(value, parameters[types.size()], "%s espera" % name.text)
			types.append(parameters[types.size()])
		else:
			if value.type.kind == CType.Kind.FLOAT:
				value.type = CType.double_type
			types.append(value.type)
		if not _accept(","):
			break
	_expect(")")
	if types.size() < parameters.size() or (types.size() > parameters.size() and not (entry and entry.variadic)):
		_fail_at(name.line, "%s recibe %d valores y aquí hay %d." % [name.text, parameters.size(), types.size()])
	if function:
		_emit(_machine.call_function, function)
		return Value.new(function.result)
	var library_call := CMachine.LibraryCall.new()
	library_call.function = entry.run
	library_call.types = types
	library_call.returns = true
	_emit(_machine.call_library, library_call)
	return Value.new(entry.result)


## Deja en la pila el contenido del valor. Un arreglo se convierte en puntero a su primer elemento.
func _load(value: Value) -> Value:
	if value.type.kind == CType.Kind.VOID:
		_fail("se usa el resultado de una función void, que no devuelve nada.")
	if not value.is_address:
		return value
	if value.type.kind == CType.Kind.ARRAY:
		return Value.new(CType.pointer_to(value.type.target))
	_emit(_machine.load_value)
	return Value.new(value.type)


## Adapta el valor de la pila al tipo de donde se va a guardar. `context` inicia el mensaje de error.
func _convert(value: Value, type: CType, context: String) -> void:
	if value.type.is_number() and type.is_number():
		if value.type.kind != type.kind:
			_emit(_machine.convert, type)
		return
	if type.is_pointer() and value.is_null:
		return
	if type.is_pointer() and value.type.is_pointer():
		var kinds := [type.target.kind, value.type.target.kind]
		if kinds[0] == kinds[1] or CType.Kind.VOID in kinds:
			return
	var hint := " ¿Falta un &?" if type.is_pointer() and value.type.is_number() else " ¿Falta un *?" if type.is_number() and value.type.is_pointer() else ""
	_fail("%s %s y recibe %s.%s" % [context, type.describe(), value.type.describe(), hint])


# --- Ayudas ---

func _emit(instruction: Callable, argument: Variant = null) -> int:
	return _machine.emit(instruction, argument, _tokens[maxi(_position - 1, 0)].line)


func _here() -> int:
	return _machine.code.size()


## Hace que un salto pendiente llegue a la próxima instrucción.
func _land(jump: int) -> void:
	_machine.arguments[jump] = _here()


func _advance() -> void:
	if _token.kind != CLexer.Kind.END:
		_position += 1
		_token = _tokens[_position]


func _is(text: String) -> bool:
	return _token.text == text and _token.kind in [CLexer.Kind.SYMBOL, CLexer.Kind.WORD]


func _accept(text: String) -> bool:
	if not _is(text):
		return false
	_advance()
	return true


func _expect(text: String) -> void:
	if not _accept(text):
		# Lo que falta suele ir al final de lo último que se leyó.
		_fail_at(_tokens[maxi(_position - 1, 0)].line, "falta %s antes de %s." % [text, _token.text])


func _fail(message: String) -> void:
	_fail_at(_token.line, message)


## Solo cuenta el primer error; saltar al final termina la lectura.
func _fail_at(line: int, message: String) -> void:
	if error:
		return
	error = "Línea %d: %s" % [line, message]
	_position = _tokens.size() - 1
	_token = _tokens[_position]
