@tool
class_name Steps extends Stairs
## Une dos alturas del terreno. Se coloca sobre el desnivel, de -Z a +Z: las alturas de los extremos,
## los peldaños y las barandas salen solos.

enum Shape { GRADAS, RAMPA, PUENTE, ABANICO }

const Model := preload("res://render/steps_model.gd")
const RAIL := 0.1

@export var shape := Shape.GRADAS
## Ancho, a lo largo de X.
@export var width := 3.0
## Largo, de -Z a +Z. En el abanico es el radio y las gradas bajan hacia +Z.
@export var length := 3.0
## Radio del descanso central del abanico.
@export var core := 1.2
@export var railing := true
## Cuánto sube el centro de un puente.
@export var arch := 0.0


func is_bridge() -> bool:
	return shape == Shape.PUENTE


func covers(point: Vector2) -> bool:
	if shape != Shape.ABANICO:
		return super(point)
	var local := _local(point)
	return local.y >= 0 and local.length() <= length


func height_at(point: Vector2) -> float:
	if shape != Shape.ABANICO:
		var t := clampf(_local(point).y / length + 0.5, 0, 1)
		return super(point) + arch * 4 * t * (1 - t)
	return global_position.y + lerpf(rise.x, rise.y, clampf((_local(point).length() - core) / (length - core), 0, 1))


## Toma las alturas de los dos extremos y se construye a la medida.
func fit(relief: Relief) -> void:
	var fan := shape == Shape.ABANICO
	area = Rect2(-length, 0, length * 2, length) if fan else Rect2(-width / 2, -length / 2, width, length)
	var ends := [Vector3(0, 0, area.position.y - 0.3), Vector3(0, 0, area.end.y + 0.3)].map(func(end: Vector3) -> float:
		var at := to_global(end)
		return relief.height_at(Vector2(at.x, at.z)))
	global_position.y = minf(ends[0], ends[1])
	rise = Vector2(ends[0], ends[1]) - Vector2.ONE * global_position.y
	height = absf(ends[0] - ends[1]) + 1
	for old in get_children():
		if old.has_meta("hecho"):
			old.free()
	_add(Model.build(self))
	if railing:
		for rail in rails():
			var shape_node := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(rail.size.x, height + arch, rail.size.y)
			shape_node.shape = box
			shape_node.position = Vector3(rail.get_center().x, box.size.y / 2, rail.get_center().y)
			_add(shape_node)


## Barandas, en medidas locales.
func rails() -> Array[Rect2]:
	if shape == Shape.ABANICO:
		return [Rect2(-length, -RAIL / 2, length - core, RAIL), Rect2(core, -RAIL / 2, length - core, RAIL)]
	return [Rect2(-width / 2 - RAIL / 2, -length / 2, RAIL, length), Rect2(width / 2 - RAIL / 2, -length / 2, RAIL, length)]


func _add(node: Node3D) -> void:
	node.set_meta("hecho", true)
	add_child(node)
