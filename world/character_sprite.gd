@tool
class_name CharacterSprite extends MeshInstance3D
## Dibuja a una persona sobre un plano vertical.

const SHADER := preload("res://render/character.gdshader")
const ROWS := 4
## Plano estirado: en pantalla equivale a uno que mira a la cámara, pero no se hunde en los muros de atrás.
const HEIGHT := 1.512

var person: Person:
	set(value):
		person = value
		_material.set_shader_parameter("sheet", person.sheet if person else null)

var _material := ShaderMaterial.new()


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, HEIGHT)
	quad.center_offset = Vector3(0, HEIGHT / 2, 0)
	mesh = quad
	_material.shader = SHADER
	material_override = _material


func show_frame(facing: int, column: int) -> void:
	if person:
		var size := Vector2(1.0 / person.columns(), 1.0 / ROWS)
		_material.set_shader_parameter("frame", Vector4(column * size.x, facing * size.y, size.x, size.y))


## El propio jugador se ve aunque esté en una sala a oscuras.
func set_always_visible(value: bool) -> void:
	_material.set_shader_parameter("always_visible", value)
