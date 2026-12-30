@tool
class_name Doorway extends Node3D
## Abre el muro donde se coloca: el centro va sobre la línea entre dos salas. Girado 90° sirve para muros laterales.

## Celdas de muro que abre.
@export var width := 2
## Tiene puerta: la sala de atrás queda a oscuras hasta acercarse.
@export var has_door := false


func is_sideways() -> bool:
	return absf(sin(rotation.y)) > 0.5


## Línea que ocupa la apertura, sin grosor.
func line() -> Rect2:
	var length := Vector2(0, width) if is_sideways() else Vector2(width, 0)
	return Rect2(Vector2(position.x, position.z) - length / 2.0, length)


## Los dos puntos a `distance` de la apertura, uno a cada lado.
func sides(distance: float) -> Array[Vector2]:
	var step := Vector2(distance, 0) if is_sideways() else Vector2(0, distance)
	var center := Vector2(position.x, position.z)
	return [center - step, center + step]
