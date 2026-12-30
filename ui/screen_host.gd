class_name ScreenHost extends CanvasLayer
## Abre pantallas completas: el juego se apaga a negro y aparece la otra.

signal toggled(open: bool)

const FOLDER := "res://scenes/screens/%s.tscn"
const FADE_SECONDS := 0.26

var _current: Screen
var _fading := false

@onready var _back: ColorRect = %Back
@onready var _content: VBoxContainer = %Content
@onready var _title: Label = %Title
@onready var _exit: Button = %Exit


func _ready() -> void:
	hide()
	_exit.pressed.connect(func() -> void: if _current: _current.close())


func open(id: String) -> void:
	Game.lock()
	_content.modulate.a = 0.0
	_back.modulate.a = 0.0
	show()
	await _fade(_back, 1.0)
	toggled.emit(true)
	_current = (load(FOLDER % id) as PackedScene).instantiate()
	_current.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_title.text = _current.title
	_exit.text = "Salir (%s)" % InputDevice.key_name("volver")
	_content.add_child(_current)
	await _fade(_content, 1.0)
	await _current.closed
	await _fade(_content, 0.0)
	_current.free()
	_current = null
	toggled.emit(false)
	await _fade(_back, 0.0)
	hide()
	Game.unlock()


func _fade(node: CanvasItem, alpha: float) -> void:
	_fading = true
	var tween := create_tween()
	tween.tween_property(node, "modulate:a", alpha, FADE_SECONDS)
	await tween.finished
	_fading = false


func _input(event: InputEvent) -> void:
	if not _current or _fading or event.is_echo():
		return
	if event.is_action_pressed("volver"):
		get_viewport().set_input_as_handled()
		_current.close()
