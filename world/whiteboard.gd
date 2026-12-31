@tool
class_name Whiteboard extends Prop
## Pizarra: muestra lo último que se dibujó en ella.

const SIZE := Vector2(3.8, 0.93)
const PLACE := Vector3(0, 1.095, 0.245)
const SHADER := preload("res://render/world.gdshader")

## Identificador permanente y único, aunque se mueva de sala.
@export var board_id := ""

var _drawing: MeshInstance3D


func _ready() -> void:
	if not Engine.is_editor_hint() and Progress.boards.has(key()):
		show_drawing(load_drawing())


## Identifica la pizarra en la partida.
func key() -> String:
	return board_id


func load_drawing() -> Image:
	var picture := Image.new()
	if Progress.boards.has(key()):
		picture.load_png_from_buffer(Progress.boards[key()])
	return picture


## La imagen debe traer el fondo de la pizarra: tapa los garabatos que trae el modelo.
func show_drawing(picture: Image) -> void:
	if not _drawing:
		var quad := QuadMesh.new()
		quad.size = SIZE
		quad.material = ShaderMaterial.new()
		(quad.material as ShaderMaterial).shader = SHADER
		_drawing = MeshInstance3D.new()
		_drawing.mesh = quad
		_drawing.position = PLACE
		add_child(_drawing)
	(_drawing.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("albedo_map", ImageTexture.create_from_image(picture))
