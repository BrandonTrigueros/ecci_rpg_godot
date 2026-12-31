class_name ComputerFiles
## Archivos de la computadora de la escuela: los que vienen con el juego y los que guarda la partida.

const NOTES := "documentos/notas.txt"
const NOTES_SOURCE := "res://content/notas.txt"

static var _defaults: Dictionary[String, String] = {}


## Archivos que siempre existen, con su contenido inicial.
static func defaults() -> Dictionary[String, String]:
	if _defaults.is_empty():
		for task in Task.all():
			_defaults[task.file] = task.starter
		_defaults[NOTES] = FileAccess.get_file_as_string(NOTES_SOURCE)
	return _defaults


static func read(path: String) -> String:
	return Progress.academics.files.get(path, defaults().get(path, ""))


static func exists(path: String) -> bool:
	return Progress.academics.files.has(path) or defaults().has(path)


## Todas las rutas, en orden.
static func paths() -> PackedStringArray:
	var result := PackedStringArray(defaults().keys())
	for path in Progress.academics.files:
		if not result.has(path):
			result.append(path)
	result.sort()
	return result
