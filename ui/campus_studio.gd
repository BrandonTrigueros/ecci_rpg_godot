class_name CampusStudio extends CanvasLayer
## Solo se instancia en depuración. Las pruebas se aíslan del guardado hasta Restaurar.
var pan := Vector3.ZERO
var initial := {}
var checkpoint := {}
var was_saving := false
var was_audible := true
var _box := VBoxContainer.new()
var _rooms := OptionButton.new()
var _floors := OptionButton.new()
var _steps := OptionButton.new()
var _status := Label.new()
var _look := LookPanel.new()
var _debug := false
var _target: Prop
var _zoom := 0.0


func _ready() -> void:
	layer = 8
	hide()
	var panel := PanelContainer.new()
	panel.position = Vector2(14, 72)
	panel.custom_minimum_size.x = 404
	add_child(panel)
	panel.add_child(_box)
	_box.add_theme_constant_override("separation", 5)
	var title := Label.new()
	title.text = "TALLER     /     F2 para jugar"
	title.add_theme_color_override("font_color", Color("ffd781"))
	_box.add_child(title)
	for file in CampusCatalog.files():
		_floors.add_item(file.get_basename())
	_floors.item_selected.connect(_fill_rooms)
	_box.add_child(_floors)
	_box.add_child(_rooms)
	_button("Viajar a la sala", _travel)
	for step: String in LastSheet.STEPS:
		_steps.add_item(LastSheetText.GOAL[step])
	_box.add_child(_steps)
	_button("Ensayar hito desde cero", _seed)
	_pair("Sol", _sun, "Profundidad", _depth)
	_pair("Hora", _hour, "Lluvia", _rain)
	_pair("Textura", _grain, "Audio", func() -> void: Game.main.audio.enabled = not Game.main.audio.enabled)
	_pair("Colisiones", _toggle_lines, "Captura", _capture)
	_pair("Marcar", func() -> void: checkpoint = Progress.snapshot().duplicate(true), "Volver a marca", _rewind)
	_button("Restaurar partida y salir", restore)
	_status.custom_minimum_size.x = 390
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 17)
	_box.add_child(_status)
	add_child(_look)


func _button(label: String, action: Callable, parent: Container = null) -> void:
	var button := Button.new()
	button.text = label
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(action)
	(parent if parent else _box).add_child(button)


func _pair(a: String, action: Callable, b: String, other: Callable) -> void:
	var row := HBoxContainer.new()
	_box.add_child(row)
	_button(a, action, row)
	_button(b, other, row)


func toggle() -> void:
	if visible:
		hide()
		Game.unlock()
		pan = Vector3.ZERO
		Game.main._fit_window()
		return
	Game.main._remember()
	if initial.is_empty():
		initial = Progress.snapshot().duplicate(true)
		checkpoint = initial.duplicate(true)
		was_audible = Game.main.audio.enabled
		was_saving = Progress.saving
		Progress.saving = false
	_target = Game.main._here as Prop
	Game.lock()
	show()
	_zoom = Game.main._camera.fov
	_steps.select(LastSheet.STEPS.find(Progress.episode.step))
	for i in _floors.item_count:
		if _floors.get_item_text(i) == Game.floor_id():
			_floors.select(i)
			_fill_rooms(i)
	_floors.grab_focus()


func restore() -> void:
	if initial.is_empty():
		return
	Progress.restore(initial)
	initial = {}
	checkpoint = {}
	Progress.saving = was_saving
	Game.main.audio.enabled = was_audible
	var weather := Game.main.weather
	weather.override_time = -1
	weather.override_rain = -1
	weather.texture_detail = true
	weather.sun_enabled = true
	weather.depth_enabled = true
	_debug = false
	_look.undo_all()
	Game.main.start_game()
	toggle()


func _rewind() -> void:
	Progress.restore(checkpoint.duplicate(true))
	Game.main.start_game()
	_refresh()


func _seed() -> void:
	var index := _steps.selected
	Progress.reset()
	Game.main.start_game()
	if index > 0: Progress.begin_episode(true)
	if index > 1: Game.fix_average()
	if index > 2: Progress.jam_printer()
	if index > 3: Progress.digital_delivery("support")
	if index > 4: Progress.hand_in(Professor.offers()[0], Task.find(LastSheet.TASK), 100)
	if index > 5: Progress.finish_episode(false)
	Game.main.weather.override_time = -1
	Game.main.weather.override_rain = -1
	_refresh()


func _fill_rooms(index: int) -> void:
	_rooms.clear()
	var preview: Floor = (load(Main.FLOORS % _floors.get_item_text(index)) as PackedScene).instantiate()
	for room in preview.get_children():
		if room is Room and not room.closed:
			_rooms.add_item(room.title)
			_rooms.set_item_metadata(_rooms.item_count - 1, room.name)
			if Game.floor_id() == _floors.get_item_text(index) and Game.floor_node.room_at(Game.player.place()) == Game.floor_node.get_node_or_null(NodePath(room.name)):
				_rooms.select(_rooms.item_count - 1)
	preview.free()


func _travel() -> void:
	if _rooms.selected < 0:
		return
	Game.main.load_floor(_floors.get_item_text(_floors.selected))
	var room: Room = Game.floor_node.get_node(NodePath(_rooms.get_item_metadata(_rooms.selected)))
	var center := Vector2(room.rect().get_center())
	var candidates: Array[Vector2] = []
	for x in room.size.x:
		for z in room.size.y:
			candidates.append(Vector2(room.rect().position) + Vector2(x + 0.5, z + 0.5))
	candidates.sort_custom(func(a: Vector2,b: Vector2) -> bool: return a.distance_squared_to(center) < b.distance_squared_to(center))
	var obstacles := Game.floor_node.outline + Game.floor_node.cuts
	for prop in Game.floor_node.props:
		obstacles.append_array(prop.bounds())
	for npc in Game.floor_node.npcs:
		obstacles.append(npc.body())
	for point in candidates:
		if not Game.floor_node.portal_at(point) and not obstacles.any(func(rect: Rect2) -> bool: return rect.intersects(Npc.body_at(point))):
			Game.main._put_player(Vector3(point.x,0,point.y), Facing.DOWN)
			Game.main._remember()
			_refresh()
			return
	Game.main.start_game()


func _hour() -> void:
	Game.main.weather.override_time = (Game.main.weather.hour + 1) % 4
	_refresh()


func _rain() -> void:
	Game.main.weather.override_rain = 0 if Game.main.weather.wet else 1
	_refresh()


func _sun() -> void:
	Game.main.weather.sun_enabled = not Game.main.weather.sun_enabled
	_refresh()


func _depth() -> void:
	Game.main.weather.depth_enabled = not Game.main.weather.depth_enabled
	_refresh()


func _grain() -> void:
	Game.main.weather.texture_detail = not Game.main.weather.texture_detail
	_refresh()


func _refresh() -> void:
	Game.main.weather.refresh(Game.main._light, Game.main.audio, true)
	pan = Vector3.ZERO


func _capture() -> void:
	var panels: Array[Node] = [_box.get_parent(), _look]
	for panel in panels:
		panel.hide()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://taller_%d.png" % Time.get_ticks_msec())
	for panel in panels:
		panel.show()


func _toggle_lines() -> void:
	_debug = not _debug
	if _debug:
		_draw_lines()
	else:
		Game.floor_node.get_node_or_null("Taller").queue_free()


func _draw_lines() -> void:
	var mesh := ImmediateMesh.new()
	var view := MeshInstance3D.new()
	view.name = "Taller"
	view.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	mat.vertex_color_use_as_albedo = true
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	var boxes := Game.floor_node.outline + Game.floor_node.cuts
	for prop in Game.floor_node.props:
		boxes.append_array(prop.bounds())
		for child in prop.get_children():
			if child is Marker3D:
				mesh.surface_set_color(Color.CYAN)
				mesh.surface_add_vertex(child.global_position)
				mesh.surface_add_vertex(child.global_position + Vector3.UP)
	mesh.surface_set_color(Color.CORAL)
	for box in boxes:
		var a = box.position
		var b = box.end
		var corners := [a, Vector2(b.x,a.y), b, Vector2(a.x,b.y)]
		for i in 4:
			for point: Vector2 in [corners[i], corners[(i+1)%4]]:
				mesh.surface_add_vertex(_above(point))
	mesh.surface_set_color(Color.YELLOW)
	for npc in Game.floor_node.npcs:
		var prev := npc.place()
		for step in npc.steps if npc.steps.size() else npc.track_points():
			mesh.surface_add_vertex(_above(prev))
			mesh.surface_add_vertex(_above(step))
			prev = step
	mesh.surface_end()
	Game.floor_node.add_child(view)


func _above(point: Vector2) -> Vector3:
	return Vector3(point.x, Game.floor_node.height_at(point) + 0.07, point.y)


func _process(delta: float) -> void:
	if not visible:
		return
	if _debug and not Game.floor_node.has_node("Taller"):
		_draw_lines()
	# En el perfil, las flechas mueven los controles y no la cámara.
	if not _look.has_focus_inside():
		pan += Vector3(Input.get_axis("izquierda","derecha"),0,Input.get_axis("arriba","abajo")) * delta * 7
	Game.main._camera.fov = clampf(Game.main._camera.fov + (int(Input.is_key_pressed(KEY_Q)) - int(Input.is_key_pressed(KEY_E))) * delta * 15, _zoom * 0.55, _zoom * 1.65)
	Game.main.sync_optics()
	var sky := Game.main.weather
	_status.text = "%s · %s · %s · WASD / Q E\n" % [CampusStory.TIMES[sky.hour], "Lluvia" if sky.wet else "Seco", Progress.episode.step]
	_status.text += "Sol %s · Planos %s · Textura %s\n" % ["sí" if sky.sun_enabled else "no", ("sí" if sky.depth_enabled else "no") if not Game.floor_node.indoor else "interior", "sí" if sky.texture_detail else "no"]
	if is_instance_valid(_target) and Game.floor_node.is_ancestor_of(_target):
		_status.text += str(Game.floor_node.get_path_to(_target)) + "\n"
		var facts := CampusStory.facts(_target, sky.hour)
		for rule: Dictionary in CampusStory.EVENTS:
			if rule.on == facts.on:
				var why := CampusStory.reason(rule, facts, Progress.facts)
				_status.text += rule.id + " · " + (why if why else "Disponible") + "\n"
		for memory in Memory.all():
			if memory.is_about(_target):
				var why := memory.why_not(_target)
				_status.text += "%s · %d/4 · %s\n" % [memory.title, memory.count(), why if why else "Disponible"]
