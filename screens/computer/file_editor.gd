class_name FileEditor extends VBoxContainer
## Editor de texto. Los archivos .c se pueden ejecutar, probar si son tareas y armar con bloques,
## que son líneas ya escritas para quien juega con control o sin teclado.

signal page_requested(url: String)

const INDENT := "  "
const KEYWORDS: PackedStringArray = ["int", "float", "double", "char", "void", "long", "unsigned", "const", "return", "if", "else", "for", "while", "do", "switch", "case", "default", "break", "continue", "sizeof"]
const KEYWORD_COLOR := Color("1b46ab")
const TEXT_COLOR := Color("a3421c")
const COMMENT_COLOR := Color("2f7d3a")
const NUMBER_COLOR := Color("8a2f8f")
const SYMBOL_COLOR := Color("10151f")
const OUTPUT_COLOR := Color("d7e3d7")
const GOOD_COLOR := Color("8dffb0")
const BAD_COLOR := Color("ffb09f")
## Bloques de los programas que no son una tarea.
const COMMON_BLOCKS: PackedStringArray = ["int n;", "scanf(\"%d\", &n);", "for (int i = 0; i < n; i++) {", "while (n > 0) {", "if (n % 2 == 0) {", "}", "else {", "n = n - 1;", "printf(\"%d\\n\", n);", "printf(\"Hola\\n\");"]

var _path := ""
## null si el archivo no es una tarea.
var _task: Task

@onready var _code: CodeEdit = %Code
@onready var _input: LineEdit = %Input
@onready var _output: Label = %Output
@onready var _tools: Control = %Tools
@onready var _blocks: Control = %Blocks


func open(path: String) -> void:
	_path = path
	_code.text = ComputerFiles.read(path)
	_code.clear_undo_history()
	_code.text_changed.connect(_save)
	var is_program := path.ends_with(".c")
	_tools.visible = is_program
	(%OutputPanel as Control).visible = is_program
	(%SavedNote as Control).visible = not is_program
	if not is_program:
		return
	for task in Task.all():
		if task.file == path:
			_task = task
	(%Test as Button).visible = _task != null
	(%Theory as Button).visible = _task != null
	if _task:
		_input.text = _task.tests[0].input.replace("\n", " ")
		(%Theory as Button).pressed.connect(func() -> void: page_requested.emit(_task.theory))
	(%Run as Button).pressed.connect(_run)
	(%Test as Button).pressed.connect(_test)
	(%BlocksToggle as Button).toggled.connect(_show_blocks)
	(%Up as Button).pressed.connect(_select_line.bind(-1))
	(%Down as Button).pressed.connect(_select_line.bind(1))
	(%MoveUp as Button).pressed.connect(_move_line.bind(-1))
	(%MoveDown as Button).pressed.connect(_move_line.bind(1))
	(%Erase as Button).pressed.connect(_erase_line)
	_code.syntax_highlighter = _highlighter()
	_fill_blocks()


func _save() -> void:
	Progress.set_file(_path, _code.text)


# --- Ejecución ---

func _run() -> void:
	_show_output("Compilando...")
	var result: CProgram.Result = (await _execute([_input.text]))[0]
	var ending := result.error if result.error else "[El programa terminó]"
	_show_output((result.output + "\n" + ending).strip_edges(true, false), BAD_COLOR if result.error else OUTPUT_COLOR)


func _test() -> void:
	var tested := _code.text
	_show_output("Probando los ejemplos...")
	var results := await _execute(PackedStringArray(_task.tests.map(func(case: TaskCase) -> String: return case.input)))
	for i in results.size():
		var case := _task.tests[i]
		var result := results[i]
		if not result.error and Grading.compare_output(result.output, case.output, case.input) != Grading.Verdict.WRONG:
			continue
		var received := result.error if result.error else result.output if result.output else "(nada)"
		_show_output("Ejemplo %d de %d\nEntrada: %s\nSe esperaba:\n%s\nSe obtuvo:\n%s" % [i + 1, _task.tests.size(), case.input if case.input else "(ninguna)", case.output, received], BAD_COLOR)
		return
	if _task.id() == LastSheet.TASK and Progress.episode.step == "debug":
		if tested != _code.text or results.size() != _task.tests.size():
			_show_output("Cambió el programa. Volvé a probarlo.", BAD_COLOR)
			return
		_save()
		Progress.tested_average(tested)
		_show_output("¡Listo! Imprimí 2_promedio.c en el 101 o el 103.", GOOD_COLOR)
		return
	_show_output("Cumple con los ejemplos. Imprímela y entrégasela a la profesora en el Laboratorio 101.", GOOD_COLOR)


## Mientras el programa corre, los botones esperan.
func _execute(inputs: PackedStringArray) -> Array[CProgram.Result]:
	var buttons: Array[Button] = [%Run, %Test]
	for button in buttons:
		button.disabled = true
	var results := await CProgram.run_in_background(_code.text, inputs)
	for button in buttons:
		button.disabled = false
	return results


func _show_output(text: String, color := OUTPUT_COLOR) -> void:
	_output.text = text
	_output.add_theme_color_override("font_color", color)


# --- Bloques ---

func _fill_blocks() -> void:
	for block in _task.blocks if _task else COMMON_BLOCKS:
		var button := Button.new()
		button.text = block
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_insert_block.bind(block))
		%BlockList.add_child(button)


## Empieza en el comentario que señala dónde escribir o, si no hay, al inicio de main.
func _show_blocks(shown: bool) -> void:
	_blocks.visible = shown
	if not shown:
		return
	(%BlockList.get_child(0) as Button).grab_focus()
	for mark: String in ["//", "int main"]:
		for i in _code.get_line_count():
			if _code.get_line(i).strip_edges().begins_with(mark):
				_code.set_caret_line(i)
				_code.center_viewport_to_caret()
				return


## Agrega el bloque debajo de la línea marcada.
func _insert_block(block: String) -> void:
	var line := _code.get_caret_line()
	var lines := _code.text.split("\n")
	lines.insert(line + 1, block)
	_replace_lines(lines, line + 1)


func _erase_line() -> void:
	var lines := _code.text.split("\n")
	lines.remove_at(_code.get_caret_line())
	_replace_lines(lines, mini(_code.get_caret_line(), lines.size() - 1))


func _move_line(step: int) -> void:
	var from := _code.get_caret_line()
	var lines := _code.text.split("\n")
	if from + step < 0 or from + step >= lines.size():
		return
	var line := lines[from]
	lines[from] = lines[from + step]
	lines[from + step] = line
	_replace_lines(lines, from + step)


func _select_line(step: int) -> void:
	_code.set_caret_line(clampi(_code.get_caret_line() + step, 0, _code.get_line_count() - 1))
	_code.center_viewport_to_caret()


func _replace_lines(lines: PackedStringArray, selected: int) -> void:
	_code.text = "\n".join(indent(lines))
	_code.set_caret_line(selected)
	_code.center_viewport_to_caret()
	_save()


## Acomoda la sangría de cada línea según las llaves abiertas.
static func indent(lines: PackedStringArray) -> PackedStringArray:
	var result: PackedStringArray = []
	var depth := 0
	var in_comment := false
	for line in lines:
		var content := line.strip_edges()
		if in_comment or content.begins_with("/*"):
			in_comment = not content.contains("*/")
			result.append(line)
			continue
		var closing := 1 if content.begins_with("}") else 0
		result.append(INDENT.repeat(maxi(depth - closing, 0)) + content if content else "")
		depth = maxi(depth + content.count("{") - content.count("}"), 0)
	return result


static func _highlighter() -> CodeHighlighter:
	var colors := CodeHighlighter.new()
	colors.number_color = NUMBER_COLOR
	colors.symbol_color = SYMBOL_COLOR
	colors.function_color = SYMBOL_COLOR
	colors.member_variable_color = SYMBOL_COLOR
	for word in KEYWORDS:
		colors.add_keyword_color(word, KEYWORD_COLOR)
	colors.add_color_region("\"", "\"", TEXT_COLOR)
	colors.add_color_region("//", "", COMMENT_COLOR, true)
	colors.add_color_region("/*", "*/", COMMENT_COLOR)
	colors.add_color_region("#", "", NUMBER_COLOR, true)
	return colors
