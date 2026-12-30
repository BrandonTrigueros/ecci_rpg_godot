extends PixelScreen
## Futbolín.

const FIELD := Vector2(72, 44)
const COLORS: PackedStringArray = ["#d8483e", "#2f6fc4"]
## Recorrido del puntero que lleva las varillas de un tope al otro.
const REACH := 45.0

var _match := FoosballMatch.new()


func paint(step: float) -> void:
	if _match.winner < 0:
		var now := controls()
		hotspot("Patear", 0, 26, WIDTH, HEIGHT - 26, _match.kick)
		primary = "Patear"
		_match.update(step, now.axis.y, clampf((now.pointer.y - FIELD.y - FoosballMatch.SIZE.y / 2) / REACH, -1, 1) if now.has_pointer else NAN)
	_paint_table()
	var ball := FIELD + _match.ball
	fill("#00000055", ball.x - 2, ball.y + 3, 6, 2)
	disc("#1d2230", ball.x, ball.y, 4)
	disc("#fff6e0", ball.x, ball.y, 3)
	for rod in _match.rods:
		_paint_rod(rod)

	panel(122, 2, 140, 18, "#141d2a")
	text("Tú %d" % _match.score[0], 130, 7, "#ff9a8a")
	text("%d Rival" % _match.score[1], 200, 7, "#8fc0ff")
	if _match.winner < 0:
		centered("Arriba/abajo: mover   %s: patear" % InputDevice.key_name("continuar"), 192, 202, "#e8dcc0")
		return
	cover()
	centered("¡Ganaste!" if _match.winner == FoosballMatch.Team.PLAYER else "Ganó el rival", 192, 84, "#ffd866")
	centered("%d a %d" % [_match.score[0], _match.score[1]], 192, 100)
	button("Revancha", 132, 120, 120, 22, func() -> void: _match = FoosballMatch.new())
	primary = "Revancha"


func _paint_rod(rod: FoosballMatch.Rod) -> void:
	var x := FIELD.x + rod.x
	var offset := _match.offsets[rod.team]
	var is_player := rod.team == FoosballMatch.Team.PLAYER
	fill("#00000033", x + 2, FIELD.y, 3, FoosballMatch.SIZE.y)
	fill("#c7d0d6", x - 1, 22 + offset, 3, 156)
	fill("#f6fafc", x - 1, 22 + offset, 1, 156)
	panel(x - 5, (172 if is_player else 14) + offset, 11, 18, COLORS[rod.team])
	var kick := 0
	if _match.kicks[rod.team] > 0:
		kick = 5 if is_player else -5
	for y in _match.men_of(rod):
		_paint_man(x, FIELD.y + y, COLORS[rod.team], kick)


func _paint_man(x: float, y: float, color: String, kick: int) -> void:
	if kick:
		fill("#1d2230", x + mini(kick, 0) - 2, y - 3, 5 + absi(kick), 6)
	fill("#1d2230", x - 4, y - 7, 9, 14)
	fill(color, x - 3, y - 6, 7, 12)
	fill("#ffffff40", x - 3, y - 6, 7, 2)
	disc("#1d2230", x, y, 3)
	disc("#e8b48a", x, y, 2)


func _paint_table() -> void:
	var wide := FoosballMatch.SIZE.x
	var tall := FoosballMatch.SIZE.y
	var goal := FoosballMatch.GOAL_HALF
	fill("#5a4a4e", 0, 0, WIDTH, HEIGHT)
	for x in range(0, WIDTH, 48):
		for y in range(0 if (x / 48) % 2 else 24, HEIGHT, 48):
			fill("#54454a", x, y, 48, 24)
	panel(FIELD.x - 22, FIELD.y - 14, wide + 44, tall + 28, "#8a5a34")
	fill("#a9713f", FIELD.x - 20, FIELD.y - 12, wide + 40, 3)
	fill("#1d2230", FIELD.x - 1, FIELD.y - 1, wide + 2, tall + 2)
	for i in 8:
		fill("#2f8f4e" if i % 2 else "#34985a", FIELD.x + i * 30, FIELD.y, 30, tall)
	var middle := FIELD.y + tall / 2
	for x: float in [FIELD.x - 12, FIELD.x + wide]:
		fill("#12161d", x, middle - goal, 12, goal * 2)
	var line := "#e9f3e4"
	fill(line, FIELD.x + wide / 2, FIELD.y, 1, tall)
	for i in 48:
		var point := Vector2(FIELD.x + wide / 2, middle) + Vector2.from_angle(i * PI / 24) * 18
		fill(line, point.x, point.y, 1, 1)
	for x: float in [FIELD.x, FIELD.x + wide - 26]:
		fill(line, x, middle - 32, 26, 1)
		fill(line, x, middle + 32, 26, 1)
	fill(line, FIELD.x + 26, middle - 32, 1, 65)
	fill(line, FIELD.x + wide - 26, middle - 32, 1, 65)
