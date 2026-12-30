class_name PingPongMatch
## Reglas del ping pong: x va de -1 a 1 a lo ancho y la profundidad de 0 (jugador) a 1 (rival).

enum Team { PLAYER, RIVAL }

const POINTS := 7
const REACH := 0.24
const PLAYER_SPEED := 2.6
const RIVAL_SPEED := 0.95
const SERVE_SECONDS := 0.9
## Momento del vuelo en que la bola pica en la mesa.
const BOUNCE := 0.62

## Posición de cada raqueta, por lado.
var paddles: PackedFloat64Array = [0, 0]
var score: PackedInt32Array = [0, 0]
## Lado ganador, o -1 si se sigue jugando.
var winner := -1
var rally := 0

## Quien golpeó por última vez.
var _from := Team.PLAYER
var _start := 0.0
var _target := 0.0
var _time := 0.0
var _wait := SERVE_SECONDS
var _aim := 0.0


func is_serving() -> bool:
	return _wait > 0


## x, altura y profundidad de la bola.
func ball() -> Vector3:
	if is_serving():
		return Vector3(paddles[_from], 0.3, 0.0 if _from == Team.PLAYER else 1.0)
	var t := _time / _duration()
	var hop := t / BOUNCE if t < BOUNCE else (t - BOUNCE) / (1 - BOUNCE)
	var arc := 4 * hop * (1 - hop)
	var height := 0.3 * (1 - hop) + arc * 0.3 if t < BOUNCE else arc * 0.22 + hop * 0.2
	return Vector3(lerpf(_start, _target, t), height, t if _from == Team.PLAYER else 1 - t)


## `wanted` es la posición deseada de la raqueta; NAN si se usan las teclas.
func update(delta: float, axis: float, wanted: float) -> void:
	if winner >= 0:
		return
	paddles[Team.PLAYER] = clampf(paddles[Team.PLAYER] + axis * PLAYER_SPEED * delta if is_nan(wanted) else wanted, -1, 1)
	var goal := _target + _aim if _from == Team.PLAYER and not is_serving() else 0.0
	paddles[Team.RIVAL] = move_toward(paddles[Team.RIVAL], goal, RIVAL_SPEED * delta)
	if is_serving():
		_wait -= delta
		if not is_serving():
			_hit(_from, randf_range(-0.6, 0.6))
		return
	_time += delta
	if _time < _duration():
		return
	var receiver := Team.RIVAL if _from == Team.PLAYER else Team.PLAYER
	var offset := (_target - paddles[receiver]) / REACH
	if absf(offset) > 1:
		_score_point(_from)
		return
	rally += 1
	# Golpear con el borde de la raqueta abre el ángulo.
	_hit(receiver, offset * 0.95 if receiver == Team.PLAYER else randf_range(-0.9, 0.9))


func _duration() -> float:
	return maxf(0.55, 1.15 - rally * 0.045)


func _hit(from: Team, target: float) -> void:
	_from = from
	_start = paddles[from]
	_target = clampf(target, -1, 1)
	_time = 0.0
	_wait = 0.0
	# El rival se cansa: cuanto más largo el peloteo, peor apunta.
	_aim = randf_range(-0.5, 0.5) * (0.4 + rally * 0.045)


func _score_point(side: Team) -> void:
	score[side] += 1
	rally = 0
	_wait = SERVE_SECONDS
	_from = side
	if score[side] == POINTS:
		winner = side
