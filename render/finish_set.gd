@tool
class_name FinishSet extends Resource
## Los acabados del juego. Se editan en content/finishes.tres desde el Inspector.

const PATH := "res://content/finishes.tres"

## La posición de cada acabado es el número que usan las maquetas: al final se pueden agregar más.
@export var finishes: Array[Finish] = []
## Acabado de los modelos importados, según el inicio del nombre de su archivo. Al cambiarlo hay que reimportar el GLB.
@export var models: Dictionary[String, String] = {}

static var _applied := 0


## Pasa la tabla al shader. En el editor se puede llamar seguido: solo trabaja si algo cambió.
static func apply() -> void:
	var table: FinishSet = load(PATH)
	var rows := table.finishes.map(func(item: Finish) -> Array: return [item.pattern, item.strength, item.streaks, item.moss, item.wet])
	if rows.hash() == _applied:
		return
	_applied = rows.hash()
	var picture := Image.create_empty(2, rows.size(), false, Image.FORMAT_RGBAF)
	for i in rows.size():
		picture.set_pixel(0, i, Color(rows[i][0], rows[i][1], rows[i][2], rows[i][3]))
		picture.set_pixel(1, i, Color(rows[i][4], 0, 0, 0))
	RenderingServer.global_shader_parameter_set("finish_map", ImageTexture.create_from_image(picture))


## Número del acabado de un modelo importado; 0 (liso) si no está en la lista.
static func of_model(file: String) -> int:
	var table: FinishSet = load(PATH)
	var id: String = table.models.get(file.get_slice("_", 0), "")
	for i in table.finishes.size():
		if table.finishes[i].name == id:
			return i
	return 0
