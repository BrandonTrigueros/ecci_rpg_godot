class_name OptionsMenu extends CanvasLayer
## Menú de pausa: cambiar de personaje, pantalla completa, partida nueva y salir.

## La partida empieza de nuevo desde el inicio.
signal new_game

@onready var _main: Control = %Main
@onready var _characters: Control = %Characters
@onready var _confirm: Control = %Confirm
@onready var _character_list: HBoxContainer = %CharacterList
@onready var _fullscreen: Button = %Fullscreen


func _ready() -> void:
	hide()
	%ChangeCharacter.pressed.connect(_show_characters)
	%NewGame.pressed.connect(func() -> void: _show_section(_confirm, %Cancel))
	%Cancel.pressed.connect(_show_main)
	%Accept.pressed.connect(func() -> void:
		Progress.reset()
		_close()
		new_game.emit())
	%Resume.pressed.connect(_close)
	%Quit.pressed.connect(func() -> void:
		Progress.save()
		get_tree().quit())
	_fullscreen.pressed.connect(_toggle_fullscreen)
	for id in Game.people:
		if Game.people[id].playable:
			_add_character(id, Game.people[id])


func open() -> void:
	Game.lock()
	get_tree().paused = true
	show()
	_show_main()


func _close() -> void:
	hide()
	get_tree().paused = false
	# Espera un momento para que la misma pulsación no vuelva a abrirlo.
	await get_tree().process_frame
	Game.unlock()


func _show_main() -> void:
	_fullscreen.text = "Pantalla completa: %s" % ("sí" if _is_fullscreen() else "no")
	_show_section(_main, %Resume)


func _show_characters() -> void:
	_show_section(_characters, _character_list.get_node(Progress.character if _character_list.has_node(Progress.character) else "player"))


func _show_section(section: Control, focused: Control) -> void:
	for other: Control in [_main, _characters, _confirm]:
		other.visible = other == section
	focused.grab_focus()


func _add_character(id: String, person: Person) -> void:
	var face := AtlasTexture.new()
	face.atlas = person.sheet
	face.region = Rect2(person.idle * person.frame, 0, person.frame, person.frame)
	var option := Button.new()
	option.name = id
	option.text = person.name
	option.icon = face
	option.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	option.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	option.expand_icon = true
	option.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	option.custom_minimum_size = Vector2(110, 124)
	option.pressed.connect(func() -> void:
		await _close()
		Game.main.change_friend(id))
	_character_list.add_child(option)


func _is_fullscreen() -> bool:
	return get_window().mode == Window.MODE_FULLSCREEN


func _toggle_fullscreen() -> void:
	get_window().mode = Window.MODE_WINDOWED if _is_fullscreen() else Window.MODE_FULLSCREEN
	_show_main()
	_fullscreen.grab_focus()


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if event.is_action_pressed("volver") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		if _main.visible:
			_close()
		else:
			_show_main()
	else:
		UiFocus.handle(event, get_viewport())
