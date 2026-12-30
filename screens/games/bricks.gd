class_name Bricks
## Rompebloques: la paleta sigue al puntero o a las teclas.

const WIDTH := 224.0
const HEIGHT := 120.0
const PADDLE_WIDTH := 34.0
const PADDLE_Y := 112.0
const PADDLE_SPEED := 170.0
const COLUMNS := 10
const ROWS := 5
const BRICK := Vector2(WIDTH / COLUMNS, 7)
const TOP := 12.0
const RADIUS := 2.0
const SPEED := 95.0

## Columna y fila de cada bloque que queda.
var bricks := _wall()
var paddle := WIDTH / 2
var ball := Vector2(WIDTH / 2, 100)
var lives := 3
var score := 0
var level := 1
var served := false

var _speed := Vector2.ZERO


func is_over() -> bool:
	return lives == 0


func serve() -> void:
	if served or is_over():
		return
	served = true
	_speed = Vector2(0.45, -0.89) * (SPEED + (level - 1) * 15)


func update(delta: float, controls: PixelScreen.Controls, pointer_x: float) -> void:
	if is_over():
		return
	var wanted := pointer_x if controls.has_pointer else paddle + controls.axis.x * PADDLE_SPEED * delta
	paddle = clampf(wanted, PADDLE_WIDTH / 2, WIDTH - PADDLE_WIDTH / 2)
	if not served:
		ball = Vector2(paddle, PADDLE_Y - 3)
		return
	# Pasos cortos para no atravesar un bloque en un fotograma lento.
	var steps := ceili(delta * 120)
	for i in steps:
		if served:
			_advance(delta / steps)


func _advance(delta: float) -> void:
	ball.x += _speed.x * delta
	if _hit_brick():
		_speed.x = -_speed.x
	ball.y += _speed.y * delta
	if _hit_brick():
		_speed.y = -_speed.y
	if ball.x < RADIUS or ball.x > WIDTH - RADIUS:
		_speed.x = absf(_speed.x) if ball.x < RADIUS else -absf(_speed.x)
	if ball.y < RADIUS:
		_speed.y = absf(_speed.y)

	var offset := (ball.x - paddle) / (PADDLE_WIDTH / 2 + RADIUS)
	if _speed.y > 0 and ball.y + RADIUS >= PADDLE_Y and ball.y < PADDLE_Y + 5 and absf(offset) <= 1:
		_speed = Vector2.UP.rotated(offset * 1.05) * _speed.length()
		ball.y = PADDLE_Y - RADIUS
	if ball.y > HEIGHT + 6:
		lives -= 1
		served = false
	if bricks.is_empty():
		level += 1
		bricks = _wall()
		served = false


func _hit_brick() -> bool:
	for brick in bricks:
		var area := Rect2(Vector2(brick) * BRICK + Vector2(0, TOP), BRICK).grow(RADIUS)
		if area.has_point(ball):
			score += (ROWS - brick.y) * 10
			bricks.erase(brick)
			return true
	return false


static func _wall() -> Array[Vector2i]:
	var wall: Array[Vector2i] = []
	for i in COLUMNS * ROWS:
		wall.append(Vector2i(i % COLUMNS, i / COLUMNS))
	return wall
