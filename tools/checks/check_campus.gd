extends "res://tools/checks/check_play.gd"
## El campus entero: cámara, taller, recuerdos y la ruta a pie de la ECCI al Pretil.

## De una punta a la otra, en orden.
const ROUTE: Array[String] = ["campus", "quebrada", "aulas", "gradas", "pretil"]


func run() -> void:
	Engine.time_scale = SPEED_UP
	Progress.reset()
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	await _frames(5)
	var camera := _main._camera
	for size: Vector2i in [Vector2i(1280,720),Vector2i(1440,810),Vector2i(1920,1080)]:
		var height := camera.fit(size).y
		var old_step := 32 * maxi(1,roundi(height/352.0))
		var cells := 2 * FollowCamera.OFFSET.length() * tan(deg_to_rad(camera.fov)*0.5)
		expect(cells < float(height)/old_step, "La cámara se alejó en %s" % size)
	_main._fit_window()
	var studio := _main.studio
	expect(_main.weather.hour == 0, "Debe iniciar de mañana")
	await _try_route()
	for memory in Memory.all():
		await _try_memory(memory)
	expect(Progress.episode.step == "invitation", "Un recuerdo avanzó el episodio obligatorio")
	_try_saving()
	_main.load_floor("first")
	_main._put_player(Game.floor_node.get_node("%Inicio").global_position, Facing.UP)
	Game.open_screen("album")
	await _frames(40)
	await _press_until_free("No se cerró el álbum")
	var original := Progress.character
	var at := Game.player.global_position
	studio.toggle()
	studio.toggle()
	await _frames(2)
	studio.toggle()
	expect(not Progress.saving, "El taller debe aislar el guardado")
	for i in [1, 2, 3, 0]:
		studio._hour()
		for path: String in CampusStory.SHIFTS.first:
			var npc := Game.floor_node.get_node(path) as Npc
			expect(not npc.steps.is_empty(), "Sin ruta %s a hora %d" % [path, i])
			if not npc.steps.is_empty():
				var end := npc.steps[-1]
				npc.global_position = Vector3(end.x, 0, end.y)
				npc.steps.clear()
	studio._sun()
	expect(not _main._light._sun.visible and _main._light._bounce.visible, "Sol también apagó el rebote")
	studio._sun()
	studio._depth()
	expect(not _main.weather.depth_enabled and _main.weather.sun_enabled, "Profundidad modificó el sol")
	studio._rain()
	expect(_main.weather.wet and _main.audio.wet, "Lluvia desincronizada")
	studio._toggle_lines()
	await _frames(2)
	studio._toggle_lines()
	_try_looks(studio._look)
	studio._travel()
	await _frames(2)
	for i in LastSheet.STEPS.size():
		studio._steps.select(i)
		studio._seed()
		expect(Progress.episode.step == LastSheet.STEPS[i], "Hito incorrecto %d" % i)
		var phone := preload("res://scenes/screens/grupo.tscn").instantiate() as Control
		phone.size = Vector2(1280,650)
		add_child(phone)
		await _frames(4)
		for panel: Control in [phone.get_node("%Chat"),phone.get_node("%Contacts")]:
			var corner := panel.get_global_rect().end
			expect(corner.x<=1280 and corner.y<=650, "Grupo fuera de pantalla en %s (%s)" % [Progress.episode.step,corner])
		phone.free()
	studio._rewind()
	studio.restore()
	expect(not Game.is_busy() and not studio.visible, "Bloqueo al salir")
	expect(Progress.character == original and at.is_equal_approx(Game.player.global_position), "Posición perdida")
	expect(Memory.all().all(func(memory: Memory) -> bool: return memory.is_complete() and memory.count() == 4), "El taller perdió los recuerdos")
	Progress.reset()


## Cada grupo del perfil muestra sus controles, y deshacer devuelve el archivo a como estaba.
func _try_looks(panel: LookPanel) -> void:
	panel._process(0)
	expect(panel._sections.size() > 6, "Faltan grupos en el perfil de arte")
	for i in panel._sections.size():
		panel._picker.select(i)
		panel._fill()
		var section := panel._sections[i]
		var before := _values(section.source)
		var touched := 0
		for control in panel._rows.get_children():
			if control is HSlider:
				control.value = control.min_value if control.value > control.min_value else control.max_value
				touched += 1
		expect(touched > 0 and _values(section.source) != before, "No se puede retocar " + section.label)
		panel.undo()
		expect(_values(section.source) == before, "Deshacer no restaura " + section.label)


func _values(source: Resource) -> String:
	var result := ""
	for property in source.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			result += "%s=%s\n" % [property.name, var_to_str(source.get(property.name))]
	return result


## Camina por los portales hasta El Pretil y de vuelta. Caminar no regala recuerdos.
func _try_route() -> void:
	expect(not CampusCatalog.available("food"), "Se reactivó el barrio en pausa")
	_main.load_floor(ROUTE[0])
	var back := ROUTE.duplicate()
	back.reverse()
	for goal: String in ROUTE.slice(1) + back.slice(1):
		var here := Game.floor_id()
		var exits := Game.floor_node.portals.filter(func(portal: Portal) -> bool: return portal.target_floor == goal and not portal.only_by_code)
		if exits.is_empty():
			errors.append("No hay salida a pie de %s hacia %s" % [here, goal])
			return
		var center: Vector2 = exits[0].zone().get_center()
		_main._put_player(Vector3(center.x, 0, center.y), Facing.UP)
		await _until(func() -> bool: return Game.floor_id() == goal and not Game.is_busy())
		expect(Game.floor_id() == goal, "No se puede caminar de %s a %s" % [here, goal])
		expect(Game.floor_node.portal_at(Game.player.place()) == null, "Al llegar a %s se vuelve a salir" % goal)
	expect(Progress.facts.is_empty(), "Caminar otorgó un recuerdo")


## Junta las cuatro voces y llega a la recompensa, como lo haría una persona.
func _try_memory(memory: Memory) -> void:
	for friend: String in LastSheet.FRIENDS:
		expect(not memory.is_complete(), "%s terminó antes de tiempo" % memory.title)
		if friend != Progress.character:
			_main.change_friend(friend)
		if not await _use(memory, memory.object):
			return
		expect(memory.knows(friend), "%s perdió la voz de %s" % [memory.title, friend])
	expect(memory.is_complete(), "%s no junta las cuatro voces" % memory.title)
	if memory.ending_object:
		expect(not memory.is_rewarded(), "%s se resolvió sin ir a %s" % [memory.title, memory.ending_object])
		await _use(memory, memory.ending_object)
	if memory.reward:
		expect(memory.is_rewarded() and memory.caption() != "", "%s no llega a su recompensa" % memory.title)
		await _frames(2)
		for node in Game.floor_node.find_children("*", "Node3D"):
			expect(not node is Keepsake or node.visible == Progress.facts.has(node.fact), "%s no aparece en el mundo" % node.name)


## Se acerca a un objeto del recuerdo, lo usa y avanza la conversación hasta el final.
func _use(memory: Memory, object: String) -> bool:
	_main.load_floor(memory.floor_id)
	for prop in Game.floor_node.usable:
		if prop.id() != object or memory.room not in ["", String(prop.get_parent().name)] or not _stand_by(prop):
			continue
		var seat := prop.seat_for(Game.player.global_position, Game.floor_node.npcs)
		_main.interact(prop)
		expect(Game.player._posed == (seat != null), "No se ocupa el asiento de %s" % prop.name)
		await _until(func() -> bool: return not Game.is_busy(), true)
		expect(not Game.is_busy(), "No termina la conversación de %s" % prop.name)
		return not Game.is_busy()
	errors.append("%s: no se alcanza %s en %s" % [memory.title, object, memory.floor_id])
	return false


## Para al jugador en un espacio libre desde donde el juego ofrece ese objeto.
func _stand_by(prop: Prop) -> bool:
	var solid := Obstacles.of(Game.floor_node)
	for box in prop.bounds():
		for side in Facing.VECTORS.size():
			var at := box.get_center() - Facing.VECTORS[side] * (box.size / 2 + Vector2.ONE * 0.5)
			if not solid.touching(Rect2(at - Player.FEET, Player.FEET * 2)).is_empty():
				continue
			_main._put_player(Vector3(at.x, 0, at.y), side)
			if Interaction.nearest(Game.floor_node, Game.player) == prop:
				return true
	return false
