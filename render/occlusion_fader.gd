class_name OcclusionFader extends Node
## Atenúa lo que tapa al jugador: muros, muebles y letreros. El personaje nunca se vuelve transparente.

const FADED := preload("res://render/world_faded.gdshader")
const FADED_OPACITY := 0.22
const FADE_RATE := 12.0
const HALF_WIDTH := 0.18
const SAMPLE_HEIGHTS: Array[float] = [0.35, 0.8, 1.25]


class Occluder:
	var boxes: Array[Rect2] = []
	## Alturas entre las que tapa: la copa de un árbol alto no llega al suelo.
	var base := 0.0
	var top := 0.0
	var opacity := 1.0
	var meshes: Array[MeshInstance3D] = []


## Copia transparente de cada material, compartida entre objetos.
static var _faded: Dictionary[Material, ShaderMaterial] = {}

var slope := 1.0
var _items: Array[Occluder] = []


func setup(floor_node: Floor, offset: Vector3 = FollowCamera.OFFSET) -> void:
	slope = offset.z / offset.y
	_items.clear()
	for i in floor_node.walls.size():
		_add([floor_node.walls[i].rect], 0, WallBuilder.HEIGHTS[floor_node.walls[i].kind], [floor_node.wall_meshes[i]])
	for label in floor_node.signs:
		_add([label.bounds()], label.bottom(), label.top(), [label])
	for prop in floor_node.props:
		# Las escaleras no se atenúan: el personaje camina por encima.
		if prop is Stairs:
			continue
		if prop is Thicket:
			for patch: Thicket.Patch in prop.patches:
				if patch.top - patch.base > Thicket.LOW:
					_add([patch.area], patch.base, patch.top, [patch.mesh])
			continue
		var meshes := prop.find_children("*", "MeshInstance3D", true, false).filter(
				func(mesh: Node) -> bool: return not mesh.is_in_group("sin_atenuar") and mesh is not Sign)
		var bounds := prop.bounds()
		var wide: Array[Rect2] = []
		for box in bounds:
			wide.append(box.grow(prop.overhang))
		var base := prop.global_position.y
		if prop.canopy > 0:
			var crown := meshes.filter(func(mesh: Node) -> bool: return mesh.name == "Copa")
			_add(wide, base + prop.canopy, base + prop.height, crown)
			_add(bounds, base, base + prop.canopy, meshes.filter(func(mesh: Node) -> bool: return mesh not in crown))
		else:
			_add(wide, base, base + prop.height, meshes)


## `feet` es la altura absoluta del suelo que pisa el personaje.
func update(place: Vector2, feet: float, delta: float) -> void:
	var blend := 1 - exp(-FADE_RATE * delta)
	for item in _items:
		var goal := FADED_OPACITY if _obstructs(item, place, feet) else 1.0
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


## Objetos altos que tapan la cara de quien está en ese punto. Lo usa el validador de mapas.
func covering(place: Vector2, feet: float) -> Array[Node]:
	var result: Array[Node] = []
	for item in _items:
		if item.top - feet > SAMPLE_HEIGHTS[-1] + 0.4 and _obstructs(item, place, feet):
			result.append(item.meshes[0])
	return result


func _add(boxes: Array[Rect2], base: float, top: float, meshes: Array) -> void:
	if boxes.is_empty() or meshes.is_empty():
		return
	var item := Occluder.new()
	item.boxes = boxes
	item.base = base
	item.top = top
	item.meshes.assign(meshes)
	_items.append(item)


## ¿Alguna caja corta la línea entre el personaje y la cámara?
func _obstructs(item: Occluder, place: Vector2, feet: float) -> bool:
	for box in item.boxes:
		if box.end.y <= place.y or box.position.x >= place.x + HALF_WIDTH or box.end.x <= place.x - HALF_WIDTH:
			continue
		for sample in SAMPLE_HEIGHTS:
			var near := maxf(maxf(0, box.position.y - place.y), (item.base - feet - sample) * slope)
			var far := minf(box.end.y - place.y, (item.top - feet - sample) * slope)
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
