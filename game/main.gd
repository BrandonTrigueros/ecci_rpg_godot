class_name Main extends Node
## Une todo: el piso actual, el jugador, la cámara y la interfaz.

const FLOORS := "res://scenes/floors/%s.tscn"
const CLINIC_COST := 500

@export var start_floor := "first"

var _here: Node3D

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
	Game.player = _player
	get_viewport().disable_3d = true
	_picture.texture = _view.get_texture()
	get_window().size_changed.connect(_fit_window)
	_fit_window()
	menu.new_game.connect(start_game)
	screens.toggled.connect(_on_screen_toggled)
	start_game()


## Coloca al personaje de la partida en el punto de inicio.
func start_game() -> void:
	_player.person = Game.people.get(Progress.character, Game.people.player)
	_player.boost_left = 0.0
	load_floor(start_floor)
	_put_player(_floor().get_node("%Inicio").global_position, Facing.UP)


func load_floor(id: String) -> void:
	if Game.floor_node:
		Game.floor_node.free()
	var scene: Floor = (load(FLOORS % id) as PackedScene).instantiate()
	_world.add_child(scene)
	Game.floor_node = scene
	_player.floor_node = scene
	for npc in scene.npcs.duplicate():
		# El amigo que se está jugando no aparece en el mapa.
		if npc.person == _player.person:
			scene.npcs.erase(npc)
			npc.free()
	if scene.traffic:
		scene.traffic.player_hit.connect(_on_player_hit)
	_light.set_indoor(scene.indoor)
	_shade.setup(scene)
	_fader.setup(scene)


## Funde a negro, cambia de piso y aparece en uno de sus portales.
func travel(floor_id: String, portal_id: String) -> void:
	Game.lock()
	await hud.fade(true)
	load_floor(floor_id)
	var portal := _floor().find_portal(portal_id)
	_put_player(portal.arrival(), portal.arrive_facing)
	Game.unlock()
	hud.fade(false)


func ride_bus(stop: Node3D) -> void:
	Game.lock()
	await _floor().traffic.call_bus(Vector2(stop.global_position.x, stop.global_position.z))
	var portal := _bus_portal()
	await travel(portal.target_floor, portal.target_portal)
	Game.unlock()


func interact(node: Node3D) -> void:
	Game.lock()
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
		await (node as Prop).interact()
	Game.target = null
	Game.unlock()


func _physics_process(_delta: float) -> void:
	if Game.is_busy():
		return
	var portal := _floor().portal_at(_player.place())
	if portal:
		travel(portal.target_floor, portal.target_portal)


func _process(delta: float) -> void:
	var at := _player.get_global_transform_interpolated().origin
	_camera.follow(at, delta)
	_light.position = _camera.position - FollowCamera.OFFSET
	_dust.follow(at, delta)
	_shade.update(_player.place(), delta)
	_fader.update(_player.place(), _player.height(), delta)

	var room := _floor().room_at(_player.place())
	if room:
		hud.show_place("%s · %s" % [_floor().title, room.title])
	hud.show_status(Progress.money, _player.boost_left)
	_here = null if Game.is_busy() else Interaction.nearest(_floor(), _player)
	var feet := _camera.unproject_position(at + Vector3(0, _player.height(), 0.35))
	hud.show_prompt(Interaction.label(_here) if _here else "", feet / Vector2(_view.size) * _picture.size)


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
	_camera.jump_to(at)
	_shade.update(_player.place(), 0.0, true)


func _bus_portal() -> Portal:
	return _floor().portals.filter(func(portal: Portal) -> bool: return portal.only_by_code)[0]


func _floor() -> Floor:
	return Game.floor_node


func _fit_window() -> void:
	_view.size = _camera.fit(get_window().size)
	(_picture.material as ShaderMaterial).set_shader_parameter("half_view", tan(deg_to_rad(_camera.fov / 2)))
