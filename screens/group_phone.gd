extends Screen
## Una conversación y el cambio de perspectiva. El mundo se reemplaza después del fundido.
const Art := preload("res://ui/campus_style.gd")
const Banner := preload("res://ui/campus_banner.gd")
const GOLD := Art.GOLD
const MINT := Art.MINT
const MUTED := Art.MUTED

@onready var _chat: VBoxContainer = %Chat
@onready var _contacts: VBoxContainer = %Contacts


func _ready() -> void:
	var ep := Progress.episode
	var late := ep.step in ["review", "bus", "end"]
	$Row/Left.add_theme_stylebox_override("panel", Art.frame(Color("0e1e2c"),Color("335062"),20,14))
	$Row/Right.add_theme_stylebox_override("panel", Art.frame(Color("102731"),Color("345c60"),18,18))
	var header := HBoxContainer.new()
	_chat.add_child(header)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation",6)
	header.add_child(info)
	_heading(info,"LOS CUATRO",GOLD)
	_line(info,LastSheetText.goal(ep),MINT,24)
	header.add_child(Banner.new())
	_line(_chat, "SALIDA    /    BUS INTERNO" if late else "TARDE DE ENTREGA",MUTED,17)
	if ep.step == "end":
		_line(_chat, LastSheetText.NOTES[ep.memory()])
		_line(_chat, "Los cuatro en el bus" if ep.outcome == "together" else "Dos buses distintos", GOLD)
	else:
		for message: String in LastSheetText.CHATS[ep.step]:
			_bubble(message)
		if ep.step in ["debug", "printer", "rescue", "review"]:
			_bubble(LastSheetText.ROLE[Progress.character])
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
	_line(_chat, LastSheetText.GUIDE[ep.step], MUTED,20)
	_heading(_contacts, "CAMBIAR DE AMIGO", GOLD)
	for id: String in LastSheet.FRIENDS:
		_contact(id)
	_line(_contacts, "El grupo comparte el proyecto y las hojas. Cada uno guarda su plata y su mochila.", MUTED, 19)
	if ep.step == "invitation":
		_reply("Les guardo campo. Nos vamos juntos.", true)
		_reply("No me esperen. Nos vemos allá.", false)
		(_chat.get_child(-2) as Button).grab_focus()
	else:
		(_contacts.get_node(Progress.character) as Button).grab_focus()


func _heading(parent: VBoxContainer, text: String, color: Color) -> void:
	_line(parent,text,color,13)
	parent.get_child(-1).add_theme_font_override("font",Art.PIXEL)


func _bubble(message: String) -> void:
	var pair := message.split("   ",false,1)
	var actor := ""
	for id: String in LastSheet.FRIENDS:
		if Game.people[id].name == pair[0]:
			actor = id
	if not actor or pair.size()!=2:
		_line(_chat,message)
		return
	var mine := actor == Progress.character
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	_chat.add_child(row)
	var tint: Color = Art.TINT[actor]
	var avatar := PanelContainer.new()
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.add_theme_stylebox_override("panel",Art.frame(Art.INK.lerp(tint,0.25),tint,2,2))
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2(42,42)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture = Art.portrait(Game.people[actor],true)
	avatar.add_child(face)
	var bubble := PanelContainer.new()
	var style := Art.frame(Color("18413f") if mine else Color("1c3244"),Color("28545a") if mine else Color("284053"),13,4)
	if mine:
		style.corner_radius_bottom_right = 0
	else:
		style.corner_radius_bottom_left = 0
	bubble.add_theme_stylebox_override("panel",style)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",0)
	bubble.add_child(body)
	_line(body,pair[0],tint,18)
	_line(body,pair[1],Art.PAPER,22)
	var font := get_theme_default_font()
	bubble.custom_minimum_size.x = clampf(font.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+34,130,590)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap if mine else avatar)
	row.add_child(bubble)
	row.add_child(avatar if mine else gap)


func _contact(id: String) -> void:
	var person := Game.people[id]
	var active := id == Progress.character
	var where: Dictionary = Progress.party.positions.get(id, {})
	var balance: int = Progress.money if active else Progress.party.inactive.get(id, {}).get("money", 0)
	var tint: Color = Art.TINT[id]
	var option := Button.new()
	Art.button(option, Color("1b4945") if active else Color("172f3d"),tint)
	option.name = id
	option.text = "%s%s    %s\n%s" % [person.name, "  ·  VOS" if active else "", Game.money(balance), where.get("room", "ECCI")]
	option.icon = Art.portrait(person)
	option.expand_icon = true
	option.custom_minimum_size.y = 90
	option.add_theme_color_override("font_color",tint)
	option.pressed.connect(func() -> void:
		Game.requested_friend = id
		close())
	_contacts.add_child(option)


func _reply(message: String, wait: bool) -> void:
	var option := Button.new()
	Art.button(option,Color("1a4143") if wait else Color("1a3041"),MINT)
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
