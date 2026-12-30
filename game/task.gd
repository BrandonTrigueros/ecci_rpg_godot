class_name Task extends Resource
## Tarea de programación en C. Cada archivo de content/tasks es una.

const FOLDER := "res://content/tasks"

@export var title := ""
## Ruta del archivo en la computadora del juego.
@export var file := ""
## Beca en colones por una nota de 100.
@export var reward := 0
@export var order := 0
## Página del navegador con la teoría: archivo de content/web, sin extensión.
@export var theory := ""
## Lo que la profesora busca en el código: nombres de Grading.SKILLS.
@export var skills: PackedStringArray = []
@export_multiline var statement := ""
@export_multiline var starter := ""
## Líneas para armarla con bloques, en cualquier orden y con algunas que no sirven.
@export var blocks: PackedStringArray = []
## Casos que se ven al usar Probar.
@export var tests: Array[TaskCase] = []
## Casos que solo usa la profesora al revisar.
@export var review: Array[TaskCase] = []

static var _all: Array[Task] = []


func id() -> String:
	return resource_path.get_file().get_basename()


static func all() -> Array[Task]:
	if _all.is_empty():
		for path in ResourceLoader.list_directory(FOLDER):
			_all.append(load(FOLDER.path_join(path)))
		_all.sort_custom(func(a: Task, b: Task) -> bool: return a.order < b.order)
	return _all
