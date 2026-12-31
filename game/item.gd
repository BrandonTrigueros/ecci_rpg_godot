class_name Item extends Resource
## Objeto que se compra, se usa o se pide prestado. Cada archivo de content/items es uno.

## Dónde se consigue.
enum Source { TIENDA, MAQUINA, PRESTAMO, LUCY, SUBWAY, CHOU }

const FOLDER := "res://content/items"

## Clave permanente de la partida. Al duplicar el recurso, dale una clave nueva.
@export var stable_id := ""
@export var name := ""
@export var price := 0
@export var description := ""
@export var icon: Texture2D
@export var source := Source.TIENDA
## Orden en los menús.
@export var order := 0
## Hojas que entrega la compra en lugar de un objeto.
@export_range(0, 1000) var paper_sheets := 0
## Indicación para objetos de uso indirecto. Si hay texto, no se consumen.
@export var use_hint := ""
@export_group("Energía")
## Multiplica la velocidad al usarlo; 0 si no hace nada.
@export var boost_speed := 0.0
@export var boost_seconds := 0

static var _all: Array[Item] = []


func id() -> String:
	return stable_id


static func all() -> Array[Item]:
	if _all.is_empty():
		for file in ResourceLoader.list_directory(FOLDER):
			if not file.ends_with(".tres"):
				continue
			_all.append(load(FOLDER.path_join(file)))
		_all.sort_custom(func(a: Item, b: Item) -> bool: return a.order < b.order)
	return _all


static func from(place: Source) -> Array[Item]:
	return all().filter(func(item: Item) -> bool: return item.source == place)


static func find(item_id: String) -> Item:
	for item in all():
		if item.id() == item_id:
			return item
	return null
