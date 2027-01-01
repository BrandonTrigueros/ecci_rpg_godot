@tool
class_name Room extends Node3D
## Sala rectangular. Su posición es la esquina noroeste y su Y, la altura del suelo; muebles, letreros y personas son hijos suyos.

@export var title := ""
## Ancho (este) y fondo (sur), en celdas.
@export var size := Vector2i(6, 6)
## Baldosa: un archivo de assets/floors sin el número, o una de las que dibuja CampusTiles.
@export_enum("asphalt", "ballast", "bathroom", "brick", "classroom", "concrete", "deck", "forest", "grass", "hall", "lab", "plaza", "sidewalk", "study", "wood") var tile := "hall"
## Se ve siempre. Las demás quedan a oscuras hasta acercarse a su puerta.
@export var always_visible := false
## Está a la vista, pero no se puede entrar (el validador no la exige alcanzable).
@export var closed := false
## Al aire libre: sin muros en su contorno.
@export var open_air := false
## El suelo no es plano: se acomoda entre las salas y terrazas vecinas.
@export var sloped := false
## Hierba baja sin colisión, generada solo en las celdas de césped.
@export var wildflowers := false
## Manchas de jardín en celdas locales. Una baldosa individual tiene prioridad.
@export var lawns: Array[Rect2i] = []
## Celdas con otra baldosa: Vector2i -> nombre.
@export var tile_overrides: Dictionary[Vector2i, String] = {}


## Superficie en celdas del piso.
func rect() -> Rect2i:
	return Rect2i(roundi(position.x), roundi(position.z), size.x, size.y)


func tile_at(cell: Vector2i) -> String:
	var local := cell - rect().position
	if tile_overrides.has(local):
		return tile_overrides[local]
	for lawn in lawns:
		if lawn.has_point(local):
			return "grass"
	return tile
