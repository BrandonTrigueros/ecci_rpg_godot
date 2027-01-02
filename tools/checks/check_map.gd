extends Check
## Los pisos sin moverse: muebles encimados o sin suelo, llegadas bloqueadas y lugares inalcanzables.

const REACH := 0.3
## Metros seguidos de sendero que puede tapar una copa antes de avisar.
const SHADED := 3.0


func run() -> void:
	for file in CampusCatalog.files():
		var floor_node: Floor = (load(CampusCatalog.DIR.path_join(file)) as PackedScene).instantiate()
		add_child(floor_node)
		var obstacles := Obstacles.of(floor_node)
		_check_furniture(floor_node, obstacles)
		_check_people(floor_node, obstacles)
		_check_access(floor_node, obstacles)
		if floor_node.relief:
			_check_terrain(floor_node, obstacles)
		_check_views(floor_node)
		print("%s: %d salas, %d objetos, %d personas." % [floor_node.title, floor_node.rooms.size(), floor_node.props.size(), floor_node.npcs.size()])
		floor_node.free()


func _check_furniture(floor_node: Floor, obstacles: Obstacles) -> void:
	# Módulos de pared, puertas y vidrios son parte de los muros: entre ellos se pueden tocar.
	var structure: PackedStringArray = [""]
	for prop in floor_node.props:
		if prop.wall_width > 0 or prop.get_parent() is Doorway or prop.scene_file_path.ends_with("glass_wall.tscn"):
			structure.append(prop.name)
		# Lo que cuelga directo del piso es paisaje de los alrededores.
		elif prop.get_parent() != floor_node and not floor_node.room_at(Vector2(prop.global_position.x, prop.global_position.z)):
			errors.append("%s: %s queda fuera de las salas" % [floor_node.title, prop.name])
	var boxes := obstacles.boxes
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			var names: PackedStringArray = [boxes[i].owner, boxes[j].owner]
			if names[0] == names[1] or Obstacles.TERRAIN in names or (names[0] in structure and names[1] in structure):
				continue
			if boxes[i].reach.intersects(boxes[j].reach) and Obstacles.overlap(boxes[i].outline, boxes[j].outline):
				var message := "%s: %s choca con %s" % [floor_node.title, names[1], names[0] if names[0] else "un muro"]
				if message not in errors:
					errors.append(message)


func _check_people(floor_node: Floor, obstacles: Obstacles) -> void:
	for npc in floor_node.npcs:
		var points := npc.track_points()
		var areas: Array[Rect2] = [npc.body()]
		for i in points.size() if points.size() > 1 else 0:
			areas.append(Npc.body_at(points[i]).merge(Npc.body_at(points[(i + 1) % points.size()])))
			var step := points[(i + 1) % points.size()] - points[i]
			expect(is_zero_approx(step.x) or is_zero_approx(step.y), "%s: el recorrido de %s no va en tramos rectos" % [floor_node.title, npc.name])
		if npc.wander.has_area():
			areas.append(npc.wander_area().grow_individual(Npc.HALF.x, Npc.HALF.y, Npc.HALF.x, Npc.HALF.y))
		for area in areas:
			for owner in obstacles.touching(area):
				expect(false, "%s: %s choca con %s" % [floor_node.title, npc.name, owner if owner else "un muro"])


func _check_access(floor_node: Floor, obstacles: Obstacles) -> void:
	var title := floor_node.title
	var starts: Array[Vector2] = []
	var spawn := floor_node.get_node_or_null("%Inicio") as Node3D
	if spawn:
		starts.append(Vector2(spawn.global_position.x, spawn.global_position.z))
	for portal in floor_node.portals:
		starts.append(Vector2(portal.arrival().x, portal.arrival().z))
	for start in starts:
		expect(obstacles.touching(Rect2(start - Player.FEET, Player.FEET * 2)).is_empty(), "%s: la llegada en %s está bloqueada" % [title, start])
		expect(floor_node.portal_at(start) == null, "%s: en %s se aparece dentro de un portal" % [title, start])

	obstacles.flood(Rect2(floor_node.bounds()), starts[0])
	for start in starts:
		expect(obstacles.reached(Rect2(start, Vector2.ZERO).grow(0.06)), "%s: no se puede caminar entre las llegadas %s y %s" % [title, starts[0], start])
	expect(not obstacles.leak(floor_node).is_finite(), "%s: hay una fuga en los muros cerca de %s" % [title, obstacles.leak(floor_node)])
	for room in floor_node.rooms:
		if not room.closed:
			expect(obstacles.reached(Rect2(room.rect())), "%s: no se puede entrar a %s" % [title, room.name])
	for portal in floor_node.portals:
		if not portal.only_by_code:
			expect(obstacles.reached(portal.zone()), "%s: no se puede llegar al portal %s" % [title, portal.name])
	for prop in floor_node.usable:
		var room := floor_node.room_at(Vector2(prop.global_position.x, prop.global_position.z))
		if room and room.closed:
			continue
		var door := prop.get_node_or_null("Puerta") as Node3D
		if door:
			expect(obstacles.reached(Rect2(door.global_position.x, door.global_position.z, 0, 0).grow(0.6)), "%s: no se puede llegar a la puerta de %s" % [title, prop.name])
		elif prop.outlines():
			expect(obstacles.reached_near(prop.name, REACH), "%s: no se puede llegar a %s" % [title, prop.name])


## El terreno no se desvanece: nunca debe tapar a quien camina.
func _check_terrain(floor_node: Floor, obstacles: Obstacles) -> void:
	var offset := FollowCamera.offset_of(floor_node.art())
	var area := floor_node.bounds()
	for x in range(area.position.x * 2, area.end.x * 2):
		for z in range(area.position.y * 2, area.end.y * 2):
			var place := Vector2(x, z) / 2
			if not obstacles.reached(Rect2(place, Vector2.ZERO).grow(0.06)):
				continue
			var face := floor_node.height_at(place) + OcclusionFader.SAMPLE_HEIGHTS[-1]
			for i in range(1, 13):
				var ahead := place + Vector2(0, i * 0.5)
				if ahead.y < area.end.y and floor_node.height_at(ahead) > face + i * 0.5 * offset.y / offset.z:
					errors.append("%s: el terreno tapa a quien camina por %s" % [floor_node.title, place])
					return


## Una copa que tapa un sendero largo obliga a verlo siempre a través de ella.
func _check_views(floor_node: Floor) -> void:
	var fader := OcclusionFader.new()
	fader.setup(floor_node, FollowCamera.offset_of(floor_node.art()))
	for trail in floor_node.trails:
		var hidden: Dictionary[Node, float] = {}
		for place in trail.points():
			if floor_node.room_at(place):
				for mesh in fader.covering(place, floor_node.height_at(place)):
					hidden[mesh] = hidden.get(mesh, 0.0) + 0.5
		for mesh in hidden:
			if hidden[mesh] >= SHADED:
				warnings.append("%s: %s tapa %.0f m del sendero %s" % [floor_node.title, mesh.get_parent().name, hidden[mesh], trail.name])
	fader.free()
