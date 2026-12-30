@tool
class_name LightShaft extends MeshInstance3D
## Sol que entra por una ventana: el haz y los cuatro vidrios dibujados en el suelo.

const MATERIAL := preload("res://render/light_shaft.tres")
const PANES: Array[Rect2] = [Rect2(0.02, 0.02, 0.45, 0.44), Rect2(0.02, 0.54, 0.45, 0.44), Rect2(0.53, 0.02, 0.45, 0.44), Rect2(0.53, 0.54, 0.45, 0.44)]

static var _shared: ArrayMesh


func _ready() -> void:
	if not _shared:
		_shared = _build()
	mesh = _shared
	material_override = MATERIAL
	cast_shadow = SHADOW_CASTING_SETTING_OFF


static func _build() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_quad(tool, [Vector3(-0.75, 1.65, 0.3), Vector3(0.75, 1.65, 0.3), Vector3(1.75, 0.03, 2.9), Vector3(0.1, 0.03, 2.9)], 0.45, 0.055)
	for pane in PANES:
		var corners: Array[Vector3] = []
		for corner: Vector2 in [pane.position, Vector2(pane.end.x, pane.position.y), pane.end, Vector2(pane.position.x, pane.end.y)]:
			corners.append(Vector3(-0.28 + corner.y * 0.42 + corner.x * 1.55, 0.035, 1.64 + corner.y * 1.26))
		_add_quad(tool, corners, 1.0, 1.0)
	return tool.commit()


## Las dos primeras esquinas reciben el brillo `near`; las otras, `far`.
static func _add_quad(tool: SurfaceTool, corners: Array[Vector3], near: float, far: float) -> void:
	for i: int in [0, 3, 1, 1, 3, 2]:
		tool.set_color(Color(near if i < 2 else far, 0, 0))
		tool.add_vertex(corners[i])
