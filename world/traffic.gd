@tool
class_name Traffic extends Node3D
## Tráfico de una calle. Cada hijo Path3D es un carril; los carros van de su inicio a su fin.

signal player_hit(push: Vector2)

const MODELS: Array[PackedScene] = [
	preload("res://assets/models/car1_4x2.glb"), preload("res://assets/models/car3_4x2.glb"),
	preload("res://assets/models/taxi_4x2.glb"), preload("res://assets/models/car2_4x2.glb"),
]
const BUS_MODEL := preload("res://assets/models/bus_8x2.glb")
const HALF_LONG := 1.8
const HALF_WIDE := 0.8
const CRUISE := 7.5
const ACCELERATION := 5.0
const BRAKING := 13.0
## Distancia entre centros que se guarda con el carro de adelante.
const GAP := 5.0
## Metros antes del paso peatonal en los que aún da tiempo de frenar.
const SIGHT := 9.0
## Por debajo de esta velocidad un carro no atropella.
const HARMFUL := 2.0
## Distancia entre ejes: unirlos hace que doble sin girar de golpe.
const AXLES := 2.2
const BUS_DISTANCE := 24.0
const BUS_SECONDS := 2.4
const BUS_HALF := 5.4

## Carros por carril.
@export var cars := 2
## Pasos peatonales donde los carros ceden, en coordenadas del piso (x, z).
@export var crossings: Array[Rect2] = []


class Car:
	var node: Node3D
	var lane: Curve3D
	var length: float
	var travelled: float
	var cruise: float
	var speed := CRUISE
	var place := Vector2.ZERO
	var heading := 0.0


var _fleet: Array[Car] = []
var _bus: Node3D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var lanes := find_children("*", "Path3D", false)
	for l in lanes.size():
		var curve := (lanes[l] as Path3D).curve
		for i in cars:
			var car := Car.new()
			car.node = MODELS[(i + l * 2) % MODELS.size()].instantiate()
			car.lane = curve
			car.length = curve.get_baked_length()
			car.travelled = (i + 0.5 * l) * car.length / cars
			car.cruise = _random_cruise()
			_fleet.append(car)
			add_child(car.node)
			_place(car)
			car.node.reset_physics_interpolation()


## El bus llega por el carril más cercano a la parada; termina al detenerse.
func call_bus(stop: Vector2) -> void:
	var lane := _nearest_street(stop)
	var from := stop.x - lane.x * BUS_DISTANCE
	_bus = BUS_MODEL.instantiate()
	add_child(_bus)
	_bus.position = Vector3(from, 0, lane.y)
	_bus.rotation.y = 0.0 if lane.x > 0 else PI
	_bus.reset_physics_interpolation()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_bus, "position:x", stop.x, BUS_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tween.finished


## Sentido (x: 1 o -1) y posición z del carril recto más cercano.
func _nearest_street(stop: Vector2) -> Vector2:
	var best := Vector2(1, INF)
	for path: Path3D in find_children("*", "Path3D", false):
		for i in range(1, path.curve.point_count):
			var a := path.curve.get_point_position(i - 1)
			var b := path.curve.get_point_position(i)
			if is_equal_approx(a.z, b.z) and absf(a.z - stop.y) < absf(best.y - stop.y):
				best = Vector2(signf(b.x - a.x), a.z)
	return best


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not Game.player:
		return
	var busy := _busy_crossings()
	var bus := Rect2(_bus.position.x - BUS_HALF, _bus.position.z - 1, BUS_HALF * 2, 2) if _bus else Rect2()
	if _bus:
		busy.append(bus)
	for car in _fleet:
		var goal := 0.0 if _must_stop(car, busy) else car.cruise
		car.speed = move_toward(car.speed, goal, (ACCELERATION if goal > car.speed else BRAKING) * delta)
		car.travelled += car.speed * delta
		# Quien queda dentro del bus que llega se aparta hacia delante.
		if _bus and bus.has_point(car.place):
			car.travelled += CRUISE * 2 * delta
		if car.travelled > car.length:
			car.travelled = 0.0
			car.cruise = _random_cruise()
			_place(car)
			car.node.reset_physics_interpolation()
		else:
			_place(car)
		if car.speed > HARMFUL and not Game.is_busy() and _body(car).intersects(Game.player.feet()):
			player_hit.emit(Vector2.from_angle(car.heading) * car.speed * 0.7)


func _busy_crossings() -> Array[Rect2]:
	var people: Array[Vector2] = [Game.player.place()]
	for npc in Game.floor_node.npcs:
		people.append(npc.place())
	return crossings.filter(func(crossing: Rect2) -> bool: return people.any(crossing.has_point))


func _must_stop(car: Car, busy: Array[Rect2]) -> bool:
	for other in _fleet:
		if other != car and other.lane == car.lane and fposmod(other.travelled - car.travelled, car.length) < GAP:
			return true
	for crossing in busy:
		if crossing.has_point(car.place):
			continue
		var distance := HALF_LONG
		while distance < HALF_LONG + SIGHT:
			if crossing.has_point(_point(car, car.travelled + distance)):
				return true
			distance += 0.5
	return false


func _place(car: Car) -> void:
	var rear := _point(car, car.travelled - AXLES / 2)
	var front := _point(car, car.travelled + AXLES / 2)
	car.place = (rear + front) / 2
	if rear != front:
		car.heading = (front - rear).angle()
	car.node.position = Vector3(car.place.x, 0, car.place.y)
	car.node.rotation.y = -car.heading


func _point(car: Car, distance: float) -> Vector2:
	var point := car.lane.sample_baked(clampf(distance, 0, car.length))
	return Vector2(point.x, point.z)


func _body(car: Car) -> Rect2:
	var along := Vector2.from_angle(car.heading).abs()
	var half := Vector2(along.x * HALF_LONG + along.y * HALF_WIDE, along.y * HALF_LONG + along.x * HALF_WIDE)
	return Rect2(car.place - half, half * 2)


static func _random_cruise() -> float:
	return CRUISE * randf_range(0.85, 1.15)
