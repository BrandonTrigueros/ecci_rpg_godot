class_name Main extends Node
## Une todo: el piso actual, el jugador, la cámara y la interfaz.

const FLOORS := CampusCatalog.DIR + "/%s.tscn"
const CLINIC_COST := 500

@export var start_floor := "first"

var weather := CampusWeather.new()
var audio := CampusAudio.new()
var studio: CampusStudio
var _here: Node3D
var _dirty := false
var _checkpoint := 0.0

@onready var hud: Hud = $Hud
@onready var balloon: Balloon = $Balloon
@onready var screens: ScreenHost = $Screens
@onready var menu: OptionsMenu = $OptionsMenu
@onready var _view: SubViewport = $View
@onready var _world: Node3D = $View/World
@onready var _player: Player = $View/World/Player
@onready var _camera: FollowCamera = $View/Camera
@onready var _light: Sunlight = $View/Sunlight
@onready var _dust: Dust = $View/Dust
@onready var _shade: RoomShade = $RoomShade
@onready var _fader: OcclusionFader = $OcclusionFader
@onready var _picture: TextureRect = $Picture/Image


func _ready() -> void:
	Game.main = self
	add_child(audio)
	_world.add_child(weather)
	if OS.is_debug_build():
		studio = CampusStudio.new()
		add_child(studio)
	Game.player = _player
	get_viewport().disable_3d = true
	_picture.texture = _view.get_texture()
	get_window().size_changed.connect(_fit_window)
	_fit_window()
	menu.new_game.connect(start_game)
	screens.toggled.connect(_on_screen_toggled)
	start_game()


## Cada cambio toma una instantánea antes de reemplazar al personaje activo.
func start_game() -> void:
	_player.person = Game.people.get(Progress.character, Game.people.player)
	var positions := Progress.party.positions
	var saved: Dictionary = positions.get(Progress.character, {})
	load_floor(saved.get("floor", start_floor))
	saved = positions.get(Progress.character, {})
	_player.boost_left = saved.get("left", 0.0)
	_player.boost_speed = saved.get("speed", 1.0)
	if saved.is_empty():
		_put_player(_floor().get_node("%Inicio").global_position, Facing.UP)
	else:
		_put_player(saved.at, saved.facing)
	_here = null
	_remember()


func change_friend(id: String) -> void:
	if Game.is_busy() or id == Progress.character:
		return
	_remember()
	if Progress.switch_to(id):
		start_game()


func _remember() -> void:
	var room := _floor().room_at(_player.place())
	Progress.party.remember(Progress.character, Game.floor_id(), _player.global_position,
			_player.facing, room.title if room else _floor().title, _player.boost_speed, _player.boost_left)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED] and is_node_ready() and Game.floor_node:
		_remember()
		Progress.save()


## Las posiciones iniciales se editan directamente en la escena del piso.
func _place_friends(scene: Floor, floor_id: String) -> void:
	var party := Progress.party
	for npc: Npc in scene.npcs.duplicate():
		if not npc.person.playable:
			continue
		var id := npc.person.stable_id
		if not party.positions.has(id):
			var at := npc.global_position
			var facing := npc.facing
			if id == "player" and scene.has_node("%Inicio"):
				at = scene.get_node("%Inicio").global_position
				facing = Facing.UP
			var room := scene.room_at(Vector2(at.x, at.z))
			party.remember(id, floor_id, at, facing, room.title if room else scene.title)
		scene.npcs.erase(npc)
		npc.free()
	for id: String in party.positions:
		var spot: Dictionary = party.positions[id]
		if id == Progress.character or spot.floor != floor_id or not Game.people.has(id):
			continue
		var friend: Npc = preload("res://scenes/world/npc.tscn").instantiate()
		friend.person = Game.people[id]
		friend.facing = spot.facing
		var parent: Node3D = scene.room_at(Vector2(spot.at.x, spot.at.z))
		if not parent:
			parent = scene
		friend.position = parent.to_local(spot.at)
		# Un amigo estacionado en una puerta nunca obstruye el paso.
		friend.collision_layer = 0
		parent.add_child(friend)
		scene.npcs.append(friend)


func load_floor(id: String, meeting := "") -> void:
	assert(CampusCatalog.available(id), "Piso inactivo: " + id)
	if Game.floor_node:
		Game.floor_node.free()
	var scene: Floor = (load(FLOORS % id) as PackedScene).instantiate()
	_world.add_child(scene)
	Game.floor_node = scene
	_player.floor_node = scene
	if meeting:
		_gather_at_stop(scene.find_portal(meeting))
	_place_friends(scene, id)
	if scene.traffic:
		scene.traffic.player_hit.connect(_on_player_hit)
	weather.refresh(_light, audio, true)
	_shade.setup(scene)
	frame_look()


## Acomoda la cámara al perfil de arte del lugar.
func frame_look() -> void:
	_camera.compose(_floor().art())
	_fit_window()
	_fader.setup(_floor(), _camera.offset)


## Funde a negro, cambia de piso y aparece en uno de sus portales.
func travel(floor_id: String, portal_id: String, together := false) -> void:
	Game.lock()
	await hud.fade(true)
	load_floor(floor_id, portal_id if together else "")
	var portal := _floor().find_portal(portal_id)
	_put_player(portal.arrival(), portal.arrive_facing)
	_remember()
	Progress.save()
	Game.unlock()
	hud.fade(false)


## Solo la decisión explícita de viajar juntos cambia la posición de los demás.
func _gather_at_stop(portal: Portal) -> void:
	var spots := portal.get_node("Grupo").get_children()
	var party := Progress.party
	for id: String in LastSheet.FRIENDS:
		if id == Progress.character:
			continue
		var marker: Marker3D = spots.pop_front()
		var previous: Dictionary = party.positions[id]
		party.remember(id, Game.floor_id(), marker.global_position, Facing.DOWN,
				portal.get_parent().title, previous.speed, previous.left)


func ride_bus(stop: Node3D, together := false) -> void:
	Game.lock()
	await _floor().traffic.call_bus(Vector2(stop.global_position.x, stop.global_position.z))
	var portal := _bus_portal()
	await travel(portal.target_floor, portal.target_portal, together)
	Game.unlock()


func interact(node: Node3D) -> void:
	Game.lock()
	_remember()
	Game.target = node
	var npc := node as Npc
	if npc:
		var facing := npc.facing
		npc.attend(_player.place())
		var dialogue := npc.person.dialogue
		await Game.talk(dialogue, "inicio" if dialogue.cues.has("inicio") else "charla")
		# Un viaje durante la conversación (el bus) deja atrás a la persona.
		if is_instance_valid(npc):
			npc.talking = false
			npc.facing = facing
	else:
		var prop := node as Prop
		var seat := prop.seat_for(_player.global_position, _floor().npcs)
		var before := _player.facing
		if seat:
			_player.pose_at(seat, prop)
		elif prop.has_node("Look"):
			_player.face(prop.get_node("Look").global_position)
		var handled := await CampusStory.handle(prop, weather.hour)
		if not handled:
			# La parada se libera al cambiar de piso. Main mantiene la espera.
			if prop.cue == "bus":
				await Game.talk(prop.dialogue, prop.cue)
			else:
				await prop.interact()
		if is_instance_valid(seat):
			_player.end_pose(before)
	Game.target = null
	Game.unlock()


func _physics_process(_delta: float) -> void:
	if Game.is_busy():
		return
	var portal := _floor().portal_at(_player.place())
	if portal:
		travel(portal.target_floor, portal.target_portal)


func _process(delta: float) -> void:
	if not Game.is_busy():
		var last: Dictionary = Progress.party.positions.get(Progress.character, {})
		var moved: bool = last.get("at") != _player.global_position or last.get("facing") != _player.facing
		if moved or _player.boost_left != last.get("left"):
			_remember()
			_dirty = true
		_checkpoint += delta
		if _dirty and (_checkpoint >= 3.0 or (not moved and _player.boost_left == 0)):
			Progress.save()
			_dirty = false
			_checkpoint = 0
	weather.refresh(_light, audio)
	var at := _player.get_global_transform_interpolated().origin
	if studio and studio.visible:
		at += studio.pan
	_camera.follow(at + Vector3.FORWARD * weather.look.lead, delta)
	_light.position = _camera.position - _camera.offset
	_dust.follow(at, delta)
	_shade.update(_player.place(), delta)
	_fader.update(_player.place(), _player.height(), delta)

	var room := _floor().room_at(_player.place())
	weather.follow(at, room)
	audio.profile = String(room.name) if room else ""
	if room:
		hud.show_place("%s · %s" % [_floor().title, room.title])
	hud.show_status(Progress.money, _player.boost_left)
	_here = null if Game.is_busy() else Interaction.nearest(_floor(), _player)
	var feet := _camera.unproject_position(at + Vector3(0, 0, 0.35))
	var prompt := Interaction.label(_here) if _here else ""
	if _here is Prop:
		var memory := Memory.at(_here)
		if memory and not memory.is_complete():
			prompt = "Recordar con %s  ·  %d/4" % [_player.person.name, memory.count()]
	hud.show_prompt(prompt, feet / Vector2(_view.size) * _picture.size)


func _input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if studio and event is InputEventKey and event.keycode == KEY_F2:
		if studio.visible or not Game.is_busy():
			get_viewport().set_input_as_handled()
			studio.toggle()
		return
	if not Game.is_busy() and ((event is InputEventKey and event.physical_keycode == KEY_R) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_BACK)):
		get_viewport().set_input_as_handled()
		Game.open_screen("album")
		return
	if not Game.is_busy() and not event.is_echo() and event.is_action_pressed("grupo"):
		get_viewport().set_input_as_handled()
		_open_group()


func _open_group() -> void:
	_remember()
	Game.requested_friend = ""
	await Game.open_screen("grupo")
	if Game.requested_friend:
		change_friend(Game.requested_friend)
		Game.requested_friend = ""


func _unhandled_input(event: InputEvent) -> void:
	if Game.is_busy() or event.is_echo():
		return
	if event.is_action_pressed("interactuar") and _here:
		get_viewport().set_input_as_handled()
		interact(_here)
	elif event.is_action_pressed("mochila"):
		get_viewport().set_input_as_handled()
		Game.open_screen("backpack")
	elif event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		menu.open()


## Tras un atropello se despierta en la parada de bus del mismo lugar.
func _on_player_hit(push: Vector2) -> void:
	Game.lock()
	await _player.be_hit(push)
	await travel(Game.floor_id(), String(_bus_portal().name))
	var paid := Progress.pay(CLINIC_COST)
	await Game.think("Me atropellaron... ¿quién me trajo hasta la parada?")
	await Game.think("Curitas y suero: %s. La próxima cruzo por el paso peatonal." % Game.money(paid))
	Game.unlock()


## La pantalla abierta tapa el juego: no hace falta moverlo ni dibujarlo.
func _on_screen_toggled(open: bool) -> void:
	_world.process_mode = PROCESS_MODE_DISABLED if open else PROCESS_MODE_INHERIT
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED if open else SubViewport.UPDATE_ALWAYS


func _put_player(at: Vector3, facing: int) -> void:
	_player.put(at, facing)
	_camera.jump_to(_player.global_position + Vector3.FORWARD * weather.look.lead)
	_shade.update(_player.place(), 0.0, true)


func _bus_portal() -> Portal:
	return _floor().find_portal("bus")


func _floor() -> Floor:
	return Game.floor_node


func _fit_window() -> void:
	_view.size = _camera.fit(get_window().size)
	sync_optics()


func sync_optics() -> void:
	var optics := _picture.material as ShaderMaterial
	optics.set_shader_parameter("half_view", tan(deg_to_rad(_camera.fov / 2)))
	optics.set_shader_parameter("slope", _camera.offset.z / _camera.offset.y)
	var look := weather.look
	if look:
		optics.set_shader_parameter("veil", look.rain_veil if weather.wet else look.hours[weather.hour].veil)
		for id: String in ["exposure", "veil_power", "shadow_tint", "light_tint", "saturation", "bloom"]:
			optics.set_shader_parameter(id, look.get(id))
