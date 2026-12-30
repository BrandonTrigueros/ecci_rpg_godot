extends PixelScreen
## Hoja corregida por la profesora, con cada caso, lo que buscaba en el código y la nota.

const COMMENT_SECONDS := 3.0
const RIGHT: PackedStringArray = ["......g", ".....gg", "g...gg.", "gg.gg..", ".ggg...", "..g...."]
const FORMAT: PackedStringArray = [".......", ".gg..g.", "g..gg..", ".......", ".......", "......."]
const WRONG: PackedStringArray = ["g....g", ".g..g.", "..gg..", "..gg..", ".g..g.", "g....g"]

var _selected := 0
var _time := 0.0
var _review: Grading.Review

@onready var _portrait: Portrait = $Portrait


func _ready() -> void:
	super()
	_review = Professor.review
	_portrait.person = Game.people.profesora
	_portrait.talking = true
	for i in range(_review.cases.size() - 1, -1, -1):
		if _review.cases[i].verdict == Grading.Verdict.WRONG:
			_selected = i


func paint(step: float) -> void:
	_time += step
	if _time > COMMENT_SECONDS:
		_portrait.talking = false
	fill("#7a5233", 0, 0, WIDTH, HEIGHT)
	for y in range(0, HEIGHT, 18):
		fill("#66432a", 0, y, WIDTH, 1)
	_paint_sheet()

	panel(250, 4, 68, 68, "#3d5871")
	_portrait.scale = Vector2.ONE * _base_scale()
	_portrait.position = _origin() + Vector2(252, 6) * _base_scale()
	var passed := _review.grade >= Progress.PASSING_GRADE
	var color := "#8dffb0" if passed else "#ff9d8f"
	panel(322, 4, 58, 68, "#141d2a")
	centered("NOTA", 351, 12, "#c3cedb")
	begin_group(351, 28, 2)
	centered(str(_review.grade), 0, 0, color)
	end_group()
	centered("Aprobó" if passed else "Repite", 351, 56, color)

	panel(250, 76, 130, 38, "#1d2b3c")
	text("Salida   %d/%d" % [_review.output, Grading.OUTPUT_POINTS], 256, 80)
	text("Código   %d/%d" % [_review.implementation, Grading.IMPLEMENTATION_POINTS], 256, 91)
	text("Papel    %d/%d" % [_review.presentation, Grading.PRESENTATION_POINTS], 256, 102)

	panel(250, 118, 130, 92, "#141d2a")
	paragraph(_review.comment.left(int(_time * 45)), 255, 123, 15, INK, 7 if Professor.payment > 0 else 8)
	if Professor.payment > 0:
		text("Beca +%s" % Game.money(Professor.payment), 255, 198, "#ffdf9a")


func _paint_sheet() -> void:
	fill("#4a301d", 9, 7, 236, 206)
	panel(6, 4, 236, 206, "#f6f1e2")
	text(_review.title, 14, 10, "#23437a")
	fill("#e6a9a0", 12, 20, 224, 1)
	for i in _review.cases.size():
		var y := 24 + i * 11
		var spot := hotspot("Caso %d" % (i + 1), 12, y - 1, 224, 11, func() -> void: _selected = i)
		if i == _selected or spot.hover:
			fill("#dfe6c8" if i == _selected else "#ece6d0", 12, y - 1, 224, 11)
		_paint_mark(_review.cases[i].verdict, 16, y + 1)
		text(("Caso %d: %s" % [i + 1, _one_line(_review.cases[i].input)]).left(25), 30, y, "#2a2f3a")

	var shown := _review.cases[_selected]
	var y := 28.0 + _review.cases.size() * 11
	text(("Esperaba: %s" % _one_line(shown.expected)).left(27), 14, y, "#2f8a4f")
	text(("Imprimió: %s" % _one_line(shown.received)).left(27), 14, y + 10, "#c0392b" if shown.verdict == Grading.Verdict.WRONG else "#2a2f3a")
	y += 24
	fill("#e6a9a0", 12, y - 3, 224, 1)
	for label in _review.skills:
		var met := _review.skills[label]
		_paint_mark(Grading.Verdict.RIGHT if met else Grading.Verdict.WRONG, 16, y + 1)
		y = paragraph(label, 30, y, 25, "#2a2f3a", 2) + 1


func _paint_mark(verdict: Grading.Verdict, x: float, y: float) -> void:
	match verdict:
		Grading.Verdict.RIGHT: sprite(RIGHT, x, y, "#2f8a4f")
		Grading.Verdict.FORMAT: sprite(FORMAT, x, y, "#c07a1e")
		Grading.Verdict.WRONG: sprite(WRONG, x, y, "#c0392b")


static func _one_line(value: String) -> String:
	var line := " / ".join(PackedStringArray(Array(value.strip_edges().split("\n")).map(func(part: String) -> String: return part.strip_edges())))
	return line if line else "(ninguna)"
