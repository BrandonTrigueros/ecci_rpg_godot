@tool
class_name Npc extends AnimatableBody3D
## Persona del mapa: quieta, con un recorrido fijo o paseando por una zona.

const SPEED := 1.5
const HALF := Vector2(0.28, 0.18)
const PERSONAL_SPACE := 0.06
## Si el jugador le corta el paso más de este tiempo, da la vuelta.
const PATIENCE := 1.5
const MAX_REST := 3.0

@export var person: Person:
	set(value):
		person = value
		_show(value.idle if value else 0)
@export_enum("Abajo", "Izquierda", "Derecha", "Arriba") var facing: int = Facing.DOWN:
	set(value):
		facing = value
		_show(person.idle if person else 0)
## Puntos por los que camina sin parar, en celdas desde la esquina de su sala; siempre vuelve al inicio. Tramos rectos.
@export var route: PackedVector2Array
## Zona de la sala por la que pasea al azar, en celdas desde su esquina. Sin tamaño: no pasea.
@export var wander := Rect2()

var home: Marker3D
var steps := PackedVector2Array()
var talking := false

var _floor: Floor
var _sprite: CharacterSprite
var _points: PackedVector2Array = []
var _target := 1
var _step := 1
var _travelled := 0.0
var _blocked := 0.0
var _goal := Vector2.ZERO
var _rest := randf() * MAX_REST


func _ready() -> void:
	_floor = Floor.of(self)
	_sprite = CharacterSprite.new()
	add_child(_sprite, false, INTERNAL_MODE_BACK)
	_show(person.idle if person else 0)
	_points = track_points()
	_goal = place()
	if _floor and _floor.relief:
		global_position.y = _floor.height_at(_goal)


func place() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func body() -> Rect2:
	return body_at(place())


static func body_at(point: Vector2) -> Rect2:
	return Rect2(point - HALF, HALF * 2)


## Recorrido en coordenadas del piso; el primer punto es donde está colocado.
func track_points() -> PackedVector2Array:
	var points: PackedVector2Array = [place()]
	for point in route:
		points.append(point + _corner())
	return points


func wander_area() -> Rect2:
	return Rect2(wander.position + _corner(), wander.size)


## Mira a `point` mientras dura la conversación.
func attend(point: Vector2) -> void:
	talking = true
	facing = Facing.towards(point - place())


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	if talking:
		_show(person.idle)
	elif not steps.is_empty():
		if place().distance_to(steps[0]) < 0.001:
			steps.remove_at(0)
			_show(person.idle)
		elif not _walk(steps[0] - place(), delta):
			_show(person.idle)
	elif wander.has_area():
		_stroll(delta)
	elif _points.size() > 1:
		_advance(delta)


func _advance(delta: float) -> void:
	var to_target := _points[_target] - place()
	if to_target.length() < 0.001:
		_turn_to_next()
		return
	if _walk(to_target, delta):
		_blocked = 0.0
		return
	_blocked += delta
	if _blocked >= PATIENCE:
		_blocked = 0.0
		_step = -_step
		_turn_to_next()


func _turn_to_next() -> void:
	_target = posmod(_target + _step, _points.size())


## Pasea en tramos rectos hacia puntos al azar, con pausas.
func _stroll(delta: float) -> void:
	_rest -= delta
	if _rest > 0:
		_show(person.idle)
		return
	var to_goal := _goal - place()
	if to_goal.length() < 0.001:
		var area := wander_area()
		_goal = place()
		if randf() < 0.7:
			_goal.x = randf_range(area.position.x, area.end.x)
		else:
			_goal.y = randf_range(area.position.y, area.end.y)
		if randf() < 0.3:
			_rest = randf() * MAX_REST
	elif not _walk(to_goal, delta):
		_rest = 0.8
		_goal = place()


## Da un paso hacia `offset`. Devuelve false si el jugador está en medio.
func _walk(offset: Vector2, delta: float) -> bool:
	var here := place()
	var step := offset.limit_length(SPEED * delta)
	facing = Facing.towards(offset)
	var player := Game.player
	if player and (player.place() - here).dot(offset) > 0 and body_at(here + step).grow(PERSONAL_SPACE).intersects(player.feet()):
		_show(person.idle)
		return false
	_travelled += step.length()
	global_position = Vector3(here.x + step.x, _floor.height_at(here + step) if _floor else 0.0, here.y + step.y)
	# Un ciclo completo son dos pasos: unas dos celdas.
	var cycle := person.walk
	_show(cycle[floori(_travelled * cycle.size() / 2.0) % cycle.size()])
	return true


func _corner() -> Vector2:
	var room := get_parent() as Node3D
	return Vector2(room.global_position.x, room.global_position.z)


func _show(column: int) -> void:
	if _sprite:
		_sprite.person = person
		_sprite.show_frame(facing, column)
