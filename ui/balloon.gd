class_name Balloon extends CanvasLayer
## Conversación con la cara del personaje en grande. La maneja Game.talk().

signal _advanced
signal _chosen(index: int)

const CHARACTERS_PER_SECOND := 42.0

var _typing := false
var _waiting := false

@onready var _portrait: Portrait = %Portrait
@onready var _name: Label = %Name
@onready var _text: Label = %Text
@onready var _choices: VBoxContainer = %Choices
@onready var _hint: Label = %Hint


func _ready() -> void:
	hide()


## Muestra una línea con sus respuestas y devuelve el identificador de la que sigue.
func show_line(line: DialogueLine, person: Person) -> String:
	var responses := line.responses.filter(func(response: DialogueResponse) -> bool: return response.is_allowed)
	await _type(line.text, person)
	var next := line.next_id
	if responses.is_empty():
		await _wait()
	else:
		next = responses[await _choose(responses)].next_id
	hide()
	return next


func show_text(text: String, person: Person) -> void:
	await _type(text, person)
	await _wait()
	hide()


## Escribe letra por letra; avanzar durante la escritura la completa.
func _type(text: String, person: Person) -> void:
	for old in _choices.get_children():
		old.queue_free()
	if _portrait.person != person:
		_portrait.person = person
	_name.text = person.name
	_text.text = text
	_text.visible_characters = 0
	_hint.text = "%s: continuar" % InputDevice.key_name("continuar")
	show()
	_portrait.talking = true
	_typing = true
	var shown := 0.0
	while _typing and shown < text.length():
		await get_tree().process_frame
		shown += get_process_delta_time() * CHARACTERS_PER_SECOND
		_text.visible_characters = int(shown)
	_typing = false
	_text.visible_characters = -1
	_portrait.talking = false


func _wait() -> void:
	_waiting = true
	await _advanced
	_waiting = false


func _choose(responses: Array) -> int:
	_hint.text = "↑ ↓ y %s: elegir" % InputDevice.key_name("continuar")
	for i in responses.size():
		var button := Button.new()
		button.text = responses[i].text
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		button.pressed.connect(_chosen.emit.bind(i))
		_choices.add_child(button)
	UiFocus.chain(_choices)
	return await _chosen


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	var clicked := event is InputEventMouseButton and event.is_pressed()
	if _choices.get_child_count() > 0 and not _typing and not _waiting:
		if event.is_action_pressed("volver"):
			# Volver elige la última respuesta, que siempre es la de salir.
			get_viewport().set_input_as_handled()
			_chosen.emit(_choices.get_child_count() - 1)
		else:
			UiFocus.handle(event, get_viewport())
	elif clicked or event.is_action_pressed("continuar") or event.is_action_pressed("volver"):
		get_viewport().set_input_as_handled()
		if _typing:
			_typing = false
		elif _waiting:
			_advanced.emit()
