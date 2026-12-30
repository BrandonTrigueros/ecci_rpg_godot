class_name Facing
## Hacia dónde mira alguien. El orden es el de las filas de las hojas de personajes.

enum { DOWN, LEFT, RIGHT, UP }
## Para usar en los `@export_enum` de otros nodos hay que repetir estos nombres en orden: Abajo, Izquierda, Derecha, Arriba.
const VECTORS: Array[Vector2] = [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]


## Dirección más parecida a un desplazamiento (x, z).
static func towards(step: Vector2) -> int:
	if absf(step.x) > absf(step.y):
		return RIGHT if step.x > 0 else LEFT
	return DOWN if step.y > 0 else UP
