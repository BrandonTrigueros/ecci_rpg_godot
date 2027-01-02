@tool
class_name Terrace extends Node3D
## Un plano horizontal a la altura de este nodo: un descanso, la cima de una loma o el arranque de un puente.
## Entre terrazas y salas vecinas el terreno se inclina solo.

## Ancho (este) y fondo (sur), en celdas, desde la esquina noroeste.
@export var size := Vector2(2, 2)


func rect() -> Rect2:
	return Rect2(global_position.x, global_position.z, size.x, size.y)
