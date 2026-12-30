class_name FoosballMatch
## Reglas del futbolín. El jugador ataca hacia la derecha.

const SIZE := Vector2(240, 110)
const GOALS := 5
const GOAL_HALF := 24.0
const SPACING := 34.0
const TRAVEL := 16.0
const PLAYER_SPEED := 95.0
const RIVAL_SPEED := 38.0
const KICK_SECONDS := 0.18
const RIVAL_REST := 0.55
const KICK_POWER := 270.0
const FRICTION := 0.3

enum Team { PLAYER, RIVAL }


class Rod:
	var x: float
	var team: Team
	var men: int

	func _init(new_x: float, new_team: Team, new_men: int) -> void:
		x = new_x
		team = new_team
		men = new_men


## Varillas de izquierda a derecha.
var rods: Array[Rod] = [
	Rod.new(14, Team.PLAYER, 1), Rod.new(56, Team.RIVAL, 2), Rod.new(98, Team.PLAYER, 3),
	Rod.new(142, Team.RIVAL, 3), Rod.new(184, Team.PLAYER, 2), Rod.new(226, Team.RIVAL, 1),
]
## Todo lo que sigue va por equipo.
var offsets: PackedFloat64Array = [0, 0]
var kicks: PackedFloat64Array = [0, 0]
var score: PackedInt32Array = [0, 0]
## Equipo ganador, o -1 si se sigue jugando.
var winner := -1
var ball := SIZE / 2

var _speed := Vector2.ZERO
var _rest := 0.0
var _still := 0.0


func _init() -> void:
	_kick_off()


func men_of(rod: Rod) -> PackedFloat64Array:
	var result: PackedFloat64Array = []
	for i in rod.men:
		result.append(SIZE.y / 2 + (i - (rod.men - 1) / 2.0) * SPACING + offsets[rod.team])
	return result


func kick() -> void:
	if kicks[Team.PLAYER] == 0:
		kicks[Team.PLAYER] = KICK_SECONDS


## `wanted` es la altura deseada de las varillas, de -1 a 1; NAN si se usan las teclas.
func update(delta: float, axis: float, wanted: float) -> void:
	if winner >= 0:
		return
	_slide(Team.PLAYER, offsets[Team.PLAYER] + axis * PLAYER_SPEED * delta if is_nan(wanted) else wanted * TRAVEL, PLAYER_SPEED * delta)
	_play_rival(delta)
	for team in 2:
		kicks[team] = maxf(kicks[team] - delta, 0)
	var steps := ceili(delta * 180)
	for i in steps:
		if winner < 0:
			_advance(delta / steps)


func _slide(team: Team, wanted: float, limit: float) -> void:
	offsets[team] = move_toward(offsets[team], clampf(wanted, -TRAVEL, TRAVEL), limit)


func _play_rival(delta: float) -> void:
	_rest = maxf(_rest - delta, 0)
	var rod: Rod = null
	for candidate in rods:
		if candidate.team == Team.RIVAL and (not rod or absf(candidate.x - ball.x) < absf(rod.x - ball.x)):
			rod = candidate
	var nearest := INF
	for y in men_of(rod):
		if absf(y - ball.y) < absf(nearest - ball.y):
			nearest = y
	_slide(Team.RIVAL, offsets[Team.RIVAL] + ball.y - nearest, RIVAL_SPEED * delta)
	if _rest == 0 and absf(rod.x - ball.x) <= 8 and absf(nearest - ball.y) <= 7:
		kicks[Team.RIVAL] = KICK_SECONDS
		_rest = RIVAL_REST


func _advance(delta: float) -> void:
	var from_x := ball.x
	_speed *= exp(-FRICTION * delta)
	ball += _speed * delta
	if ball.y < 3 or ball.y > SIZE.y - 3:
		ball.y = clampf(ball.y, 3, SIZE.y - 3)
		_speed.y *= -0.9
	for rod in rods:
		_touch(rod, from_x)
	if ball.x < 3 or ball.x > SIZE.x - 3:
		if absf(ball.y - SIZE.y / 2) < GOAL_HALF:
			_score_goal(Team.RIVAL if ball.x < 3 else Team.PLAYER)
			return
		ball.x = clampf(ball.x, 3, SIZE.x - 3)
		_speed.x *= -0.9
	# Si la bola se queda muerta entre varillas, alguien sacude la mesa.
	_still = _still + delta if _speed.length() < 16 else 0.0
	if _still > 1.2:
		_shake()


func _touch(rod: Rod, from_x: float) -> void:
	var direction := 1 if rod.team == Team.PLAYER else -1
	for y in men_of(rod):
		var offset := ball - Vector2(rod.x, y)
		if kicks[rod.team] > 0 and absf(offset.x) < 9 and absf(offset.y) < 9:
			ball.x = rod.x + direction * 9
			_speed = Vector2(direction * KICK_POWER, offset.y * 13 + randf_range(-15, 15))
		elif _speed.x * direction <= 0 and absf(offset.x) < 5 and absf(offset.y) < 6:
			var side := -1 if from_x < rod.x else 1
			ball.x = rod.x + side * 5
			_speed.x = side * absf(_speed.x) * 0.6


func _score_goal(team: Team) -> void:
	score[team] += 1
	if score[team] == GOALS:
		winner = team
	_kick_off()


func _kick_off() -> void:
	ball = SIZE / 2
	_shake()


func _shake() -> void:
	_still = 0.0
	var direction := Vector2.from_angle(randf() * TAU)
	_speed = direction * 60 + Vector2(signf(direction.x) * 25, 0)
