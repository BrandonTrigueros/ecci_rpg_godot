@tool
class_name Floor extends Node3D
## Un piso o un lugar. Salas, puertas, muebles y personas son nodos que se editan a mano;
## los muros, el suelo y las colisiones del contorno se generan a partir de ellos.

const OUTDOOR_MARGIN := 20
const WALL_MODELS: Dictionary[WallBuilder.Kind, PackedScene] = {
	WallBuilder.Kind.TALL: preload("res://assets/models/wall_1x1.glb"),
	WallBuilder.Kind.LOW: preload("res://assets/models/lowWall_1x1.glb"),
	WallBuilder.Kind.SIDE: preload("res://assets/models/sideWall_1x1.glb"),
}

@export var title := ""
## Terreno que rodea el edificio; con "none" se ve oscuro.
@export_enum("none", "grass", "plaza", "sidewalk") var outdoor := "none"
## Dentro de un edificio la luz es de lámpara; fuera, de sol.
@export var indoor := true
## Dirección artística: luz por hora, aire, humedad y encuadre. Vacío usa el interior o el campus.
@export var look: ArtProfile
@export_tool_button("Regenerar muros y suelos") var _rebuild_button := rebuild

var rooms: Array[Room] = []
var doorways: Array[Doorway] = []
var portals: Array[Portal] = []
var props: Array[Prop] = []
## Objetos con los que se puede interactuar.
var usable: Array[Prop] = []
var stairs: Array[Stairs] = []
var terraces: Array[Terrace] = []
var creeks: Array[Creek] = []
var trails: Array[Trail] = []
## Alturas del terreno; null si todo el piso es plano.
var relief: Relief
var signs: Array[Sign] = []
var npcs: Array[Npc] = []
var traffic: Traffic
var walls: Array[WallBuilder.Piece] = []
## Malla de cada pieza de `walls`, en el mismo orden.
var wall_meshes: Array[MeshInstance3D] = []
## Muros generados.
var outline: Array[Rect2] = []
## Cajas invisibles por donde no se camina: bordes del piso, cortes, pendientes fuertes y agua.
var cuts: Array[Rect2] = []

## Capa de charcos de cada sala al aire libre.
var puddles: Array[MeshInstance3D] = []

var _generated: Node3D
var _seen := 0


func _ready() -> void:
	FinishSet.apply()
	rebuild()
	if Engine.is_editor_hint():
		# En el editor, mover una puerta o cambiar una sala rehace los muros al momento.
		var timer := Timer.new()
		timer.timeout.connect(_rebuild_if_changed)
		add_child(timer, false, Node.INTERNAL_MODE_BACK)
		timer.start(0.5)


func rebuild() -> void:
	_collect()
	if _generated:
		_generated.free()
	_generated = Node3D.new()
	_generated.name = "Generado"
	add_child(_generated, false, Node.INTERNAL_MODE_BACK)
	if rooms.is_empty():
		return
	_build_relief()
	for prop in props:
		if prop is Thicket:
			prop.grow(self)
	_build_walls()
	_build_ground()
	_seen = _signature()


func art() -> ArtProfile:
	return look if look else load(ArtProfile.INTERIOR if indoor else ArtProfile.CAMPUS) as ArtProfile


func room_at(point: Vector2) -> Room:
	for room in rooms:
		if room.rect().has_point(Vector2i(point.floor())):
			return room
	return null


## Baldosa de una celda; fuera de las salas, la de los alrededores.
func tile_at(cell: Vector2i) -> String:
	for room in rooms:
		if room.rect().has_point(cell):
			return room.tile_at(cell)
	return outdoor


## Tierra o zacate donde puede crecer algo: ni pavimento, ni sendero, ni agua, ni gradas.
func can_grow(point: Vector2) -> bool:
	return tile_at(Vector2i(point.floor())) in CampusTiles.SOFT \
			and not trails.any(func(trail: Trail) -> bool: return trail.is_near(point, 0.25)) \
			and not creeks.any(func(creek: Creek) -> bool: return creek.is_near(point)) \
			and not stairs.any(func(item: Stairs) -> bool: return item.covers(point))


func portal_at(point: Vector2) -> Portal:
	for portal in portals:
		if portal.contains(point):
			return portal
	return null


func find_portal(id: String) -> Portal:
	for portal in portals:
		if portal.name == id:
			return portal
	return null


## Altura del suelo que se pisa: una escalera, un puente o el terreno.
func height_at(point: Vector2) -> float:
	for item in stairs:
		if item.covers(point):
			return item.height_at(point)
	return relief.height_at(point) if relief else 0.0


## Apoya un objeto en el punto más bajo de su base, para que nunca flote.
func settle(prop: Prop) -> void:
	var lowest := height_at(Vector2(prop.global_position.x, prop.global_position.z))
	for outline_points in prop.outlines():
		for point in outline_points:
			lowest = minf(lowest, height_at(point))
	prop.global_position.y = lowest


## Piso al que pertenece un nodo.
static func of(node: Node) -> Floor:
	while node and node is not Floor:
		node = node.get_parent()
	return node


## Salas a cada lado de una puerta (null si da a la calle).
func rooms_of(doorway: Doorway) -> Array[Room]:
	var sides := doorway.sides(0.5)
	return [room_at(sides[0]), room_at(sides[1])]


## Límites de todas las salas, en celdas.
func bounds() -> Rect2i:
	var area := rooms[0].rect()
	for room in rooms:
		area = area.merge(room.rect())
	return area


func _collect() -> void:
	rooms.clear()
	doorways.clear()
	portals.clear()
	props.clear()
	usable.clear()
	stairs.clear()
	terraces.clear()
	creeks.clear()
	trails.clear()
	signs.clear()
	npcs.clear()
	traffic = null
	_collect_from(self)
	for course: Course in creeks + trails:
		course.prepare()


func _collect_from(node: Node) -> void:
	for child in node.get_children():
		if child is Room: rooms.append(child)
		elif child is Doorway: doorways.append(child)
		elif child is Portal: portals.append(child)
		elif child is Sign: signs.append(child)
		elif child is Npc: npcs.append(child)
		elif child is Traffic: traffic = child
		elif child is Terrace: terraces.append(child)
		elif child is Creek: creeks.append(child)
		elif child is Trail: trails.append(child)
		elif child is Prop:
			props.append(child)
			if child.prompt != "": usable.append(child)
			if child is Stairs: stairs.append(child)
		_collect_from(child)


## Un piso sin desniveles ni quebradas no gasta nada en esto.
func _build_relief() -> void:
	relief = null
	cuts.clear()
	var uneven := rooms.any(func(room: Room) -> bool: return room.sloped or room.position.y != 0.0)
	if not uneven and terraces.is_empty() and creeks.is_empty():
		return
	relief = Relief.new(rooms, terraces, creeks, bounds())
	for item in stairs:
		if item is Steps:
			item.fit(relief)
	relief.dig(stairs)
	cuts = relief.barriers(rooms, stairs)
	for prop in props:
		if prop.grounded and prop is not Stairs and prop is not Thicket:
			settle(prop)
	for npc in npcs:
		npc.global_position.y = height_at(npc.place())


func _build_walls() -> void:
	var modules := props.filter(func(prop: Prop) -> bool: return prop.wall_width > 0)
	var builder := WallBuilder.new(rooms, doorways, modules)
	walls = builder.pieces
	outline = builder.colliders
	cuts.append_array(builder.borders)
	wall_meshes.clear()
	var models: Dictionary[WallBuilder.Kind, Mesh] = {}
	for kind in WALL_MODELS:
		var model := WALL_MODELS[kind].instantiate()
		models[kind] = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		model.free()
	for piece in walls:
		var wall := MeshInstance3D.new()
		wall.mesh = models[piece.kind]
		wall.position = piece.position
		wall.scale = piece.scale
		wall_meshes.append(wall)
		_generated.add_child(wall)

	var body := StaticBody3D.new()
	for rect: Rect2 in outline + cuts:
		var box := BoxShape3D.new()
		box.size = Vector3(rect.size.x, 2, rect.size.y)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(rect.get_center().x, 1, rect.get_center().y)
		body.add_child(shape)
	_generated.add_child(body)


func _build_ground() -> void:
	puddles.clear()
	var holes: Array[Rect2] = []
	for item in stairs:
		if item.hole.has_area():
			holes.append(item.hole_rect())
	var trees: Array[Prop] = props.filter(func(prop: Prop) -> bool: return not prop.litter.is_empty())
	for room in rooms:
		var own := holes.filter(func(hole: Rect2) -> bool: return Rect2(room.rect()).intersects(hole))
		var bases: Array[Rect2] = []
		if not indoor:
			for prop in props:
				if prop.get_parent() == room and prop.height > 0.22:
					bases.append_array(prop.bounds())
		var ground := GroundPainter.create(room.rect(), tile_at, own, GroundPainter.TILE_PIXELS, bases, trees, trails, relief)
		_generated.add_child(ground)
		if not indoor:
			puddles.append(GroundPainter.flood(ground))
			_generated.add_child(puddles[-1])
		if room.wildflowers:
			_grow_grass(room)
	if relief:
		_generated.add_child(TerrainMesh.cuts(relief, self))
		_generated.add_child(TerrainMesh.water(relief, creeks))
	if outdoor != "none":
		var around: MeshInstance3D = GroundPainter.create(bounds().grow(OUTDOOR_MARGIN), func(_cell: Vector2i) -> String: return outdoor, [], 16, [], [], trails, relief, bounds())
		# Sin relieve pasa por debajo de las salas; con relieve ya viene recortado.
		around.position.y = 0.0 if relief else -0.03
		_generated.add_child(around)


func _grow_grass(room: Room) -> void:
	var cells: Array[Vector2i] = []
	for x in room.size.x:
		for z in room.size.y:
			var cell := Vector2i(x,z) + room.rect().position
			if room.tile_at(cell) == "grass":
				cells.append(cell)
	if cells.is_empty():
		return
	var g := Flora.G.new(1981)
	Flora.meadow(g, self, cells)
	var patch := MeshInstance3D.new()
	patch.mesh = g.finish()
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_generated.add_child(patch)


func _rebuild_if_changed() -> void:
	FinishSet.apply()
	_collect()
	if _signature() != _seen:
		rebuild()


## Resumen de todo lo que afecta a muros y suelos.
func _signature() -> int:
	var parts: Array = [outdoor,indoor]
	for room in rooms:
		parts.append([room.rect(), room.position.y, room.sloped, room.tile, room.open_air, room.wildflowers, room.lawns.hash(), room.tile_overrides.hash()])
	for terrace in terraces:
		parts.append([terrace.rect(), terrace.global_position.y])
	for creek in creeks:
		parts.append([creek.transform, creek.width, creek.depth, creek.curve.get_baked_points()])
	for trail in trails:
		parts.append([trail.transform, trail.width, trail.tile, trail.curve.get_baked_points()])
	for doorway in doorways:
		parts.append(doorway.line())
	for prop in props:
		if not indoor or prop.wall_width > 0 or prop is Stairs:
			parts.append(prop.global_transform)
		if prop is Thicket:
			parts.append([prop.size, prop.species, prop.density, prop.solid, prop.mix])
		if prop is Steps:
			parts.append([prop.shape, prop.width, prop.length, prop.core, prop.arch, prop.railing])
	return hash(parts)
