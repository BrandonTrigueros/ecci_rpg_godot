extends PixelScreen
## Consola retro: culebrita y rompebloques en una tele vieja.

## Vidrio de la tele.
const GLASS := Rect2(58, 28, 240, 152)
const FIELD := Vector2(66, 50)
const CELL := 8
const BRICK_COLORS: PackedStringArray = ["#d8483e", "#e9a24a", "#ffd866", "#59b36a", "#54c4d8"]

## "" es el menú; los demás, claves de Progress.records.
var _channel := ""
var _snake := Snake.new()
var _bricks := Bricks.new()
var _elapsed := 0.0
var _noise := 0.4
var _time := 0.0
var _is_record := false


func paint(step: float) -> void:
	_time += step
	_noise = maxf(_noise - step, 0)
	_paint_set()
	match _channel:
		"": _paint_menu()
		"snake": _play_snake(step)
		"bricks": _play_bricks(step)
	_paint_glass()
	if _channel:
		button("Menú", 312, 128, 52, 18, _tune.bind(""), "#5a4a3a")


func _tune(channel: String) -> void:
	_channel = channel
	_snake = Snake.new()
	_bricks = Bricks.new()
	_elapsed = 0.0
	_noise = 0.3
	_is_record = false


func _paint_menu() -> void:
	centered("ECCI-TRON 64", 178, 44, "#ffd866")
	centered("Elige un cartucho", 178, 60, "#8fd6e2")
	button("Culebrita", 98, 82, 160, 22, _tune.bind("snake"))
	button("Rompebloques", 98, 112, 160, 22, _tune.bind("bricks"), "#3d5f96")
	centered("Récords %d y %d" % [Progress.records.get("snake", 0), Progress.records.get("bricks", 0)], 178, 150, "#a9b4c2")
	if fmod(_time, 1) < 0.6:
		centered("Inserta café", 178, 166, "#e9a24a")


func _paint_end(points: int) -> void:
	cover()
	centered("Fin del juego", 178, 66, "#ffd866")
	centered("%d: nuevo récord" % points if _is_record else "Puntos: %d" % points, 178, 82)
	button("Otra vez", 98, 102, 160, 20, _tune.bind(_channel))
	button("Cambiar juego", 98, 128, 160, 20, _tune.bind(""), "#3d5f96")
	primary = "Otra vez"


func _play_snake(step: float) -> void:
	fill("#12261c", FIELD.x, FIELD.y, Snake.COLUMNS * CELL, Snake.ROWS * CELL)
	text("Largo %d" % _snake.body.size(), FIELD.x, GLASS.position.y + 8, "#8fe0a0")
	if not _snake.over:
		for direction in controls().taps:
			_snake.turn(direction)
		_elapsed += step
		while _elapsed > _snake.pace() and not _snake.over:
			_elapsed -= _snake.pace()
			_snake.step()
		if _snake.over:
			_is_record = Progress.score("snake", _snake.score)
	_paint_cell("#d8483e", _snake.food, 1)
	fill("#59b36a", FIELD.x + _snake.food.x * CELL + 4, FIELD.y + _snake.food.y * CELL, 2, 2)
	for i in _snake.body.size():
		_paint_cell("#c8f7a0" if i == 0 else "#59b36a" if i % 2 else "#4a9c5a", _snake.body[i], 0)
	if _snake.over:
		_paint_end(_snake.score)


func _paint_cell(color: String, cell: Vector2i, inset: int) -> void:
	fill(color, FIELD.x + cell.x * CELL + inset, FIELD.y + cell.y * CELL + inset, CELL - inset * 2, CELL - inset * 2)


func _play_bricks(step: float) -> void:
	fill("#131a30", FIELD.x, FIELD.y, Bricks.WIDTH, Bricks.HEIGHT)
	text(str(_bricks.score), FIELD.x, GLASS.position.y + 8, "#ffd866")
	text("Nivel %d" % _bricks.level, FIELD.x + 80, GLASS.position.y + 8, "#8fd6e2")
	for i in _bricks.lives:
		disc("#f6f1e2", FIELD.x + 216 - i * 10, GLASS.position.y + 11, 3)
	if not _bricks.is_over():
		var now := controls()
		hotspot("Lanzar", FIELD.x, FIELD.y, Bricks.WIDTH, Bricks.HEIGHT, _bricks.serve)
		primary = "Lanzar"
		_bricks.update(step, now, now.pointer.x - FIELD.x)
		if _bricks.is_over():
			_is_record = Progress.score("bricks", _bricks.score)
	for brick in _bricks.bricks:
		var left := roundf(brick.x * Bricks.BRICK.x)
		var width := roundf((brick.x + 1) * Bricks.BRICK.x) - left - 1
		var top := FIELD.y + Bricks.TOP + brick.y * Bricks.BRICK.y
		fill(BRICK_COLORS[brick.y], FIELD.x + left, top, width, Bricks.BRICK.y - 1)
		fill("#ffffff40", FIELD.x + left, top, width, 1)
	fill("#f6f1e2", FIELD.x + _bricks.paddle - Bricks.PADDLE_WIDTH / 2, FIELD.y + Bricks.PADDLE_Y, Bricks.PADDLE_WIDTH, 4)
	if _bricks.ball.y < Bricks.HEIGHT:
		fill("#ffd866", FIELD.x + _bricks.ball.x - 2, FIELD.y + _bricks.ball.y - 2, 4, 4)
	if _bricks.is_over():
		_paint_end(_bricks.score)
	elif not _bricks.served:
		centered("%s: lanzar" % InputDevice.key_name("continuar"), 178, 128, "#f6f1e2")


## El mueble, la tele y la consola, con el vidrio todavía apagado.
func _paint_set() -> void:
	fill("#3a4a5e", 0, 0, WIDTH, HEIGHT)
	for x in range(0, WIDTH, 24):
		fill("#34435a", x, 0, 12, HEIGHT)
	fill("#5b3a22", 0, 196, WIDTH, HEIGHT - 196)
	fill("#7d5030", 0, 196, WIDTH, 3)
	panel(36, 10, 338, 188, "#7a4a2c")
	for y in range(16, 194, 9):
		fill("#6b4026", 38, y, 334, 2)
	panel(46, 18, 264, 172, "#2a2f38", true)
	fill("#0b1a1c", GLASS.position.x, GLASS.position.y, GLASS.size.x, GLASS.size.y)
	for i in 2:
		var y := 42 + i * 36
		disc("#0d1119", 338, y, 13)
		disc("#c9b98c", 338, y, 11)
		fill("#5a4a3a", 337, y - 9 + i * 3, 3, 9)
	for y in range(154, 188, 5):
		fill("#1d2230", 318, y, 40, 2)


## Líneas de barrido, brillo y nieve del cambio de canal.
func _paint_glass() -> void:
	for y in range(int(GLASS.position.y), int(GLASS.end.y), 2):
		fill("#00000030", GLASS.position.x, y, GLASS.size.x, 1)
	fill("#ffffff0a", GLASS.position.x, GLASS.position.y + fmod(_time * 40, GLASS.size.y - 14), GLASS.size.x, 14)
	if _noise > 0:
		for i in 900:
			fill("#dfe6ea" if randf() < 0.5 else "#20262e", GLASS.position.x + randf() * (GLASS.size.x - 4), GLASS.position.y + randf() * (GLASS.size.y - 2), 4, 2)
	for corner: Vector2 in [Vector2.ZERO, Vector2(GLASS.size.x - 4, 0), Vector2(0, GLASS.size.y - 4), GLASS.size - Vector2(4, 4)]:
		fill("#2a2f38", GLASS.position.x + corner.x, GLASS.position.y + corner.y, 4, 4)
