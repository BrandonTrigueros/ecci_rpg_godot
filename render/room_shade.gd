class_name RoomShade extends Node
## Mantiene a oscuras las salas hasta que el jugador se acerca a su puerta o entra.

const TEXELS_PER_CELL := 8
## Largo de la luz del pasillo que entra por una puerta.
const BEAM_LENGTH := 2.8
## Distancias a la puerta entre las que la sala pasa de oculta a revelada.
const REVEAL_FAR := 4.5
const REVEAL_NEAR := 0.9
const REVEAL_RATE := 6.0
const EDGE_SOFTNESS := 3.0


## Salas que se revelan a la vez: las que se unen sin una puerta de por medio.
class Zone:
	var rooms: Array[Room] = []
	## Puertas que dan afuera de la zona.
	var doors: Array[Doorway] = []
	## Punto desde el que se extiende la luz.
	var origin := Vector2.ZERO
	var progress := 0.0
	## Lo que solo se dibuja cuando la zona se ve.
	var contents: Array[Node3D] = []


var _floor: Floor
var _zones: Array[Zone] = []
var _reveal: Image
var _reveal_texture: ImageTexture


func setup(floor_node: Floor) -> void:
	_floor = floor_node
	_zones = _find_zones()
	var area := _floor.bounds()
	var room_map := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_R8)
	var beam_map := Image.create_empty(area.size.x * TEXELS_PER_CELL, area.size.y * TEXELS_PER_CELL, false, Image.FORMAT_R8)
	for i in _zones.size():
		for room in _zones[i].rooms:
			var place := Rect2i(room.rect().position - area.position, room.size)
			room_map.fill_rect(place, Color8(i + 1, 0, 0))
			for door in _zones[i].doors:
				_paint_beam(beam_map, door, room, area.position)
	_reveal = Image.create_empty(_zones.size() + 1, 1, false, Image.FORMAT_RGBAF)
	_reveal_texture = ImageTexture.create_from_image(_reveal)
	_set_global("room_map", ImageTexture.create_from_image(room_map))
	_set_global("beam_map", ImageTexture.create_from_image(beam_map))
	_set_global("reveal_map", _reveal_texture)
	_set_global("shade_origin", Vector2(area.position))


## Con `instant` no hay transición: se usa al llegar a un piso.
func update(player: Vector2, delta: float, instant := false) -> void:
	var current := _floor.room_at(player)
	var changed := instant
	for i in _zones.size():
		var zone := _zones[i]
		var goal := _goal(zone, current, player)
		if zone.progress == goal and not instant:
			continue
		zone.progress = goal if instant else lerpf(zone.progress, goal, 1.0 - exp(-REVEAL_RATE * delta))
		if absf(goal - zone.progress) < 0.002:
			zone.progress = goal
		for node in zone.contents:
			node.visible = zone.progress > 0
		_reveal.set_pixel(i + 1, 0, Color(zone.origin.x, zone.origin.y, zone.progress * _reach(zone), 1))
		changed = true
	if changed:
		_reveal_texture.update(_reveal)


func _find_zones() -> Array[Zone]:
	var pending := _floor.rooms.filter(func(room: Room) -> bool: return not room.always_visible)
	var zones: Array[Zone] = []
	while not pending.is_empty():
		var zone := Zone.new()
		zone.rooms.append(pending.pop_front())
		for room in zone.rooms:
			for door in _floor.doorways:
				var sides := _floor.rooms_of(door)
				if door.has_door or not sides.has(room) or sides.has(null):
					continue
				var other := sides[1] if sides[0] == room else sides[0]
				if pending.has(other):
					pending.erase(other)
					zone.rooms.append(other)
		for door in _floor.doorways:
			var sides := _floor.rooms_of(door)
			if not sides.has(null) and zone.rooms.has(sides[0]) != zone.rooms.has(sides[1]):
				zone.doors.append(door)
		if not zone.doors.is_empty():
			zone.origin = zone.doors[0].line().get_center()
		for room in zone.rooms:
			for child in room.get_children():
				var prop := child as Prop
				if (prop and prop.wall_width == 0) or child is Npc:
					zone.contents.append(child)
		zones.append(zone)
	return zones


func _goal(zone: Zone, current: Room, player: Vector2) -> float:
	if zone.rooms.has(current):
		return 1.0
	var goal := 0.0
	for door in zone.doors:
		if not current or not _floor.rooms_of(door).has(current):
			continue
		var line := door.line()
		var distance := player.distance_to(player.clamp(line.position, line.end))
		var near := smoothstep(REVEAL_FAR, REVEAL_NEAR, distance)
		if near > goal:
			goal = near
			zone.origin = line.get_center()
	return goal


## Radio con el que la luz cubre toda la zona.
func _reach(zone: Zone) -> float:
	var area := zone.rooms[0].rect()
	for room in zone.rooms:
		area = area.merge(room.rect())
	var far := (zone.origin - Vector2(area.position)).max(Vector2(area.end) - zone.origin)
	return far.length() + EDGE_SOFTNESS


## La luz de una puerta se abre y se apaga al alejarse de ella.
static func _paint_beam(beams: Image, door: Doorway, room: Room, origin: Vector2i) -> void:
	var center := door.line().get_center()
	var rect := room.rect()
	for x in range((rect.position.x - origin.x) * TEXELS_PER_CELL, (rect.end.x - origin.x) * TEXELS_PER_CELL):
		for z in range((rect.position.y - origin.y) * TEXELS_PER_CELL, (rect.end.y - origin.y) * TEXELS_PER_CELL):
			var offset := (Vector2(origin) + Vector2(x + 0.5, z + 0.5) / TEXELS_PER_CELL - center).abs()
			var depth := offset.x if door.is_sideways() else offset.y
			var side := offset.y if door.is_sideways() else offset.x
			if depth > BEAM_LENGTH or side > door.width / 2.0 - 0.2 + depth * 0.2:
				continue
			var light := pow(1 - depth / BEAM_LENGTH, 1.6) * 0.6
			beams.set_pixel(x, z, Color(maxf(light, beams.get_pixel(x, z).r), 0, 0))


static func _set_global(id: StringName, value: Variant) -> void:
	RenderingServer.global_shader_parameter_set(id, value)
