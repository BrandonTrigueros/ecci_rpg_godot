@tool
class_name Creek extends Course
## Quebrada que excava el terreno a lo largo de su curva. La altura de cada punto es la del agua.

## Profundidad en el centro, en metros.
@export var depth := 0.5


## Altura del agua en el punto del cauce más cercano.
func water(point: Vector2) -> float:
	var along := _plan.get_closest_offset(Vector3(point.x, 0, point.y)) / _plan.get_baked_length()
	return to_global(curve.sample_baked(along * curve.get_baked_length())).y


## Fondo del cauce a `inside` metros de la orilla.
func bed(point: Vector2, inside: float) -> float:
	var t := clampf(inside / (width / 2), 0, 1)
	return water(point) + 0.06 - (depth + 0.06) * t * (2 - t)
