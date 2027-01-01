extends "res://tools/checks/check_play.gd"


func run() -> void:
	Progress.reset()
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	await _frames(5)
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
		await _frames(2)
	studio._rewind()
	studio.restore()
	expect(not Game.is_busy() and not studio.visible, "Bloqueo al salir")
	expect(Progress.character == original and at.is_equal_approx(Game.player.global_position), "Posición perdida")
	expect(Progress.facts.has("campo") and CampusStory.count("campo") == 4, "Se perdió el recuerdo")
	Progress.reset()
