class_name Player extends CharacterBody3D
## El personaje que se maneja.

const SPEED := 4.0
const FRAMES_PER_SECOND := 8.0
## Semiejes de la caja de los pies.
const FEET := Vector2(0.2, 0.13)
const TUMBLE_SECONDS := 0.7

var person: Person:
	set(value):
		person = value
		sprite.person = value
		_show(value.idle)
var facing: int = Facing.DOWN
## Piso en el que está: da la altura de las escaleras.
var floor_node: Floor
var boost_speed := 1.0
var boost_left := 0.0

var _posed := false
var _walk_time := 0.0
var _tumble := 0.0
var _push := Vector2.ZERO

@onready var sprite: CharacterSprite = $Sprite


func _ready() -> void:
	sprite.set_always_visible(true)


func place() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func feet() -> Rect2:
	return Rect2(place() - FEET, FEET * 2)


## Altura del suelo bajo los pies: terreno, escalera o puente.
func height() -> float:
	return floor_node.height_at(place()) if floor_node else 0.0


func put(at: Vector3, new_facing: int) -> void:
	global_position = Vector3(at.x, 0, at.z)
	global_position.y = height()
	facing = new_facing
	_walk_time = 0.0
	_tumble = 0.0
	_push = Vector2.ZERO
	_show(person.idle)
	_place_sprite()
	reset_physics_interpolation()


func speed_up(speed: float, seconds: float) -> void:
	boost_speed = speed
	boost_left = seconds


## Sale volando empujado por un carro; termina cuando cae.
func be_hit(push: Vector2) -> void:
	_push = push
	await get_tree().create_timer(TUMBLE_SECONDS).timeout


func _physics_process(delta: float) -> void:
	if _push != Vector2.ZERO:
		_tumble = minf(_tumble + delta / TUMBLE_SECONDS, 1.0)
		_slide(_push * (1.0 if _tumble < 1.0 else 0.0))
	elif not Game.is_busy():
		_walk(Input.get_vector("izquierda", "derecha", "arriba", "abajo"), delta)
	_place_sprite()


func _walk(input: Vector2, delta: float) -> void:
	boost_left = maxf(boost_left - delta, 0.0)
	if input == Vector2.ZERO:
		_walk_time = 0.0
		_show(person.idle)
		return
	_slide(input * SPEED * (boost_speed if boost_left > 0 else 1.0))
	facing = _next_facing(input)
	_show(person.walk[floori(_walk_time * FRAMES_PER_SECOND) % person.walk.size()])
	_walk_time += delta


func _slide(speed: Vector2) -> void:
	velocity = Vector3(speed.x, 0, speed.y)
	move_and_slide()
	# La física es plana: el cuerpo es una columna y el terreno solo cambia su altura.
	global_position.y = height()


## En diagonal conserva la dirección actual si sigue pulsada, para que el dibujo no parpadee.
func _next_facing(input: Vector2) -> int:
	if absf(input.x) > 0.35 and absf(input.y) > 0.35 and Facing.VECTORS[facing].dot(input) > 0:
		return facing
	return Facing.towards(input)


func face(point: Vector3) -> void:
	facing = Facing.towards(Vector2(point.x, point.z) - place())
	_show(person.idle)


func pose_at(marker: Marker3D, prop: Prop) -> void:
	_posed = true
	sprite.global_position = marker.global_position
	var front := prop.global_basis.z * (1 if prop.sit_forward else -1)
	facing = Facing.towards(Vector2(front.x, front.z))
	_show(person.idle)


func end_pose(previous: int) -> void:
	_posed = false
	sprite.position = Vector3.ZERO
	facing = previous
	_show(person.idle)
	_place_sprite()


func _place_sprite() -> void:
	if _posed:
		return
	sprite.position.y = sin(_tumble * PI) * 1.4 + _tumble * 0.3
	sprite.rotation.z = -_tumble * PI * 1.5


func _show(column: int) -> void:
	sprite.show_frame(facing, column)
