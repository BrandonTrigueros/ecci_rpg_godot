@tool
class_name Portal extends Area3D
## Lleva a otro piso al pisar su caja. El hijo "Llegada" marca dónde se aparece al venir de vuelta.

enum Facing { DOWN, LEFT, RIGHT, UP }

## Archivo de scenes/floors, sin extensión.
@export var target_floor := ""
## Nombre del portal de ese piso por el que se llega.
@export var target_portal := ""
## Hacia dónde se mira al llegar por aquí.
@export var arrive_facing := Facing.DOWN
## Solo se usa por código (el bus): pisarlo no hace nada.
@export var only_by_code := false

@onready var _shape: CollisionShape3D = $Zona


func zone() -> Rect2:
	var size := (_shape.shape as BoxShape3D).size
	var center := _shape.global_position
	return Rect2(center.x - size.x / 2, center.z - size.z / 2, size.x, size.z)


func contains(point: Vector2) -> bool:
	return not only_by_code and zone().has_point(point)


func arrival() -> Vector3:
	return ($Llegada as Node3D).global_position
