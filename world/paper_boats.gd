class_name PaperBoats extends Keepsake
## Cuatro barquitos de papel que bajan por la quebrada una y otra vez. Adelante va quien ganó la carrera.

const Style := preload("res://ui/campus_style.gd")
const SPEED := 0.45
## Distancia entre uno y otro, en metros.
const GAP := 1.5

@export var creek: Creek
## Tramo que recorren, en metros desde el inicio del cauce.
@export var from := 36.0
@export var length := 24.0

var _boats: Array[MeshInstance3D] = []
## Al soltarlos ya vienen llegando al puente.
var _time := 12.0


## Los cuatro amigos, con el ganador de primero.
static func order() -> Array:
	var friends := LastSheet.FRIENDS.duplicate()
	for friend: String in LastSheet.FRIENDS:
		if Progress.facts.has("gana_" + friend):
			friends.erase(friend)
			friends.push_front(friend)
	return friends


func _appear() -> void:
	for friend: String in order():
		var g := Maquette.G.new(1)
		QuebradaModel.boat(g, (Style.TINT[friend] as Color).to_html(false))
		var boat := MeshInstance3D.new()
		boat.mesh = g.finish()
		add_child(boat)
		_boats.append(boat)


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	for i in _boats.size():
		var along := fposmod(_time * SPEED - i * GAP, length)
		var at := _on_water(from + along)
		var ahead := _on_water(from + along + 0.5) - at
		_boats[i].global_position = at + Vector3.UP * 0.02 * sin(_time * 1.9 + i)
		_boats[i].rotation = Vector3(0.1 * sin(_time * 1.3 + i * 2), atan2(-ahead.z, ahead.x), 0.06 * sin(_time * 1.7 + i))
		# Entra y sale de escena creciendo, para no aparecer de golpe.
		_boats[i].scale = Vector3.ONE * clampf(minf(along, length - along), 0.01, 1)


func _on_water(offset: float) -> Vector3:
	return creek.to_global(creek.curve.sample_baked(offset))
