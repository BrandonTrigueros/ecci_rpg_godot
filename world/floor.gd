@tool
class_name Floor extends Node3D
## Un piso o un lugar. Salas, puertas, muebles y personas son nodos que se editan a mano;
## los muros, el suelo y las colisiones del contorno se generan a partir de ellos.

const OUTDOOR_MARGIN := 26
const Garden := preload("res://render/garden_mesh.gd")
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
## Adelanto del encuadre hacia el norte, en celdas. No desplaza al jugador.
@export_range(0,2,0.1) var camera_lead := 0.0
@export_tool_button("Regenerar muros y suelos") var _rebuild_button := rebuild

var rooms: Array[Room] = []
var doorways: Array[Doorway] = []
var portals: Array[Portal] = []
var props: Array[Prop] = []
## Objetos con los que se puede interactuar.
var usable: Array[Prop] = []
var stairs: Array[Stairs] = []
var signs: Array[Sign] = []
var npcs: Array[Npc] = []
var traffic: Traffic
var walls: Array[WallBuilder.Piece] = []
## Malla de cada pieza de `walls`, en el mismo orden.
var wall_meshes: Array[MeshInstance3D] = []
## Contorno generado: muros y bordes sin caída.
var outline: Array[Rect2] = []

var _generated: Node3D
var _seen := 0


func _ready() -> void:
	rebuild()
	if Engine.is_editor_hint():
		# En el editor, mover una puerta o cambiar una sala rehace los muros al momento.
		var timer := Timer.new()
		timer.timeout.connect(_rebuild_if_changed)
		add_child(timer, false, Node.INTERNAL_MODE_BACK)
		timer.start(0.5)


func rebuild() -> void:
	_collect()
	_seen = _signature()
	if _generated:
		_generated.free()
	_generated = Node3D.new()
	_generated.name = "Generado"
	add_child(_generated, false, Node.INTERNAL_MODE_BACK)
	if rooms.is_empty():
		return
	_build_walls()
	_build_ground()


func room_at(point: Vector2) -> Room:
	for room in rooms:
		if room.rect().has_point(Vector2i(point.floor())):
			return room
	return null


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


## Altura de los pies: distinta de 0 solo sobre una escalera.
func height_at(point: Vector2) -> float:
	for item in stairs:
		var height := item.height_at(point)
		if height != 0.0:
			return height
	return 0.0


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
	signs.clear()
	npcs.clear()
	traffic = null
	_collect_from(self)


func _collect_from(node: Node) -> void:
	for child in node.get_children():
		if child is Room: rooms.append(child)
		elif child is Doorway: doorways.append(child)
		elif child is Portal: portals.append(child)
		elif child is Sign: signs.append(child)
		elif child is Npc: npcs.append(child)
		elif child is Traffic: traffic = child
		elif child is Prop:
			props.append(child)
			if child.prompt != "": usable.append(child)
			if child is Stairs: stairs.append(child)
		_collect_from(child)


func _build_walls() -> void:
	var modules := props.filter(func(prop: Prop) -> bool: return prop.wall_width > 0)
	var builder := WallBuilder.new(rooms, doorways, modules)
	walls = builder.pieces
	outline = builder.colliders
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
	for rect in outline:
		var box := BoxShape3D.new()
		box.size = Vector3(rect.size.x, 2, rect.size.y)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(rect.get_center().x, 1, rect.get_center().y)
		body.add_child(shape)
	_generated.add_child(body)


func _build_ground() -> void:
	var holes: Array[Rect2] = []
	for item in stairs:
		if item.hole.has_area():
			holes.append(item.hole_rect())
	for room in rooms:
		var own := holes.filter(func(hole: Rect2) -> bool: return Rect2(room.rect()).intersects(hole))
		var bases: Array[Rect2] = []
		if not indoor:
			for prop in props:
				if prop.get_parent() == room and prop.height > 0.22:
					bases.append_array(prop.bounds())
		_generated.add_child(GroundPainter.create(room.rect(), room.tile_at, own, GroundPainter.TILE_PIXELS, bases))
		if room.wildflowers:
			_grow_grass(room)
	if outdoor != "none":
		var around := GroundPainter.create(bounds().grow(OUTDOOR_MARGIN), func(_cell: Vector2i) -> String: return outdoor, [], 16)
		around.position.y = -0.03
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
	var g := Garden.new(1981)
	g.meadow(cells)
	var patch := MeshInstance3D.new()
	patch.mesh = g.finish()
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_generated.add_child(patch)


func _rebuild_if_changed() -> void:
	_collect()
	if _signature() != _seen:
		rebuild()


## Resumen de todo lo que afecta a muros y suelos.
func _signature() -> int:
	var parts: Array = [outdoor,indoor]
	for room in rooms:
		parts.append([room.rect(), room.tile, room.open_air, room.wildflowers, room.lawns.hash(), room.tile_overrides.hash()])
	for doorway in doorways:
		parts.append(doorway.line())
	for prop in props:
		if not indoor or prop.wall_width > 0 or prop is Stairs:
			parts.append(prop.global_position)
	return hash(parts)
