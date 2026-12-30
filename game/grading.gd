class_name Grading
## La nota de una tarea: 60 puntos por la salida, 30 por la implementación y 10 por la impresión.

const OUTPUT_POINTS := 60
const IMPLEMENTATION_POINTS := 30
const PRESENTATION_POINTS := 10
## Crédito de una salida con los datos correctos pero con texto o decimales de más.
const FORMAT_CREDIT := 0.85

enum Verdict { RIGHT, FORMAT, WRONG }


class CaseReview:
	var input: String
	var expected: String
	var received: String
	var verdict: Verdict


class Review:
	var title: String
	var grade: int
	var output: int
	var implementation: int
	var presentation: int
	var cases: Array[CaseReview] = []
	## Lo que se buscaba en el código y si estaba.
	var skills: Dictionary[String, bool] = {}
	var comment: String


## Lo que la profesora busca en el código, sin exigir una forma concreta de escribirlo.
## Cada una: descripción, patrón y cuántas veces debe aparecer.
const SKILLS: Dictionary[String, Array] = {
	"prints": ["Muestra el resultado con printf", r"\bprintf\s*\(", 1],
	"reads": ["Lee los datos con scanf", r"\bscanf\s*\(", 1],
	"decimals": ["Divide con decimales", r"\d\.\d|\(\s*(float|double)\s*\)|\b(float|double)\s+\w+", 1],
	"loops": ["Usa un ciclo", LOOP, 1],
	"decides": ["Decide con if", r"\bif\s*\(|\?[^:]+:", 1],
	"modulo": ["Comprueba divisores con %", r"[\w)\]]\s*%\s*[\w(]", 1],
	"recursion": ["La función se llama a sí misma", "", 1],
	"pointers": ["Cambia los valores a través de punteros", r"(?m)(?:^|[;{}])\s*\*\s*\w+\s*=[^=]", 2],
	"sorts": ["Compara elementos y recorre el arreglo varias veces", r"\]\s*[<>]|[<>]=?\s*\w+\s*\[", 1],
}
const LOOP := r"\b(for|while)\b"
const LOOPS_TO_SORT := 3
const COMMENTS := r"(?m)/\*[\s\S]*?\*/|//.*$"
const TEXTS := r'"(?:\\.|[^"\\\n])*"'
const FUNCTION := r"\b(\w+)\s*\([^;{}()]*\)\s*\{"
const TOKEN := r"-?\d+(?:\.\d+)?|[a-z]+"
const ACCENTS: Dictionary[String, String] = { "á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u", "ü": "u", "ñ": "n" }


## Prueba el programa con todos los casos y lo califica. `quality` es la de la impresión, de 0 a 100.
static func grade(task: Task, code: String, quality: int) -> Review:
	var review := Review.new()
	review.title = task.title
	var cases: Array[TaskCase] = task.tests + task.review
	var results := CProgram.run_all(code, cases.map(func(case: TaskCase) -> String: return case.input))
	var credit := 0.0
	for i in cases.size():
		var case := _review_case(cases[i], results[i] if i < results.size() else null)
		review.cases.append(case)
		credit += [1.0, FORMAT_CREDIT, 0.0][case.verdict]
	var passed := credit / cases.size()

	var source := _replace(_replace(code, COMMENTS, " "), TEXTS, '""')
	var shown := 0
	for skill in task.skills:
		var met := _shows(skill, source)
		review.skills[SKILLS[skill][0]] = met
		shown += int(met)

	review.output = roundi(OUTPUT_POINTS * passed)
	# Un buen planteamiento que no llega a funcionar solo vale la mitad.
	review.implementation = roundi(IMPLEMENTATION_POINTS * float(shown) / task.skills.size() * (1.0 if passed > 0 else 0.5))
	review.presentation = roundi(PRESENTATION_POINTS * quality / 100.0)
	review.grade = review.output + review.implementation + review.presentation
	review.comment = _comment(review, results[-1].error)
	return review


## Ignora espacios, saltos, mayúsculas, tildes y signos; el texto añadido resta un poco.
static func compare_output(received: String, expected: String, input: String) -> Verdict:
	var got := _tokens(received)
	var wanted := _tokens(expected)
	var given := _tokens(input)
	if got == wanted:
		return Verdict.RIGHT
	var found := 0
	for token in got:
		if found < wanted.size() and _same(token, wanted[found]):
			found += 1
		# Un "no" o un número ajeno a la entrada cambian la respuesta: no son adorno.
		elif token == "no" or (token.is_valid_float() and token not in given):
			return Verdict.WRONG
	return Verdict.FORMAT if found == wanted.size() and found > 0 else Verdict.WRONG


static func _review_case(case: TaskCase, result: CProgram.Result) -> CaseReview:
	var review := CaseReview.new()
	review.input = case.input
	review.expected = case.output
	review.verdict = Verdict.WRONG
	if not result:
		review.received = "No se llegó a ejecutar"
	elif result.error:
		review.received = result.error
	else:
		review.received = result.output.strip_edges() if result.output.strip_edges() else "(nada)"
		review.verdict = compare_output(result.output, case.output, case.input)
	return review


static func _shows(skill: String, source: String) -> bool:
	if skill == "recursion":
		return _has_recursion(source)
	if skill == "sorts" and _count(source, LOOP) < LOOPS_TO_SORT:
		return false
	return _count(source, SKILLS[skill][1]) >= SKILLS[skill][2]


## Busca una función que se nombre a sí misma antes de la llave que la cierra.
static func _has_recursion(source: String) -> bool:
	for found in RegEx.create_from_string(FUNCTION).search_all(source):
		if found.get_string(1) in ["if", "for", "while", "switch"]:
			continue
		var depth := 1
		var end := found.get_end()
		while end < source.length() and depth > 0:
			depth += 1 if source[end] == "{" else -1 if source[end] == "}" else 0
			end += 1
		if _count(source.substr(found.get_end(), end - found.get_end()), r"\b%s\s*\(" % found.get_string(1)) > 0:
			return true
	return false


static func _comment(review: Review, crash: String) -> String:
	if crash:
		return "No me corrió: %s" % crash
	var missing: Variant = review.skills.find_key(false)
	var wrong := review.cases.filter(func(case: CaseReview) -> bool: return case.verdict == Verdict.WRONG).size()
	if wrong > 0:
		return "Fallan %d de %d casos.%s" % [wrong, review.cases.size(), " Además: \"%s\" es lo que faltó." % missing if missing else " Revisa los que marqué en rojo."]
	if missing:
		return "La salida está bien, pero esperaba otra solución: %s." % (missing as String).to_lower()
	if review.cases.any(func(case: CaseReview) -> bool: return case.verdict == Verdict.FORMAT):
		return "Bien resuelta. Cuida el formato: imprime solo lo que se pide."
	return "Impecable. Así se hace." if review.grade >= 98 else "Muy bien resuelta. La próxima, imprímela mejor."


static func _tokens(text: String) -> PackedStringArray:
	return PackedStringArray(RegEx.create_from_string(TOKEN).search_all(plain(text)).map(func(found: RegExMatch) -> String: return found.get_string()))


static func _same(a: String, b: String) -> bool:
	return a == b or (a.is_valid_float() and b.is_valid_float() and absf(a.to_float() - b.to_float()) <= 0.0051)


## Texto en minúsculas y sin tildes, para comparar.
static func plain(text: String) -> String:
	text = text.to_lower()
	for letter in ACCENTS:
		text = text.replace(letter, ACCENTS[letter])
	return text


static func _count(text: String, pattern: String) -> int:
	return RegEx.create_from_string(pattern).search_all(text).size()


static func _replace(text: String, pattern: String, replacement: String) -> String:
	return RegEx.create_from_string(pattern).sub(text, replacement, true)
