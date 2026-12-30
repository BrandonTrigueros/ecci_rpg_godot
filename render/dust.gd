class_name Dust extends MultiMeshInstance3D
## Polvo en el aire que acompaña al jugador.

const MOTES := 90
const SPREAD := Vector3(24, 2.6, 17)

var _time := 0.0


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.016, 0.022)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad
	multimesh.instance_count = MOTES
	for i in MOTES:
		var place := Vector3(randf() - 0.5, randf(), randf() - 0.5) * SPREAD
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, place))


func follow(point: Vector3, delta: float) -> void:
	_time += delta
	position = Vector3(point.x + sin(_time * 0.21) * 0.8, sin(_time * 0.37) * 0.12, point.z + cos(_time * 0.17) * 0.8)
