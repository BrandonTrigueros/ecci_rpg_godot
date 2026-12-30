extends Screen
## Pizarra: se dibuja o se escribe, y al salir lo dibujado queda en la pizarra del aula.

const COLORS: Dictionary[String, Color] = { "Negro": Color("1d2733"), "Azul": Color("2456c4"), "Rojo": Color("c9302c"), "Verde": Color("1f8a4c") }
const ERASER := "Borrador"
const ERASER_SCALE := 4.0
## Con control: velocidad del lápiz en píxeles por segundo.
const PEN_SPEED := 420.0

var _tool := "Negro"
var _stroke: DrawingBoard.Stroke
var _buttons: Dictionary[String, Button] = {}

@onready var _board: DrawingBoard = %Board
@onready var _view: SubViewportContainer = %View
@onready var _width: Slider = %Width
@onready var _text: LineEdit = %Text


func _ready() -> void:
	var target := Game.target as Whiteboard
	if target and Progress.boards.has(target.key()):
		_board.base = ImageTexture.create_from_image(target.load_drawing())
	var group := ButtonGroup.new()
	for tool_name: String in COLORS.keys() + [ERASER]:
		var button := Button.new()
		button.text = tool_name
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.button_pressed = tool_name == _tool
		button.pressed.connect(func() -> void: _tool = tool_name)
		if COLORS.has(tool_name):
			button.icon = _swatch(COLORS[tool_name])
		%Tools.add_child(button)
		_buttons[tool_name] = button
	(%Undo as Button).pressed.connect(_board.undo)
	(%Clear as Button).pressed.connect(_board.clear)
	_view.gui_input.connect(_use_mouse)


func close() -> void:
	var target := Game.target as Whiteboard
	if target and _board.strokes:
		_board.pen = Vector2.INF
		_board.queue_redraw()
		await RenderingServer.frame_post_draw
		var picture := (%Canvas as SubViewport).get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		Progress.boards[target.key()] = picture.save_png_to_buffer()
		Progress.save()
		target.show_drawing(picture)
	super()


func _use_mouse(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if not mouse:
		return
	var point := mouse.position / _view.size * DrawingBoard.SIZE
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_start(point)
		else:
			_stroke = null
	elif event is InputEventMouseMotion and _stroke:
		_extend(point)


## Con control: la palanca mueve el lápiz, A dibuja y X cambia de color.
func _process(delta: float) -> void:
	var axis := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if axis.length() < 0.25:
		axis = Vector2.ZERO
	elif not _board.pen.is_finite():
		_board.pen = DrawingBoard.SIZE / 2
	if not _board.pen.is_finite():
		return
	_board.pen = (_board.pen + axis * PEN_SPEED * delta).clamp(Vector2.ZERO, DrawingBoard.SIZE)
	_board.queue_redraw()
	if not Input.is_joy_button_pressed(0, JOY_BUTTON_A):
		_stroke = null
	elif not _stroke:
		_start(_board.pen)
	elif axis:
		_extend(_board.pen)


func _input(event: InputEvent) -> void:
	var press := event as InputEventJoypadButton
	if not press or not press.pressed:
		return
	if press.button_index == JOY_BUTTON_X:
		var names := _buttons.keys()
		_tool = names[(names.find(_tool) + 1) % names.size()]
		_buttons[_tool].button_pressed = true
	if press.button_index in [JOY_BUTTON_A, JOY_BUTTON_X]:
		get_viewport().set_input_as_handled()


## Con texto escrito abajo, el clic lo coloca; si no, empieza un trazo.
func _start(point: Vector2) -> void:
	var stroke := DrawingBoard.Stroke.new()
	stroke.color = COLORS.get(_tool, DrawingBoard.BACKGROUND)
	stroke.width = _width.value * (ERASER_SCALE if _tool == ERASER else 1.0)
	stroke.points = [point]
	if _text.text and _tool != ERASER:
		stroke.text = _text.text
		stroke.width = 40 + _width.value * 4
		_text.clear()
		_text.release_focus()
	else:
		_stroke = stroke
	_board.add(stroke)


func _extend(point: Vector2) -> void:
	_stroke.points.append(point)
	_board.queue_redraw()


static func _swatch(color: Color) -> Texture2D:
	var picture := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	picture.fill(color)
	return ImageTexture.create_from_image(picture)
