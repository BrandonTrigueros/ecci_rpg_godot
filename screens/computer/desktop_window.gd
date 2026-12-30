class_name DesktopWindow extends PanelContainer
## Ventana del escritorio: se arrastra por su barra, se minimiza, se maximiza y se cierra.

signal closed

## Lo que siempre queda a la vista al arrastrarla.
const VISIBLE_EDGE := 90.0

var _grab := Vector2.INF
## Lugar al que vuelve al dejar de estar maximizada.
var _restored := Rect2()

@onready var _bar: Control = %Bar


func _ready() -> void:
	_bar.gui_input.connect(_drag)
	(%Minimize as Button).pressed.connect(hide)
	(%Maximize as Button).pressed.connect(_toggle_maximized)
	(%Close as Button).pressed.connect(func() -> void:
		closed.emit()
		queue_free())


func set_up(title: String, icon: Texture2D, content: Control) -> void:
	(%Title as Label).text = title
	(%Icon as TextureRect).texture = icon
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(%Body as Container).add_child(content)


func _toggle_maximized() -> void:
	var area := (get_parent() as Control).size
	if size == area:
		position = _restored.position
		size = _restored.size
	else:
		_restored = get_rect()
		position = Vector2.ZERO
		size = area


func _drag(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_grab = click.position if click.pressed else Vector2.INF
	elif event is InputEventMouseMotion and _grab.is_finite():
		var area := (get_parent() as Control).size
		var wanted := position + (event as InputEventMouseMotion).position - _grab
		position = wanted.clamp(Vector2(VISIBLE_EDGE - size.x, 0), area - Vector2.ONE * VISIBLE_EDGE)
