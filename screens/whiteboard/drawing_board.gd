class_name DrawingBoard extends Node2D
## Dibujo de una pizarra: una lista de trazos sobre lo que ya había. Deshacer es quitar el último.

const SIZE := Vector2(1216, 298)
const BACKGROUND := Color("dfe5e2")
const FONT := preload("res://assets/fonts/text.tres")


class Stroke:
	var color: Color
	var width: float
	var points: PackedVector2Array = []
	## Si tiene texto, se escribe en el primer punto.
	var text := ""
	## Borra todo lo anterior.
	var clears := false


var base: Texture2D
var strokes: Array[Stroke] = []
## Dónde está el lápiz del control; INF si no se usa.
var pen := Vector2.INF


func add(stroke: Stroke) -> void:
	strokes.append(stroke)
	queue_redraw()


func undo() -> void:
	strokes.pop_back()
	queue_redraw()


func clear() -> void:
	var stroke := Stroke.new()
	stroke.clears = true
	add(stroke)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), BACKGROUND)
	if base:
		draw_texture_rect(base, Rect2(Vector2.ZERO, SIZE), false)
	for stroke in strokes:
		if stroke.clears:
			draw_rect(Rect2(Vector2.ZERO, SIZE), BACKGROUND)
		elif stroke.text:
			draw_string(FONT, stroke.points[0] + Vector2(0, stroke.width / 3), stroke.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(stroke.width), stroke.color)
		else:
			for i in stroke.points.size():
				draw_circle(stroke.points[i], stroke.width / 2, stroke.color)
				if i > 0:
					draw_line(stroke.points[i - 1], stroke.points[i], stroke.color, stroke.width)
	if pen.is_finite():
		draw_circle(pen, 8, Color.BLACK, false, 2)
