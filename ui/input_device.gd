extends Node
## Recuerda si se está jugando con teclado o con control, para mostrar la tecla correcta.

signal changed

const KEYBOARD: Dictionary[String, String] = { "grupo": "Tab", "interactuar": "E", "mochila": "I", "menu": "Esc", "volver": "Esc", "continuar": "E" }
const GAMEPAD: Dictionary[String, String] = { "grupo": "X", "interactuar": "A", "mochila": "Y", "menu": "Start", "volver": "B", "continuar": "A" }

var gamepad := false


func key_name(action: String) -> String:
	return GAMEPAD[action] if gamepad else KEYBOARD[action]


func _input(event: InputEvent) -> void:
	var stick := event as InputEventJoypadMotion
	var from_gamepad := event is InputEventJoypadButton or (stick and absf(stick.axis_value) > 0.5)
	if from_gamepad == gamepad or not (from_gamepad or event is InputEventKey):
		return
	gamepad = from_gamepad
	changed.emit()
