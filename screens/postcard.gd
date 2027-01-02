class_name Postcard extends Control
## Postal del álbum dibujada con código, de 160 × 96 píxeles. Cada una la pinta en `paint()`, con el centro en (0, 0).
## Para usar una imagen no hace falta esto: basta una escena con un TextureRect.

const Style := preload("res://ui/campus_style.gd")
const INK := Color("152f39")
const AREA := Rect2(-80, -48, 160, 96)

## La foto quedó pegada al revés.
var turned := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(240, 158)
	size_flags_vertical = SIZE_EXPAND_FILL
	resized.connect(queue_redraw)


func _draw() -> void:
	var zoom := maxf(1.0, floorf(minf(size.x / 172.0, size.y / 108.0)))
	draw_set_transform((size * 0.5).round(), PI if turned else 0.0, Vector2.ONE * zoom)
	draw_rect(AREA.grow(4), Style.PAPER)
	paint()


## La implementa cada postal.
func paint() -> void:
	pass
