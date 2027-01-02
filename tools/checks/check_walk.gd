extends Check
## Los pisos en movimiento, con la física real acelerada: puertas, escaleras, personas y tráfico.

## Cuántas veces más rápido que el juego.
const SPEED_UP := 16
const TICKS := 60
const DOOR_DISTANCE := 1.3
const DOOR_SECONDS := 0.65
const ROUTE_SECONDS := 120
## Cada cuántos pasos se mira si alguien atraviesa algo.
const LOOK_EVERY := 6
const STREET_SECONDS := 40
const PLAYER := preload("res://scenes/world/player.tscn")

var _floors: Dictionary[String, Floor] = {}


func run() -> void:
	Engine.physics_ticks_per_second = TICKS * SPEED_UP
	Engine.time_scale = SPEED_UP
	Engine.max_physics_steps_per_frame = SPEED_UP * 4
	for file in CampusCatalog.files():
		# Cada piso en su propio mundo, para que no choquen entre sí.
		var world := SubViewport.new()
		world.own_world_3d = true
		world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(world)
		var floor_node: Floor = (load(CampusCatalog.DIR.path_join(file)) as PackedScene).instantiate()
		world.add_child(floor_node)
		_floors[file.get_basename()] = floor_node
	await _wait(0.2)
	await _check_doorways()
	await _check_stairs()
	await _check_steps()
	await _check_routes()
	for id in _floors:
		if _floors[id].traffic:
			await _check_traffic(_floors[id])


func _wait(seconds: float) -> void:
	for i in roundi(seconds * TICKS):
		await get_tree().physics_frame


func _add_player(floor_node: Floor, place: Vector2) -> Player:
	var player: Player = PLAYER.instantiate()
	floor_node.get_parent().add_child(player)
	player.person = Game.people.player
	player.floor_node = floor_node
	player.collision_mask = 1
	player.set_physics_process(false)
	player.put(Vector3(place.x, 0, place.y), Facing.UP)
	return player


## Cruza cada puerta en ambos sentidos.
func _check_doorways() -> void:
	var walkers: Array[Dictionary] = []
	for id in _floors:
		var floor_node := _floors[id]
		for doorway in floor_node.doorways:
			var rooms := floor_node.rooms_of(doorway)
			if rooms.any(func(room: Room) -> bool: return room == null or room.closed):
				continue
			var sides := doorway.sides(DOOR_DISTANCE)
			for i in 2:
				walkers.append({ "player": _add_player(floor_node, sides[i]), "direction": (sides[1 - i] - sides[i]).normalized(), "goal": rooms[1 - i], "door": doorway })
	for i in roundi(DOOR_SECONDS * TICKS):
		await get_tree().physics_frame
		for walker in walkers:
			(walker.player as Player)._slide(walker.direction * Player.SPEED)
	for walker in walkers:
		var player: Player = walker.player
		var reached := player.floor_node.room_at(player.place())
		if reached != walker.goal:
			warnings.append("%s: no se puede entrar a %s por %s" % [player.floor_node.title, walker.goal.name, walker.door.name])
		player.queue_free()
	print("%d cruces de puertas." % walkers.size())


## El cambio de piso debe ocurrir al final de la escalera, no al pisarla.
func _check_stairs() -> void:
	for id in _floors:
		var floor_node := _floors[id]
		for stairs in floor_node.stairs:
			for portal in floor_node.portals:
				var center := portal.zone().get_center()
				# Las gradas del terreno unen dos niveles del mismo piso: no cambian de escenario.
				if stairs is Steps or not (stairs.covers(center) or stairs.covers(portal.zone().position + Vector2(0.2, 0.2))):
					continue
				var arrival := Vector2(portal.arrival().x, portal.arrival().z)
				var player := _add_player(floor_node, arrival)
				var direction := (center - arrival).normalized()
				for i in 4 * TICKS:
					await get_tree().physics_frame
					player._slide(direction * Player.SPEED)
					if portal.contains(player.place()):
						break
				expect(portal.contains(player.place()), "%s: la escalera %s no lleva a su portal" % [floor_node.title, stairs.name])
				expect(absf(player.height()) >= 1 and player.place().distance_to(arrival) >= 3, "%s: la escalera %s se activa antes de llegar al final" % [floor_node.title, stairs.name])
				player.queue_free()


## Las gradas, las rampas y los puentes se cruzan en los dos sentidos y sin saltos de altura.
func _check_steps() -> void:
	var walkers: Array[Dictionary] = []
	for id in _floors:
		for stairs in _floors[id].stairs:
			var steps := stairs as Steps
			if not steps:
				continue
			var fan := steps.shape == Steps.Shape.ABANICO
			var ends := [Vector3(0, 0, 0.3 if fan else -steps.length / 2 - 0.5), Vector3(0, 0, (steps.length if fan else steps.length / 2) + 0.5)].map(func(end: Vector3) -> Vector2:
				var at := steps.to_global(end)
				return Vector2(at.x, at.z))
			for i in 2:
				var player := _add_player(_floors[id], ends[i])
				walkers.append({ "player": player, "goal": ends[1 - i], "steps": steps, "height": player.height(), "jump": 0.0, "done": false })
	for tick in 4 * TICKS:
		await get_tree().physics_frame
		for walker in walkers:
			var player: Player = walker.player
			if walker.done:
				continue
			player._slide((walker.goal - player.place()).normalized() * Player.SPEED)
			walker.jump = maxf(walker.jump, absf(player.height() - walker.height))
			walker.height = player.height()
			walker.done = player.place().distance_to(walker.goal) < 0.15
	for walker in walkers:
		var label := "%s/%s" % [walker.player.floor_node.title, walker.steps.name]
		expect(walker.done, "%s: no se puede cruzar" % label)
		expect(walker.jump < 0.3, "%s: salto de %.2f m" % [label, walker.jump])
		walker.player.queue_free()
	print("%d cruces de gradas y puentes." % walkers.size())


## Quien camina debe completar su vuelta sin atravesar nada y detenerse al conversar.
func _check_routes() -> void:
	var pending: Dictionary[Npc, Array] = {}
	var obstacles: Dictionary[Npc, Obstacles] = {}
	for id in _floors:
		var here := Obstacles.of(_floors[id])
		for npc in _floors[id].npcs:
			if npc.route or npc.wander.has_area():
				pending[npc] = Array(npc.track_points()) if npc.route else []
				obstacles[npc] = here
	for tick in ROUTE_SECONDS * TICKS:
		await get_tree().physics_frame
		for npc in pending:
			pending[npc] = pending[npc].filter(func(point: Vector2) -> bool: return point.distance_to(npc.place()) > 0.05)
			if tick % LOOK_EVERY == 0 and obstacles[npc].touching(npc.body()):
				var message := "%s atraviesa %s" % [npc.name, ", ".join(obstacles[npc].touching(npc.body()))]
				if message not in errors:
					errors.append(message)
	for npc in pending:
		expect(pending[npc].is_empty(), "%s no completa su recorrido" % npc.name)
		npc.attend(npc.place() + Vector2.DOWN)
	var places := pending.keys().map(func(npc: Npc) -> Vector2: return npc.place())
	await _wait(1)
	for i in places.size():
		var npc: Npc = pending.keys()[i]
		expect(npc.place() == places[i], "%s camina mientras conversa" % npc.name)
		npc.talking = false


## En medio de la calle atropellan; en el paso peatonal, los carros frenan.
func _check_traffic(floor_node: Floor) -> void:
	var player := _add_player(floor_node, Vector2.ZERO)
	Game.player = player
	Game.floor_node = floor_node
	var hits := [0]
	floor_node.traffic.player_hit.connect(func(_push: Vector2) -> void: hits[0] += 1)
	var lane := (floor_node.traffic.find_children("*", "Path3D", false)[0] as Path3D).curve
	var middle := lane.sample_baked(lane.get_baked_length() / 2)
	player.put(Vector3(middle.x, 0, middle.z), Facing.UP)
	await _wait(STREET_SECONDS)
	expect(hits[0] > 0, "%s: ningún carro atropella en media calle" % floor_node.title)

	player.put(Vector3(-999, 0, -999), Facing.UP)
	await _wait(5)
	for place in floor_node.traffic.crossings:
		player.put(Vector3(place.get_center().x, 0, place.get_center().y), Facing.UP)
		# Quien ya iba encima alcanza a pasar; los demás frenan.
		await _wait(1)
		hits[0] = 0
		await _wait(STREET_SECONDS / 2.0)
		expect(hits[0] == 0, "%s: atropellan en el paso peatonal %s" % [floor_node.title, place])
	Game.player = null
	Game.floor_node = null
	player.queue_free()
