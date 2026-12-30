@tool
class_name Stairs extends Prop
## Escalera por la que se camina. Las colisiones son solo las barandas; medidas locales, sin girar.

@export var area := Rect2(-1.34, -2.5, 2.68, 5.0)
## Altura del suelo en el borde -Z y en el borde +Z de `area`.
@export var rise := Vector2(0.0, 1.5)
## Hueco que deja en el suelo; sin tamaño si no hace falta.
@export var hole := Rect2()


## Altura de los pies en un punto del piso; 0 fuera de la escalera.
func height_at(point: Vector2) -> float:
	var local := global_transform.affine_inverse() * Vector3(point.x, 0, point.y)
	var flat := Vector2(local.x, local.z)
	if not area.has_point(flat):
		return 0.0
	return lerpf(rise.x, rise.y, (flat.y - area.position.y) / area.size.y)


func surface() -> PackedVector2Array:
	return _to_floor(area)


func hole_rect() -> Rect2:
	var outline := _to_floor(hole)
	return Rect2(outline[0], Vector2.ZERO).expand(outline[2])


func _to_floor(rect: Rect2) -> PackedVector2Array:
	var center := rect.get_center()
	return outline_of(global_transform.translated_local(Vector3(center.x, 0, center.y)), Vector3(rect.size.x, 0, rect.size.y))
