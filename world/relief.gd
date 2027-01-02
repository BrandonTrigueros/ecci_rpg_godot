@tool
class_name Relief
## Alturas del terreno en una rejilla de medio metro. Suelo, pies, objetos y colisiones leen la misma.
## Las salas planas y las terrazas fijan alturas; entre ellas el terreno se inclina solo y la quebrada lo excava.

const STEP := 0.5
## Desnivel entre dos celdas que ya no se puede subir caminando.
const CLIMB := 0.3
## Pendiente máxima dentro de una celda, en metros por metro.
const STEEP := 1.15
const CUT_HALF := 0.06
## Cuánto pesa la altura más cercana frente a las demás.
const PULL := 1.7
## Ondulación natural lejos de las terrazas, en metros.
const BUMPS := 0.17

var area: Rect2i
var columns: int
var rows: int

var _flats: Array[Rect2] = []
var _levels: PackedFloat32Array = []
var _creeks: Array[Creek] = []
## Cuatro esquinas por celda: noroeste, noreste, sureste y suroeste.
var _corners: PackedFloat32Array = []
var _noise := FastNoiseLite.new()


func _init(rooms: Array[Room], terraces: Array[Terrace], creeks: Array[Creek], bounds: Rect2i) -> void:
	_noise.frequency = 0.11
	# Una terraza dentro de una sala manda sobre ella.
	for terrace in terraces:
		_flats.append(terrace.rect())
		_levels.append(terrace.global_position.y)
	for room in rooms:
		if not room.sloped:
			_flats.append(Rect2(room.rect()))
			_levels.append(room.position.y)
	_creeks = creeks
	area = bounds
	columns = roundi(area.size.x / STEP)
	rows = roundi(area.size.y / STEP)
	_sample()


## Altura del terreno en un punto, sin contar gradas ni puentes.
func height_at(point: Vector2) -> float:
	var local := (point - Vector2(area.position)) / STEP
	if local.x < 0 or local.y < 0 or local.x >= columns or local.y >= rows:
		return blend(point)
	var cell := Vector2i(local)
	var inside := local - Vector2(cell)
	var at := (cell.y * columns + cell.x) * 4
	return lerpf(lerpf(_corners[at], _corners[at + 1], inside.x), lerpf(_corners[at + 3], _corners[at + 2], inside.x), inside.y)


## Alturas de la rejilla, para recorrerla rápido: cuatro por celda, desde `index(x, z)`.
func heights() -> PackedFloat32Array:
	return _corners


func index(x: int, z: int) -> int:
	return (z * columns + x) * 4


## Altura según las terrazas cercanas. Es la fórmula; `height_at` lee el resultado ya guardado.
func blend(point: Vector2) -> float:
	var total := 0.0
	var weight := 0.0
	var nearest := INF
	for creek in _creeks:
		var away := creek.edge(point)
		if away <= 0:
			return creek.bed(point, -away)
		var pull := pow(away, -PULL)
		total += pull * (creek.water(point) + 0.06)
		weight += pull
		nearest = minf(nearest, away)
	for i in _flats.size():
		var away := point.distance_to(point.clamp(_flats[i].position, _flats[i].end))
		if away < 0.01:
			return _levels[i]
		var pull := pow(away, -PULL)
		total += pull * _levels[i]
		weight += pull
		nearest = minf(nearest, away)
	return total / weight + _noise.get_noise_2dv(point) * BUMPS * smoothstep(0, 2.5, nearest)


func water_at(point: Vector2) -> float:
	for creek in _creeks:
		if creek.is_near(point, 0.6):
			return creek.water(point)
	return -INF


## El terreno baja hasta quedar bajo las gradas que lo cruzan.
func dig(stairs: Array[Stairs]) -> void:
	for item in stairs:
		if item is not Steps or (item as Steps).is_bridge():
			continue
		for cell in _cells_of(item):
			for i in 4:
				var at := (cell.y * columns + cell.x) * 4 + i
				_corners[at] = minf(_corners[at], item.height_at(_corner(cell, i)) - 0.08)


## Cajas donde no se camina: cortes, pendientes fuertes y agua. Las gradas y los puentes abren el paso.
func barriers(rooms: Array[Room], stairs: Array[Stairs]) -> Array[Rect2]:
	var walk := _corners.duplicate()
	var covered := {}
	for item in stairs:
		for cell in _cells_of(item):
			covered[cell] = true
			for i in 4:
				walk[(cell.y * columns + cell.x) * 4 + i] = item.height_at(_corner(cell, i))
	var edges: Dictionary[Vector3i, bool] = {}
	var blocked: Dictionary[Vector2i, bool] = {}
	for room in rooms:
		var from := (room.rect().position - area.position) * 2
		for z in range(from.y, from.y + room.size.y * 2):
			for x in range(from.x, from.x + room.size.x * 2):
				var at := (z * columns + x) * 4
				if x + 1 < columns and maxf(absf(walk[at + 1] - walk[at + 4]), absf(walk[at + 2] - walk[at + 7])) > CLIMB:
					edges[Vector3i(x + 1, z, 1)] = true
				var below := at + columns * 4
				if z + 1 < rows and maxf(absf(walk[at + 3] - walk[below]), absf(walk[at + 2] - walk[below + 1])) > CLIMB:
					edges[Vector3i(x, z + 1, 0)] = true
				var cell := Vector2i(x, z)
				if covered.has(cell):
					continue
				var low := minf(minf(walk[at], walk[at + 1]), minf(walk[at + 2], walk[at + 3]))
				var high := maxf(maxf(walk[at], walk[at + 1]), maxf(walk[at + 2], walk[at + 3]))
				if high - low > STEEP * STEP or (not _creeks.is_empty() and low < water_at(_corner(cell, 0)) - 0.05):
					blocked[cell] = true
	return _merge(edges, blocked)


func _sample() -> void:
	_corners.resize(columns * rows * 4)
	var lattice := PackedFloat32Array()
	lattice.resize((columns + 1) * (rows + 1))
	lattice.fill(NAN)
	for z in rows:
		for x in columns:
			var at := (z * columns + x) * 4
			var flat := _flat_at(_corner(Vector2i(x, z), 0) + Vector2.ONE * STEP / 2)
			for i in 4:
				if flat >= 0:
					_corners[at + i] = _levels[flat]
					continue
				var corner := Vector2i(x + (1 if i in [1, 2] else 0), z + (1 if i >= 2 else 0))
				var node := corner.y * (columns + 1) + corner.x
				if is_nan(lattice[node]):
					lattice[node] = blend(Vector2(area.position) + Vector2(corner) * STEP)
				_corners[at + i] = lattice[node]


## La quebrada corta cualquier terraza que atraviese.
func _flat_at(point: Vector2) -> int:
	for creek in _creeks:
		if creek.is_near(point):
			return -1
	for i in _flats.size():
		if _flats[i].has_point(point):
			return i
	return -1


func _corner(cell: Vector2i, i: int) -> Vector2:
	return Vector2(area.position) + Vector2(cell.x + (1 if i in [1, 2] else 0), cell.y + (1 if i >= 2 else 0)) * STEP


## Celdas cuyo centro queda sobre unas gradas o un puente.
func _cells_of(item: Stairs) -> Array[Vector2i]:
	var around := Rect2(item.surface()[0], Vector2.ZERO)
	for point in item.surface():
		around = around.expand(point)
	var result: Array[Vector2i] = []
	var from := Vector2i(((around.position - Vector2(area.position)) / STEP).floor()).clampi(0, 1 << 20)
	var to := Vector2i(((around.end - Vector2(area.position)) / STEP).ceil()).min(Vector2i(columns, rows))
	for z in range(from.y, to.y):
		for x in range(from.x, to.x):
			if item.covers(_corner(Vector2i(x, z), 0) + Vector2.ONE * STEP / 2):
				result.append(Vector2i(x, z))
	return result


## Une los tramos y las celdas seguidas en cajas largas.
func _merge(edges: Dictionary[Vector3i, bool], blocked: Dictionary[Vector2i, bool]) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var origin := Vector2(area.position)
	for key in edges:
		var step := Vector3i(0, 1, 0) if key.z == 1 else Vector3i(1, 0, 0)
		if edges.has(key - step):
			continue
		var count := 1
		while edges.has(key + step * count):
			count += 1
		var start := origin + Vector2(key.x, key.y) * STEP
		var long := Vector2(0, count) * STEP if key.z == 1 else Vector2(count, 0) * STEP
		var thick := Vector2(CUT_HALF, 0) if key.z == 1 else Vector2(0, CUT_HALF)
		result.append(Rect2(start - thick, long + thick * 2))
	var done := {}
	for cell in blocked:
		if done.has(cell) or blocked.has(cell + Vector2i.LEFT) and not done.has(cell + Vector2i.LEFT):
			continue
		var size := Vector2i.ONE
		while blocked.has(cell + Vector2i(size.x, 0)) and not done.has(cell + Vector2i(size.x, 0)):
			size.x += 1
		while range(size.x).all(func(i: int) -> bool: return blocked.has(cell + Vector2i(i, size.y)) and not done.has(cell + Vector2i(i, size.y))):
			size.y += 1
		for x in size.x:
			for z in size.y:
				done[cell + Vector2i(x, z)] = true
		result.append(Rect2(origin + Vector2(cell) * STEP, Vector2(size) * STEP))
	return result
