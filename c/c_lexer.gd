class_name CLexer
## Parte un programa de C en palabras, números, textos y signos.

enum Kind { WORD, NUMBER, TEXT, SYMBOL, END }


class Token:
	var kind: Kind
	var text: String
	## Valor de un número (int o float) o contenido de un texto.
	var value: Variant
	var line: int

	func _init(new_kind: Kind, new_text: String, new_line: int, new_value: Variant = null) -> void:
		kind = new_kind
		text = new_text
		line = new_line
		value = new_value


const PATTERN := r"""(?x)
	(?<space> \s+ | //[^\n]* | /\*[\s\S]*?\*/ )
	| (?<directive> \#[^\n]* )
	| (?<number> 0[xX][0-9a-fA-F]+[uUlL]* | (?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?[uUlLfF]* )
	| (?<word> [A-Za-z_]\w* )
	| (?<text> "(?:\\.|[^"\\\n])*" )
	| (?<letter> '(?:\\.|[^'\\\n])' )
	| (?<symbol> <<=|>>=|\+\+|--|&&|\|\||<<|>>|[-+*/%&|^<>=!]=|[-+*/%&|^~!<>=?:;,.(){}\[\]] )
	| (?<other> . )"""
const ESCAPES: Dictionary[String, String] = { "n": "\n", "t": "\t", "r": "\r" }

static var _pattern := RegEx.create_from_string(PATTERN)

var tokens: Array[Token] = []
## Bibliotecas incluidas: "stdio.h"...
var headers: PackedStringArray = []
var error := ""

## Constantes de #define: nombre y palabras que lo reemplazan.
var _constants: Dictionary[String, Array] = {}
var _line := 1


func _init(code: String) -> void:
	for constant: Array in [["NULL", 0], ["EOF", -1], ["true", 1], ["false", 0], ["INT_MAX", 2147483647], ["INT_MIN", -2147483648]]:
		_constants[constant[0]] = [Token.new(Kind.NUMBER, constant[0], 0, constant[1])]
	_read(code, tokens)
	tokens.append(Token.new(Kind.END, "el final", _line))


func _read(code: String, into: Array) -> void:
	for found in _pattern.search_all(code):
		var text := found.get_string()
		match found.names.keys()[0]:
			"directive": _read_directive(text)
			"number": into.append(Token.new(Kind.NUMBER, text, _line, _number(text)))
			"word": _add_word(text, into)
			"text": into.append(Token.new(Kind.TEXT, text, _line, _unescape(text.substr(1, text.length() - 2))))
			"letter": into.append(Token.new(Kind.NUMBER, text, _line, _unescape(text.substr(1, text.length() - 2)).unicode_at(0) if text != "'\\0'" else 0))
			"symbol": into.append(Token.new(Kind.SYMBOL, text, _line))
			"other": _fail("no se entiende %s. ¿Falta cerrar unas comillas?" % text if text in "\"'" else "no se entiende el signo %s." % text)
		_line += text.count("\n")


func _add_word(text: String, into: Array) -> void:
	if not _constants.has(text):
		into.append(Token.new(Kind.WORD, text, _line))
		return
	for token: Token in _constants[text]:
		into.append(Token.new(token.kind, token.text, _line, token.value))


func _read_directive(text: String) -> void:
	var parts := text.substr(1).strip_edges().split(" ", false, 2)
	if parts and parts[0].begins_with("include"):
		headers.append(text.get_slice("include", 1).strip_edges().trim_prefix("<").trim_prefix("\"").get_slice(">", 0).get_slice("\"", 0).strip_edges())
	elif parts.size() == 3 and parts[0] == "define" and not parts[1].contains("("):
		var replacement: Array = []
		_read(parts[2], replacement)
		_constants[parts[1]] = replacement
	else:
		_fail("este compilador solo admite #include y #define de constantes.")


func _fail(message: String) -> void:
	if not error:
		error = "Línea %d: %s" % [_line, message]


static func _number(text: String) -> Variant:
	if text.to_lower().begins_with("0x"):
		return text.hex_to_int()
	return text.to_float() if text.contains(".") or text.to_lower().contains("e") else text.to_int()


static func _unescape(text: String) -> String:
	var result := ""
	var i := 0
	while i < text.length():
		if text[i] == "\\" and i + 1 < text.length():
			i += 1
			result += ESCAPES.get(text[i], text[i])
		else:
			result += text[i]
		i += 1
	return result
