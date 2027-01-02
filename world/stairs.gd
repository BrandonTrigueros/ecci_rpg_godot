@tool
class_name Stairs extends Prop
## Escalera por la que se camina. Las colisiones son solo las barandas; medidas locales, sin girar.

@export var area := Rect2(-1.34, -2.5, 2.68, 5.0)
## Altura del suelo en el borde -Z y en el borde +Z de `area`.
@export var rise := Vector2(0.0, 1.5)
## Hueco que deja en el suelo; sin tamaño si no hace falta.
@export var hole := Rect2()


func covers(point: Vector2) -> bool:
	return area.has_point(_local(point))


## Altura de los pies en un punto de la escalera.
func height_at(point: Vector2) -> float:
	var along := clampf((_local(point).y - area.position.y) / area.size.y, 0, 1)
	return global_position.y + lerpf(rise.x, rise.y, along)


func _local(point: Vector2) -> Vector2:
	var local := global_transform.affine_inverse() * Vector3(point.x, global_position.y, point.y)
	return Vector2(local.x, local.z)


func surface() -> PackedVector2Array:
	return _to_floor(area)


func hole_rect() -> Rect2:
	var outline := _to_floor(hole)
	return Rect2(outline[0], Vector2.ZERO).expand(outline[2])


func _to_floor(rect: Rect2) -> PackedVector2Array:
	var center := rect.get_center()
	return outline_of(global_transform.translated_local(Vector3(center.x, 0, center.y)), Vector3(rect.size.x, 0, rect.size.y))
