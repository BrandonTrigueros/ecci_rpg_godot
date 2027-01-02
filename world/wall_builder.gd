@tool
class_name WallBuilder
## Levanta los muros de un piso: cada sala tiene su contorno, y puertas y módulos de pared lo abren o lo sustituyen.

## Mitad del grosor físico; los modelos sobresalen un poco más por el zócalo.
const HALF := 0.17
const VISUAL_HALF := 0.22
## Borde del suelo sin muro: impide caer al vacío.
const GUARD_HALF := 0.02

## Alto al norte de una sala, bajo al sur (para no taparla) y lateral.
enum Kind { TALL, LOW, SIDE }
const HEIGHTS: Dictionary[Kind, float] = { Kind.TALL: 1.95, Kind.LOW: 0.4, Kind.SIDE: 0.91 }


## Pieza de muro para dibujar.
class Piece:
	var kind: Kind
	var position: Vector3
	var scale := Vector3.ONE
	var rect: Rect2

	func _init(piece_kind: Kind, at: Vector2, area: Rect2) -> void:
		kind = piece_kind
		position = Vector3(at.x, 0, at.y)
		rect = area


var pieces: Array[Piece] = []
var colliders: Array[Rect2] = []
## Bordes sin muro, por donde se caería al vacío o a los alrededores.
var borders: Array[Rect2] = []

## Tramos de una celda. Clave: (x, z, 0 horizontal o 1 vertical). Existen una vez aunque los compartan dos salas.
var _edges: Dictionary[Vector3i, Kind] = {}
var _open: Dictionary[Vector3i, bool] = {}
var _rooms: Array[Rect2i] = []


func _init(rooms: Array[Room], doorways: Array[Doorway], modules: Array[Prop]) -> void:
	for room in rooms:
		_rooms.append(room.rect())
		_add_outline(room.rect())
	for doorway in doorways:
		var line := doorway.line()
		_remove(Vector2i(line.position.round()), doorway.width, doorway.is_sideways())
	for room in rooms:
		if room.open_air:
			_open_outline(room.rect())
	# Los postes salen después de las aperturas y antes de los módulos, que sí cuentan como muro.
	_add_posts()
	for module in modules:
		var place := module.global_position
		_remove(Vector2i(roundi(place.x - module.wall_width / 2.0), roundi(place.z)), module.wall_width, false)

	var solid: Dictionary[Vector3i, bool] = {}
	for key in _edges:
		solid[key] = true
		var side := key.z == 1
		var center := Vector2(key.x, key.y + 0.5) if side else Vector2(key.x + 0.5, key.y)
		pieces.append(Piece.new(_edges[key], center, _band(key, 1, HALF)))
	_merge(solid, HALF, colliders)
	_merge(_guards(), GUARD_HALF, borders)


func _add_outline(rect: Rect2i) -> void:
	for x in range(rect.position.x, rect.end.x):
		_edges[Vector3i(x, rect.position.y, 0)] = Kind.TALL
		var south := Vector3i(x, rect.end.y, 0)
		if not _edges.has(south):
			_edges[south] = Kind.LOW
	for z in range(rect.position.y, rect.end.y):
		_edges[Vector3i(rect.position.x, z, 1)] = Kind.SIDE
		_edges[Vector3i(rect.end.x, z, 1)] = Kind.SIDE


func _open_outline(rect: Rect2i) -> void:
	_remove(rect.position, rect.size.x, false)
	_remove(Vector2i(rect.position.x, rect.end.y), rect.size.x, false)
	_remove(rect.position, rect.size.y, true)
	_remove(Vector2i(rect.end.x, rect.position.y), rect.size.y, true)


func _remove(start: Vector2i, count: int, side: bool) -> void:
	for i in count:
		var key := Vector3i(start.x, start.y + i, 1) if side else Vector3i(start.x + i, start.y, 0)
		_edges.erase(key)
		_open[key] = true


## Rellena la muesca donde un muro lateral se une a uno horizontal que termina ahí.
func _add_posts() -> void:
	var corners: Dictionary[Vector2i, bool] = {}
	for key in _edges:
		if key.z == 1:
			corners[Vector2i(key.x, key.y)] = true
			corners[Vector2i(key.x, key.y + 1)] = true
	for corner in corners:
		var west := Vector3i(corner.x - 1, corner.y, 0)
		var east := Vector3i(corner.x, corner.y, 0)
		if _edges.has(west) == _edges.has(east):
			continue
		var kind: Kind = _edges[west] if _edges.has(west) else _edges[east]
		if kind == Kind.LOW and _edges.has(Vector3i(corner.x, corner.y, 1)):
			continue
		var rect := Rect2(corner.x - HALF, corner.y - HALF, HALF * 2, HALF * 2)
		var piece: Piece
		if kind == Kind.TALL:
			var outward := -1.0 if _edges.has(east) else 1.0
			piece = Piece.new(Kind.TALL, Vector2(corner.x + outward * VISUAL_HALF / 2, corner.y), rect)
			piece.scale.x = VISUAL_HALF
		else:
			piece = Piece.new(Kind.SIDE, Vector2(corner.x, corner.y + 0.115), rect)
			piece.scale.z = 0.23
		pieces.append(piece)
		colliders.append(rect)


## Tramos abiertos con suelo a un solo lado.
func _guards() -> Dictionary[Vector3i, bool]:
	var guards: Dictionary[Vector3i, bool] = {}
	for key in _open:
		if _edges.has(key):
			continue
		var before := Vector2i(key.x - 1, key.y) if key.z == 1 else Vector2i(key.x, key.y - 1)
		if _has_ground(before) != _has_ground(Vector2i(key.x, key.y)):
			guards[key] = true
	return guards


func _has_ground(cell: Vector2i) -> bool:
	return _rooms.any(func(rect: Rect2i) -> bool: return rect.has_point(cell))


## Une los tramos seguidos en una sola caja: menos colisiones y sin juntas donde tropezar.
func _merge(keys: Dictionary[Vector3i, bool], half: float, into: Array[Rect2]) -> void:
	for key in keys:
		var step := Vector3i(0, 1, 0) if key.z == 1 else Vector3i(1, 0, 0)
		if keys.has(key - step):
			continue
		var count := 1
		while keys.has(key + step * count):
			count += 1
		into.append(_band(key, count, half))


func _band(key: Vector3i, count: int, half: float) -> Rect2:
	if key.z == 1:
		return Rect2(key.x - half, key.y, half * 2, count)
	return Rect2(key.x, key.y - half, count, half * 2)
