extends Screen

var page := 0
var _list := VBoxContainer.new()


func _ready() -> void:
	add_child(_list)
	_list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 48)
	_list.add_theme_constant_override("separation", 12)
	_show_page()


func _show_page() -> void:
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var id: String = CampusStory.MEMORIES.keys()[page]
	var entry: Dictionary = CampusStory.MEMORIES[id]
	_line("%s     ·     %d de 4" % [entry.title, CampusStory.count(id)], Color("ffcf87"))
	_line(entry.place + "   /   Cambiá de amigo y volvé al lugar para recordar.", Color("9fb6cb"))
	for actor: String in LastSheet.FRIENDS:
		var known := Progress.facts.has(id + "/" + actor)
		_line(Game.people[actor].name + "    " + (entry[actor] if known else "Aún no lo recuerda."), Color("f7edda") if known else Color("8999ac"))
	if Progress.facts.has(id):
		_line(entry.together, Color("89dfbf"))
	if CampusStory.MEMORIES.size() > 1:
		var more := Button.new()
		more.text = "Siguiente recuerdo"
		more.pressed.connect(func() -> void:
			page = (page + 1) % CampusStory.MEMORIES.size()
			_show_page())
		_list.add_child(more)
		more.grab_focus()


func _line(message: String, tint: Color) -> void:
	var line := Label.new()
	line.text = message
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_color_override("font_color", tint)
	line.add_theme_font_size_override("font_size", 23)
	_list.add_child(line)


func _input(event: InputEvent) -> void:
	UiFocus.handle(event, get_viewport())
