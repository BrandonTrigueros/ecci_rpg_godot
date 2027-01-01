class_name Obstacles
## Todo lo que estorba en un piso, como cajas giradas, y las celdas a las que se puede llegar caminando.

const STEP := 0.1
const FREE := 0
const BLOCKED := 1
const VISITED := 2
## Dueño de los bordes, los cortes, el agua y los macizos de plantas.
const TERRAIN := "el terreno"


class Box:
	## Nombre del mueble; vacío si es un muro.
	var owner := ""
	var place: Transform2D
	var half: Vector2
	var outline: PackedVector2Array
	## Rectángulo recto que la encierra.
	var reach: Rect2


var boxes: Array[Box] = []

var _origin: Vector2
var _columns: int
var _rows: int
var _cells: PackedByteArray


static func of(floor_node: Floor) -> Obstacles:
	var result := Obstacles.new()
	for rect in floor_node.outline:
		result._add("", Transform2D(0, rect.get_center()), rect.size / 2)
	for rect in floor_node.cuts:
		result._add(TERRAIN, Transform2D(0, rect.get_center()), rect.size / 2)
	for prop in floor_node.props:
		for child in prop.get_children():
			var shape := child as CollisionShape3D
			if shape:
				var place := prop.global_transform * shape.transform
				var size := (shape.shape as BoxShape3D).size
				result._add(TERRAIN if prop is Thicket else String(prop.name), Transform2D(-place.basis.get_euler().y, Vector2(place.origin.x, place.origin.z)), Vector2(size.x, size.z) / 2)
	return result


func _add(owner: String, place: Transform2D, half: Vector2) -> void:
	var box := Box.new()
	box.owner = owner
	box.place = place
	box.half = half
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		box.outline.append(place * (corner * half))
	box.reach = _bounds(box, half)
	boxes.append(box)


## Dueños de las cajas que pisan un rectángulo.
func touching(rect: Rect2) -> PackedStringArray:
	var area: PackedVector2Array = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var owners: PackedStringArray = []
	for box in boxes:
		if box.reach.intersects(rect) and overlap(box.outline, area) and not owners.has(box.owner):
			owners.append(box.owner)
	return owners


## Dos contornos se pisan si comparten más que un borde.
static func overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for shared in Geometry2D.intersect_polygons(a, b):
		var area := 0.0
		for i in shared.size():
			area += shared[i].cross(shared[(i + 1) % shared.size()])
		if absf(area) / 2 > 0.001:
			return true
	return false


## Marca lo que alcanza el jugador caminando desde `start`, dentro de `bounds`.
func flood(bounds: Rect2, start: Vector2) -> void:
	_origin = bounds.position
	_columns = roundi(bounds.size.x / STEP) + 1
	_rows = roundi(bounds.size.y / STEP) + 1
	_cells = PackedByteArray()
	_cells.resize(_columns * _rows)
	for box in boxes:
		_block(box)
	var queue: PackedInt32Array = [_cell_at(start)]
	while not queue.is_empty():
		var cell := queue[-1]
		queue.resize(queue.size() - 1)
		if cell < 0 or cell >= _cells.size() or _cells[cell] != FREE:
			continue
		_cells[cell] = VISITED
		if cell % _columns > 0:
			queue.append(cell - 1)
		if cell % _columns < _columns - 1:
			queue.append(cell + 1)
		queue.append(cell - _columns)
		queue.append(cell + _columns)


func reached(rect: Rect2) -> bool:
	return _any_visited(rect, func(_point: Vector2) -> bool: return true)


## Si se puede llegar a `distance` o menos de alguna caja del mueble.
func reached_near(owner: String, distance: float) -> bool:
	for box in boxes:
		if box.owner != owner:
			continue
		var limit := _with_feet(box) + Vector2.ONE * distance
		var local := box.place.affine_inverse()
		if _any_visited(_bounds(box, limit), func(point: Vector2) -> bool: return _is_inside(local * point, limit)):
			return true
	return false


## Primera celda alcanzada fuera de las salas; INF si no hay fugas.
func leak(floor_node: Floor) -> Vector2:
	for cell in _cells.size():
		if _cells[cell] == VISITED and not floor_node.room_at(_point_of(cell)) and not floor_node.room_at(_point_of(cell) - Vector2.ONE * 0.01):
			return _point_of(cell)
	return Vector2.INF


func _block(box: Box) -> void:
	var limit := _with_feet(box) - Vector2.ONE * 0.001
	var local := box.place.affine_inverse()
	_each(_bounds(box, limit), func(cell: int) -> bool:
		if _is_inside(local * _point_of(cell), limit):
			_cells[cell] = BLOCKED
		return false)


## Mitad de la caja más lo que ocupan los pies del jugador, según su giro.
static func _with_feet(box: Box) -> Vector2:
	var x := box.place.x.abs()
	return box.half + Vector2(x.dot(Player.FEET), x.dot(Vector2(Player.FEET.y, Player.FEET.x)))


static func _is_inside(point: Vector2, limit: Vector2) -> bool:
	return absf(point.x) <= limit.x and absf(point.y) <= limit.y


static func _bounds(box: Box, limit: Vector2) -> Rect2:
	var x := box.place.x.abs() * limit.x + box.place.y.abs() * limit.y
	return Rect2(box.place.origin - x, x * 2)


func _any_visited(rect: Rect2, accepts: Callable) -> bool:
	return _each(rect, func(cell: int) -> bool: return _cells[cell] == VISITED and accepts.call(_point_of(cell)))


## Recorre las celdas dentro de un rectángulo hasta que `visit` devuelva true.
func _each(rect: Rect2, visit: Callable) -> bool:
	var from := ((rect.position - _origin) / STEP).ceil().max(Vector2.ZERO)
	var to := ((rect.end - _origin) / STEP).floor().min(Vector2(_columns - 1, _rows - 1))
	for row in range(int(from.y), int(to.y) + 1):
		for column in range(int(from.x), int(to.x) + 1):
			if visit.call(row * _columns + column):
				return true
	return false


func _cell_at(point: Vector2) -> int:
	return roundi((point.y - _origin.y) / STEP) * _columns + roundi((point.x - _origin.x) / STEP)


func _point_of(cell: int) -> Vector2:
	return _origin + Vector2(cell % _columns, cell / _columns) * STEP
