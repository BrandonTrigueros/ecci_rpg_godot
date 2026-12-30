extends PixelScreen
## Ping pong visto desde el propio lado de la mesa.

const CENTER := 192.0
## Borde cercano y lejano de la mesa: altura en pantalla y medio ancho.
const NEAR_Y := 180.0
const NEAR_HALF := 140.0
const FAR_Y := 84.0
const FAR_HALF := 76.0

var _match := PingPongMatch.new()
var _swing := 0.0
var _rally := 0


func paint(step: float) -> void:
	if _match.winner < 0:
		var now := controls()
		_match.update(step, now.axis.x, (now.pointer.x - CENTER) / NEAR_HALF if now.has_pointer else NAN)
		_swing = 0.16 if _match.rally != _rally else maxf(_swing - step, 0)
		_rally = _match.rally
	_paint_room()
	var rival := _project(_match.paddles[1], 1.06)
	_paint_rival(rival.x, rival.y)
	_paint_table()
	var ball := _match.ball()
	if ball.z > 0.5:
		_paint_ball(ball)
	_paint_net()
	if ball.z <= 0.5:
		_paint_ball(ball)
	_paint_paddle(_project(_match.paddles[0], 0).x, 178 - _swing * 60, "#d8483e", 1)

	panel(132, 4, 120, 20, "#141d2a")
	text("Tú %d" % _match.score[0], 140, 10, "#ffdf9a")
	text("%d Rival" % _match.score[1], 188, 10, "#8fd6e2")
	if _match.rally > 3:
		centered("Peloteo %d" % _match.rally, CENTER, 30, "#f6f1e2")
	if _match.winner < 0:
		if _match.is_serving():
			centered("Mueve la raqueta", CENTER, 128, "#f6f1e2")
		return
	cover()
	centered("¡Ganaste!" if _match.winner == PingPongMatch.Team.PLAYER else "Ganó el rival", CENTER, 84, "#ffd866")
	centered("%d a %d" % [_match.score[0], _match.score[1]], CENTER, 100)
	button("Revancha", 132, 120, 120, 22, _restart)
	primary = "Revancha"


func _restart() -> void:
	_match = PingPongMatch.new()
	_rally = 0


## Punto de la mesa en la pantalla (x, y) y su escala (z): más lejos, más pequeño y más arriba.
static func _project(x: float, depth: float, height := 0.0) -> Vector3:
	var factor := 1 / (1 + depth * (NEAR_HALF / FAR_HALF - 1))
	var t := (1 - factor) / (1 - FAR_HALF / NEAR_HALF)
	return Vector3(CENTER + x * NEAR_HALF * factor, lerpf(NEAR_Y, FAR_Y, t) - height * 110 * factor, factor)


func _paint_room() -> void:
	fill("#4b5d78", 0, 0, WIDTH, 96)
	for x in range(0, WIDTH, 32):
		fill("#43546e", x, 0, 16, 96)
	fill("#2b3548", 0, 92, WIDTH, 4)
	fill("#8a6242", 0, 96, WIDTH, HEIGHT - 96)
	var y := 100
	var gap := 5
	while y < HEIGHT:
		fill("#7a5538", 0, y, WIDTH, 1)
		y += gap
		gap += 2
	panel(24, 20, 64, 40, "#c9a06a")
	for note: Array in [[30, 26, "#f6f1e2"], [52, 28, "#ffd866"], [68, 25, "#8fd6e2"], [36, 42, "#e98a7a"], [58, 43, "#f6f1e2"]]:
		fill(note[2], note[0], note[1], 14, 11)
	panel(306, 18, 46, 44, "#2f6fa0")
	fill("#a9dcec", 309, 21, 40, 38)
	fill("#2b3548", 328, 21, 2, 38)


func _paint_table() -> void:
	for leg: Array in [[-0.88, 0.05, 40], [0.88, 0.05, 40], [-0.88, 0.95, 26], [0.88, 0.95, 26]]:
		var foot := _project(leg[0], leg[1])
		fill("#22272f", foot.x - 3 * foot.z, foot.y, 6 * foot.z, leg[2])
	_paint_plane("#1d6a86", -1, 1)
	fill("#134a5e", CENTER - NEAR_HALF, NEAR_Y + 1, NEAR_HALF * 2, 6)
	_paint_plane("#f3ecd8", -1, -0.975)
	_paint_plane("#f3ecd8", 0.975, 1)
	_paint_plane("#d9e4e4", -0.008, 0.008)
	fill("#f3ecd8", CENTER - NEAR_HALF, NEAR_Y - 2, NEAR_HALF * 2, 2)
	fill("#f3ecd8", CENTER - FAR_HALF, FAR_Y, FAR_HALF * 2, 1)


## Franja de la mesa entre dos posiciones a lo ancho, fila por fila.
func _paint_plane(color: String, left: float, right: float) -> void:
	for y in range(int(FAR_Y), int(NEAR_Y) + 1):
		var half := lerpf(FAR_HALF, NEAR_HALF, (y - FAR_Y) / (NEAR_Y - FAR_Y))
		fill(color, CENTER + left * half, y, maxf((right - left) * half, 1), 1)


func _paint_net() -> void:
	var middle := _project(0, 0.5)
	var half := NEAR_HALF * middle.z * 1.06
	var tall := 14
	var x := -half
	while x < half:
		fill("#e4e9ec66", CENTER + x, middle.y - tall, 1, tall)
		x += 4
	for row in range(3, tall, 4):
		fill("#e4e9ec55", CENTER - half, middle.y - tall + row, half * 2, 1)
	fill("#f6f1e2", CENTER - half, middle.y - tall - 1, half * 2, 2)
	for side: int in [-1, 1]:
		fill("#1d2230", CENTER + side * half - 1, middle.y - tall - 2, 3, tall + 6)


func _paint_ball(ball: Vector3) -> void:
	var at := _project(ball.x, ball.z, ball.y)
	var shadow := _project(ball.x, ball.z)
	var radius := maxi(roundi(5 * at.z), 2)
	fill("#00000055", shadow.x - radius, shadow.y - 1, radius * 2, 2)
	disc("#1d2230", at.x, at.y, radius + 1)
	disc("#fff6e0", at.x, at.y, radius)
	fill("#ffffff", at.x - radius / 2.0, at.y - radius / 2.0, 2, 2)


func _paint_paddle(x: float, y: float, color: String, factor: float) -> void:
	var radius := roundi(15 * factor)
	fill("#1d2230", x - 4 * factor, y + radius - 2, 8 * factor, 18 * factor)
	fill("#b57a45", x - 3 * factor, y + radius - 2, 6 * factor, 17 * factor)
	disc("#1d2230", x, y, radius + 1)
	disc(color, x, y, radius)
	disc("#ffffff22", x - radius / 4.0, y - radius / 4.0, roundi(radius / 2.0))


func _paint_rival(x: float, y: float) -> void:
	var top := y - 46
	fill("#1d2230", x - 15, top + 22, 30, 30)
	fill("#3f8f6a", x - 14, top + 23, 28, 29)
	fill("#357a5a", x - 14, top + 38, 28, 3)
	fill("#1d2230", x - 10, top, 20, 23)
	fill("#e8b48a", x - 9, top + 4, 18, 18)
	fill("#3a2a22", x - 10, top, 20, 7)
	fill("#3a2a22", x - 10, top + 6, 3, 6)
	for eye: int in [-5, 3]:
		fill("#1d2230", x + eye, top + 11, 2, 3)
	fill("#a8604a", x - 2, top + 18, 5, 1)
	fill("#e8b48a", x + 11, top + 30, 8, 5)
	_paint_paddle(x + 21, top + 24, "#2f6fc4", 0.55)
