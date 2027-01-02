@tool
class_name FloraModel extends MeshInstance3D
## Una planta en el mapa. Las colisiones pertenecen a la escena Prop que la contiene.

@export var species := Flora.Species.ARBOL:
	set(value):
		species = value
		_refresh()
## Los árboles altos separan base y copa para que solo se desvanezca la que tapa.
@export var part := Flora.Part.TODO:
	set(value):
		part = value
		_refresh()
## Cuántas siluetas distintas se alternan según la posición.
@export_range(1, 6) var variants := 3


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	var at := (get_parent() as Node3D).position
	mesh = Flora.mesh(species, part, absi(roundi(at.x * 7 + at.z * 13)) % variants)
