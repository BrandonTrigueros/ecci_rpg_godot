class_name Hud extends CanvasLayer
## Avisos sobre el juego: lugar, dinero, tecla de interacción y fundido a negro.

const FADE_SECONDS := 0.3

@onready var _place: Label = %Place
@onready var _status: Label = %Status
@onready var _prompt: Control = %Prompt
@onready var _prompt_label: Label = %PromptLabel
@onready var _key: Label = %Key
@onready var _controls: Label = %Controls
@onready var _fade: ColorRect = %Fade


const Art := preload("res://ui/campus_style.gd")


func _ready() -> void:
	for panel: PanelContainer in [$PlacePanel,$StatusPanel,$MissionPanel,$ControlsPanel]:
		var box := Art.frame(Color("0c1e2df2"),Color("365258"),14,7)
		box.border_width_left = 5
		box.border_color = Art.MINT if panel == $MissionPanel else Art.GOLD
		box.border_width_bottom = 1
		box.border_width_right = 0
		box.border_width_top = 0
		box.shadow_color = Color("040b1977")
		box.shadow_size = 3
		panel.add_theme_stylebox_override("panel",box)
	InputDevice.changed.connect(_show_controls)
	_show_controls()


func show_place(text: String) -> void:
	_place.text = text


func show_status(money: int, boost_left: float) -> void:
	%Mission.text = "%s · Grupo     /     %s" % [InputDevice.key_name("grupo"), LastSheetText.goal(Progress.episode)]
	_status.text = ("PRUEBA F2 · " if Game.main.studio and not Game.main.studio.initial.is_empty() else "") + Game.player.person.name + " · " + Game.money(money) + (" · Energía %d s" % ceili(boost_left) if boost_left > 0 else "")


## Tecla de interacción a los pies del personaje; sin texto se oculta.
func show_prompt(text: String, at: Vector2) -> void:
	_prompt.visible = text != ""
	if _prompt.visible:
		_prompt_label.text = text
		_prompt.reset_size()
		_prompt.position = (at - Vector2(_prompt.size.x / 2, 0)).round()


func fade(dark: bool) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0 if dark else 0.0, FADE_SECONDS)
	await tween.finished


func _show_controls() -> void:
	_key.text = InputDevice.key_name("interactuar")
	_controls.text = "%s: moverse · %s: interactuar · %s: mochila · %s: opciones" % [
		"Palanca" if InputDevice.gamepad else "WASD", InputDevice.key_name("interactuar"), InputDevice.key_name("mochila"), InputDevice.key_name("menu"),
	]
	_controls.text += " · %s: recuerdos" % ("Back" if InputDevice.gamepad else "R")
	if OS.is_debug_build() and not InputDevice.gamepad:
		_controls.text += " · F2: taller"
