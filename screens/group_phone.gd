extends Screen
## Una conversación y el cambio de perspectiva. El mundo se reemplaza después del fundido.
const GOLD := Color("ffd781")
const MINT := Color("84e2c6")
const MUTED := Color("b9c6db")

@onready var _chat: VBoxContainer = %Chat
@onready var _contacts: VBoxContainer = %Contacts


func _ready() -> void:
	var ep := Progress.episode
	var late := ep.step in ["review", "bus", "end"]
	_line(_chat, "LOS CUATRO     /     " + ("Salida" if late else "Tarde de entrega"), GOLD)
	_line(_chat, LastSheetText.goal(ep), MINT, 27)
	if ep.step == "end":
		_line(_chat, LastSheetText.NOTES[ep.memory()])
		_line(_chat, "Los cuatro en el bus" if ep.outcome == "together" else "Dos buses distintos", GOLD)
	else:
		for message: String in LastSheetText.CHATS[ep.step]:
			_line(_chat, message)
		if ep.step in ["debug", "printer", "rescue", "review"]:
			_line(_chat, LastSheetText.ROLE[Progress.character], MUTED)
	if ep.step != "invitation":
		var author := Game.people[ep.helpers.reply].name
		_line(_chat, author + ("   Les guardo campo." if ep.promise else "   No me esperen."), GOLD, 19)
	if ep.route:
		var note := "   /   Nota del grupo   %d" % ep.grade if ep.grade >= 0 else ""
		_line(_chat, LastSheetText.METHODS[ep.route] + note, MINT)
	if ep.helpers:
		_line(_chat, LastSheetText.logbook(ep), MUTED, 18)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat.add_child(spacer)
	_line(_chat, LastSheetText.GUIDE[ep.step], MUTED)
	_line(_contacts, "CAMBIAR DE AMIGO", GOLD)
	for id: String in LastSheet.FRIENDS:
		_contact(id)
	_line(_contacts, "El grupo comparte el proyecto y las hojas. Cada uno guarda su plata y su mochila.", MUTED, 19)
	if ep.step == "invitation":
		_reply("Les guardo campo. Nos vamos juntos.", true)
		_reply("No me esperen. Nos vemos allá.", false)
		(_chat.get_child(-2) as Button).grab_focus()
	else:
		(_contacts.get_node(Progress.character) as Button).grab_focus()


func _contact(id: String) -> void:
	var person := Game.people[id]
	var active := id == Progress.character
	var where: Dictionary = Progress.party.positions.get(id, {})
	var balance: int = Progress.money if active else Progress.party.inactive.get(id, {}).get("money", 0)
	var face := AtlasTexture.new()
	face.atlas = person.sheet
	face.region = Rect2(person.idle * person.frame, 0, person.frame, person.frame)
	var option := Button.new()
	option.name = id
	option.text = "%s   ·   %s%s\n%s" % [person.name, Game.money(balance), "   /   Vos" if active else "", where.get("room", "ECCI")]
	option.icon = face
	option.expand_icon = true
	option.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	option.alignment = HORIZONTAL_ALIGNMENT_LEFT
	option.custom_minimum_size = Vector2(0, 91)
	option.add_theme_font_size_override("font_size", 21)
	if active:
		option.add_theme_color_override("font_color", MINT)
	option.pressed.connect(func() -> void:
		Game.requested_friend = id
		close())
	_contacts.add_child(option)


func _reply(message: String, wait: bool) -> void:
	var option := Button.new()
	option.text = message
	option.custom_minimum_size.y = 48
	option.pressed.connect(func() -> void:
		Progress.begin_episode(wait)
		close())
	_chat.add_child(option)


func _line(column: VBoxContainer, message: String, color := Color("f5eddd"), pixels := 22) -> void:
	var line := Label.new()
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_color_override("font_color", color)
	line.add_theme_font_size_override("font_size", pixels)
	line.text = message
	column.add_child(line)


func _input(event: InputEvent) -> void:
	if event.is_echo() or (Game.main and Game.main.screens._fading):
		return
	if event.is_action_pressed("grupo"):
		get_viewport().set_input_as_handled()
		close()
	else:
		UiFocus.handle(event, get_viewport())
