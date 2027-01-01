extends "res://tools/checks/check_play.gd"


func run() -> void:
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
	for actor: String in LastSheet.FRIENDS:
		_main.change_friend(actor)
		var sofa := Game.floor_node.get_node("hall/sofa") as Prop
		_main._put_player(sofa.get_node("Approach").global_position, Facing.UP)
		expect(Interaction.nearest(Game.floor_node, Game.player) == sofa, "No se alcanza el sillón")
		_main.interact(sofa)
		expect(Game.player._posed, "No se ocupa el asiento")
		await _press_until_free("No se cerró el recuerdo")
		expect(Progress.facts.has("campo/" + actor), "Falta la perspectiva de " + actor)
	expect(Progress.facts.has("campo"), "No se juntaron las cuatro versiones")
	_try_saving()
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
	expect(Progress.facts.has("campo") and CampusStory.count("campo") == 4, "Se perdió el recuerdo")
	Progress.reset()
	await _plaza()
	Progress.reset()


func _plaza() -> void:
	_main.start_game()
	expect(not CampusCatalog.available("food"), "Se reactivó el barrio en pausa")
	await _main.travel("campus", "ecci")
	var portal := Game.floor_node.find_portal("sendero")
	expect(portal.target_floor == "pretil", "El sendero no lleva al Pretil")
	_main._put_player(portal.global_position, Facing.LEFT)
	await _until(func() -> bool: return Game.floor_id() == "pretil" and not Game.is_busy())
	portal = Game.floor_node.find_portal("sendero")
	expect(portal.target_floor == "campus" and not Game.is_busy(), "El sendero no regresa")
	_main._put_player(portal.global_position, Facing.RIGHT)
	await _until(func() -> bool: return Game.floor_id() == "campus" and not Game.is_busy())
	expect(Game.floor_id() == "campus" and not Progress.facts.has("foto"), "Caminar otorgó el recuerdo")
	for actor: String in LastSheet.FRIENDS:
		_main.change_friend(actor)
		await _main.travel("pretil", "sendero")
		var bench := Game.floor_node.get_node("plaza/banca") as Prop
		_main._put_player(bench.global_position + Vector3(0,0,0.93), Facing.UP)
		expect(Interaction.nearest(Game.floor_node, Game.player) == bench, "Banca fuera de alcance")
		_main.interact(bench)
		await _press_until_free("No se cerró el recuerdo de la banca")
		expect(Progress.facts.has("foto/" + actor), "Se perdió la perspectiva de " + actor)
		expect(Progress.facts.has("foto") == (CampusStory.count("foto") == 4), "Revelado antes de tiempo")
	var fountain := Game.floor_node.get_node("plaza/fuente") as Prop
	_main._put_player(fountain.global_position + Vector3(0,0,2.55), Facing.UP)
	expect(Interaction.nearest(Game.floor_node, Game.player) == fountain, "Fuente fuera de alcance")
	_main.interact(fountain)
	await _until(func() -> bool: return not Game.is_busy(), true)
	expect(Progress.facts.has("reflejo") and not Game.is_busy(), "La foto no llegó al álbum")
	expect(Progress.episode.step == "invitation", "La foto avanzó el episodio obligatorio")
	_try_saving()
