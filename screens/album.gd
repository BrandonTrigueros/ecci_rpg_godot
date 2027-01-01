extends Screen

const Style := preload("res://ui/campus_style.gd")
const Photo := preload("res://screens/plaza_photo.gd")
var page := 0
var _list := VBoxContainer.new()
var _more := Button.new()
var _scroll := ScrollContainer.new()


func _ready() -> void:
	var layout := VBoxContainer.new()
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 26)
	layout.add_theme_constant_override("separation", 14)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	layout.add_child(_scroll)
	_scroll.add_child(_list)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 16)
	layout.add_child(_more)
	_more.visible = CampusStory.MEMORIES.size() > 1
	Style.button(_more, Style.INK, Style.GOLD)
	_more.pressed.connect(func() -> void:
		page = (page + 1) % CampusStory.MEMORIES.size()
		_show_page())
	_show_page()
	if _more.visible:
		_more.grab_focus()


func _show_page() -> void:
	for old in _list.get_children():
		old.free()
	_scroll.scroll_vertical = 0
	var keys := CampusStory.MEMORIES.keys()
	var id: String = keys[page]
	var entry: Dictionary = CampusStory.MEMORIES[id]
	var count := CampusStory.count(id)
	var title := _line(_list, "%02d   /   %s     ·     %d de 4" % [page+1, entry.title, count], Style.GOLD)
	title.add_theme_font_override("font", Style.PIXEL)
	title.add_theme_font_size_override("font_size", 21)
	_line(_list, entry.place + ("   ·   Volvé con cada amigo para recordar." if count < 4 else ""), Style.MUTED)
	var spread := HBoxContainer.new()
	_list.add_child(spread)
	spread.add_theme_constant_override("separation", 22)
	var voices := VBoxContainer.new()
	voices.size_flags_horizontal = SIZE_EXPAND_FILL
	spread.add_child(voices)
	voices.add_theme_constant_override("separation", 7)
	for actor: String in LastSheet.FRIENDS:
		var known := Progress.facts.has(id + "/" + actor)
		var person: Person = Game.people[actor]
		var tint: Color = Style.TINT[actor] if known else Style.MUTED
		var panel := PanelContainer.new()
		voices.add_child(panel)
		panel.add_theme_stylebox_override("panel",Style.frame(Style.INK,tint.darkened(0.57),14,12))
		var row := HBoxContainer.new()
		panel.add_child(row)
		row.add_theme_constant_override("separation", 13)
		var face := TextureRect.new()
		face.texture = Style.portrait(person,true)
		face.texture_filter = TEXTURE_FILTER_NEAREST
		face.custom_minimum_size = Vector2(56,56)
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.modulate = Color.WHITE if known else Color("596a76")
		row.add_child(face)
		var name_tag := _line(row,person.name,tint)
		name_tag.size_flags_horizontal = SIZE_FILL
		name_tag.custom_minimum_size.x = 92
		_line(row,entry[actor] if known else "Aún no lo recuerda.",Style.PAPER if known else Style.MUTED)
	if id == "foto" and Progress.facts.has("reflejo"):
		var printout := VBoxContainer.new()
		printout.size_flags_horizontal = SIZE_EXPAND_FILL
		printout.size_flags_stretch_ratio = 0.49
		spread.add_child(printout)
		printout.add_child(Photo.new())
		var caption := "El bus por el cielo" if Progress.facts.has("invertida") else "Cuatro reflejos y un cisne"
		_line(printout,caption,Style.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elif Progress.facts.has(id):
		_line(_list,entry.together,Style.MINT)
	var next: String = keys[(page+1) % keys.size()]
	_more.text = "Siguiente recuerdo     /     " + CampusStory.MEMORIES[next].title


func _line(parent: Container, message: String, tint: Color) -> Label:
	var line := Label.new()
	line.text = message
	line.size_flags_horizontal = SIZE_EXPAND_FILL
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_color_override("font_color", tint)
	line.add_theme_font_size_override("font_size", 21)
	parent.add_child(line)
	return line


func _input(event: InputEvent) -> void:
	UiFocus.handle(event, get_viewport())
