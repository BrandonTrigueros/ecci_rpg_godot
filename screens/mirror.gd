extends Screen
## Espejo del baño: refleja al personaje; se empaña y se limpia con el dedo.

const POSES: Dictionary[String, int] = { "abajo": Facing.DOWN, "izquierda": Facing.LEFT, "derecha": Facing.RIGHT, "arriba": Facing.UP }
## Radio del dedo, en píxeles del reflejo.
const FINGER := 4
const STEAM_COLOR := Color("dfeaedd9")

var _pose := "abajo"
var _steam := Image.create_empty(140, 160, false, Image.FORMAT_RGBA8)
var _steam_texture := ImageTexture.create_from_image(_steam)
var _last := Vector2.INF

@onready var _glass: Control = %Glass


func _ready() -> void:
	_glass.draw.connect(_draw_glass)
	_glass.gui_input.connect(_wipe)
	(%Breathe as Button).pressed.connect(_breathe)
	for action: String in POSES:
		var button := get_node_or_null("%" + action.capitalize()) as Button
		if button:
			button.pressed.connect(_turn.bind(action))


func _input(event: InputEvent) -> void:
	for action: String in POSES:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			_turn(action)
	if event.is_action_pressed("continuar"):
		get_viewport().set_input_as_handled()
		_breathe()


func _turn(action: String) -> void:
	_pose = action
	_glass.queue_redraw()


func _breathe() -> void:
	_steam.fill(STEAM_COLOR)
	_steam_texture.update(_steam)
	_glass.queue_redraw()


## El reflejo mide 140x160 y se amplía al tamaño del vidrio.
func _draw_glass() -> void:
	var size_px := Vector2(_steam.get_size())
	var factor := _glass.size / size_px
	_glass.draw_set_transform(Vector2.ZERO, 0, factor)
	var light := Color("b9d3d8")
	var dark := Color("6f929c")
	var middle := light.lerp(dark, 0.5)
	_glass.draw_polygon([Vector2.ZERO, Vector2(size_px.x, 0), size_px, Vector2(0, size_px.y)], [light, middle, dark, middle])
	for line in range(20, int(size_px.y), 20):
		_glass.draw_rect(Rect2(0, line, size_px.x, 1), Color(1, 1, 1, 0.25))
		_glass.draw_rect(Rect2(line, 0, 1, size_px.y), Color(1, 1, 1, 0.25))
	var person := Game.player.person
	_glass.draw_set_transform(Vector2(_glass.size.x, 0), 0, factor * Vector2(-1, 1))
	_glass.draw_texture_rect_region(person.sheet, Rect2(-10, 20, 160, 160), Rect2(person.idle * person.frame, POSES[_pose] * person.frame, person.frame, person.frame))
	_glass.draw_set_transform(Vector2.ZERO, 0, factor)
	_glass.draw_colored_polygon([Vector2(13, 0), Vector2(50, 0), Vector2(0, 87), Vector2(0, 30)], Color(1, 1, 1, 0.11))
	_glass.draw_texture(_steam_texture, Vector2.ZERO)


func _wipe(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if not mouse:
		return
	if not mouse.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_last = Vector2.INF
		return
	var point := mouse.position / _glass.size * Vector2(_steam.get_size())
	var from := _last if _last.is_finite() else point
	for i in range(0, ceili(from.distance_to(point)) + 1):
		_clean(from.move_toward(point, i))
	_last = point
	_steam_texture.update(_steam)
	_glass.queue_redraw()


func _clean(center: Vector2) -> void:
	for dy in range(-FINGER, FINGER + 1):
		var half := roundi(sqrt(FINGER * FINGER - dy * dy))
		_steam.fill_rect(Rect2i(roundi(center.x) - half, roundi(center.y) + dy, half * 2 + 1, 1), Color.TRANSPARENT)
