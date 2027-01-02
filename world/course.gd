@tool
class_name Course extends Path3D
## Franja que sigue una curva sobre el terreno: un sendero (Trail) o una quebrada (Creek).

## Ancho, en celdas.
@export var width := 2.0

## La curva vista desde arriba, para medir distancias sin que influya la altura.
var _plan: Curve3D
var _reach: Rect2


## Lo llama el piso antes de preguntar por distancias.
func prepare() -> void:
	_plan = Curve3D.new()
	_plan.bake_interval = 0.5
	var flat := func(point: Vector3) -> Vector3: return Vector3(point.x, 0, point.z)
	for i in curve.point_count:
		_plan.add_point(flat.call(to_global(curve.get_point_position(i))), flat.call(curve.get_point_in(i)), flat.call(curve.get_point_out(i)))
	_reach = Rect2(points()[0], Vector2.ZERO)
	for point in points():
		_reach = _reach.expand(point)
	_reach = _reach.grow(width / 2)


## Distancia al borde: negativa adentro.
func edge(point: Vector2) -> float:
	var at := Vector3(point.x, 0, point.y)
	return at.distance_to(_plan.get_closest_point(at)) - width / 2


## Si el punto está adentro o a menos de `margin` del borde.
func is_near(point: Vector2, margin := 0.0) -> bool:
	return _reach.grow(margin).has_point(point) and edge(point) < margin


## Puntos a lo largo de la curva, cada medio metro.
func points() -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in _plan.get_baked_points():
		result.append(Vector2(point.x, point.z))
	return result


## Rectángulo que la encierra.
func reach() -> Rect2:
	return _reach
