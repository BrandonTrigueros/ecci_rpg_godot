class_name OcclusionFader extends Node
## Atenúa lo que tapa al jugador: muros, muebles y letreros. El personaje nunca se vuelve transparente.

const FADED := preload("res://render/world_faded.gdshader")
const FADED_OPACITY := 0.22
const FADE_RATE := 12.0
const HALF_WIDTH := 0.18
const SAMPLE_HEIGHTS: Array[float] = [0.35, 0.8, 1.25]


class Occluder:
	var boxes: Array[Rect2] = []
	var height := 0.0
	var opacity := 1.0
	var meshes: Array[MeshInstance3D] = []


## Copia transparente de cada material, compartida entre objetos.
static var _faded: Dictionary[Material, ShaderMaterial] = {}

var _items: Array[Occluder] = []


var slope := 1.0


func setup(floor_node: Floor, offset: Vector3 = FollowCamera.OFFSET) -> void:
	slope = offset.z / offset.y
	_items.clear()
	for i in floor_node.walls.size():
		_add([floor_node.walls[i].rect], WallBuilder.HEIGHTS[floor_node.walls[i].kind], [floor_node.wall_meshes[i]])
	for label in floor_node.signs:
		_add([label.bounds()], label.top(), [label])
	for prop in floor_node.props:
		# Las escaleras no se atenúan: el personaje camina por encima.
		if prop is Stairs:
			continue
		var meshes := prop.find_children("*", "MeshInstance3D", true, false)
		var bounds := prop.bounds()
		for i in bounds.size():
			bounds[i] = bounds[i].grow(prop.overhang)
		_add(bounds, prop.height, meshes.filter(func(mesh: Node) -> bool: return not mesh.is_in_group("sin_atenuar") and mesh is not Sign))


func update(place: Vector2, height: float, delta: float) -> void:
	var blend := 1 - exp(-FADE_RATE * delta)
	for item in _items:
		var goal := FADED_OPACITY if _obstructs(item, place, height) else 1.0
		if item.opacity == goal:
			continue
		var was_solid := item.opacity == 1.0
		item.opacity = lerpf(item.opacity, goal, blend)
		if absf(goal - item.opacity) < 0.01:
			item.opacity = goal
		if was_solid or item.opacity == 1.0:
			_swap_materials(item)
		for mesh in item.meshes:
			mesh.set_instance_shader_parameter("opacity", item.opacity)


func _add(boxes: Array[Rect2], height: float, meshes: Array) -> void:
	if boxes.is_empty():
		return
	var item := Occluder.new()
	item.boxes = boxes
	item.height = height
	item.meshes.assign(meshes)
	_items.append(item)


## ¿Alguna caja corta la línea entre el personaje y la cámara?
func _obstructs(item: Occluder, place: Vector2, feet: float) -> bool:
	for box in item.boxes:
		if box.end.y <= place.y or box.position.x >= place.x + HALF_WIDTH or box.end.x <= place.x - HALF_WIDTH:
			continue
		for sample in SAMPLE_HEIGHTS:
			var near := maxf(0, box.position.y - place.y)
			var far := minf(box.end.y - place.y, (item.height - feet - sample) * slope)
			if near < far:
				return true
	return false


static func _swap_materials(item: Occluder) -> void:
	for mesh in item.meshes:
		for surface in mesh.mesh.get_surface_count():
			var solid := mesh.mesh.surface_get_material(surface)
			mesh.set_surface_override_material(surface, null if item.opacity == 1.0 else _faded_copy(solid))


static func _faded_copy(solid: Material) -> Material:
	if not _faded.has(solid):
		var copy := solid.duplicate() as ShaderMaterial
		copy.shader = FADED
		_faded[solid] = copy
	return _faded[solid]
