class_name TaskSolution extends Resource
## Solo para pruebas. Estos recursos no se exportan con el juego.
@export_multiline var placeholder := ""
@export var lines: PackedStringArray = []
## Programas alternativos de regresión con su intervalo de notas.
@export var variants: Array[Dictionary] = []


static func for_task(task: Task) -> TaskSolution:
	var path := "res://tools/solutions/%s.tres" % task.id()
	return load(path) if ResourceLoader.exists(path) else null


func program(task: Task) -> String:
	return task.starter.replace(placeholder, "\n".join(lines))
