class_name Snake
## Culebrita sobre una cuadrícula; cada `step` avanza una celda.

const COLUMNS := 28
const ROWS := 15

var body: Array[Vector2i] = [Vector2i(8, 7), Vector2i(7, 7), Vector2i(6, 7)]
var food := Vector2i(18, 7)
var score := 0
var over := false

var _direction := Vector2i.RIGHT
var _turns: Array[Vector2i] = []


## Segundos entre pasos: acelera al crecer.
func pace() -> float:
	return maxf(0.07, 0.15 - score * 0.004)


func turn(direction: Vector2i) -> void:
	var last: Vector2i = _turns.back() if _turns else _direction
	if _turns.size() < 2 and (direction.x != 0) != (last.x != 0):
		_turns.append(direction)


func step() -> void:
	if over:
		return
	if _turns:
		_direction = _turns.pop_front()
	var head := body[0] + _direction
	var eats := head == food
	# La cola se aparta en este mismo paso, salvo que la culebra crezca.
	var solid := body if eats else body.slice(0, -1)
	if not Rect2i(0, 0, COLUMNS, ROWS).has_point(head) or solid.has(head):
		over = true
		return
	body = solid.duplicate()
	body.push_front(head)
	if eats:
		score += 1
		_place_food()


func _place_food() -> void:
	var free: Array[Vector2i] = []
	for x in COLUMNS:
		for y in ROWS:
			if not body.has(Vector2i(x, y)):
				free.append(Vector2i(x, y))
	if free.is_empty():
		over = true
	else:
		food = free.pick_random()
