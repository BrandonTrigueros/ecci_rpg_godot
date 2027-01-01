class_name LookPanel extends PanelContainer
## Retoca en vivo el perfil de arte del lugar y los acabados, y los guarda en `content/`.
## Los controles salen solos de los @export de ArtProfile, ArtHour y Finish: una propiedad nueva aparece aquí.

const WIDTH := 400
## Alcance de los controles de un vector, como la posición del sol.
const SPAN := 20.0


## Un grupo de propiedades de `source`, que se guarda en el archivo de `file`.
class Section:
	var label := ""
	var source: Resource
	var group := ""
	var file: Resource


var _sections: Array[Section] = []
## Cómo estaba cada archivo antes de tocarlo.
var _originals: Dictionary[Resource, Resource] = {}
var _look: ArtProfile
var _hour := -1
var _picker := OptionButton.new()
var _rows := GridContainer.new()
var _scroll := ScrollContainer.new()
var _note := Label.new()


func _ready() -> void:
	set_anchors_preset(PRESET_TOP_RIGHT)
	grow_horizontal = GROW_DIRECTION_BEGIN
	offset_right = -14
	offset_top = 72
	custom_minimum_size.x = WIDTH
	var box := VBoxContainer.new()
	add_child(box)
	box.add_child(_picker)
	_picker.item_selected.connect(func(_index: int) -> void: _fill())
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	box.add_child(_scroll)
	_scroll.add_child(_rows)
	_rows.columns = 2
	_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	for pair: Array in [["Deshacer", undo], ["Guardar archivo", save]]:
		var button := Button.new()
		button.text = pair[0]
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(pair[1])
		buttons.add_child(button)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_note)
	for control: Control in [_picker, _note] + buttons.get_children():
		control.add_theme_font_size_override("font_size", 18)


func _process(_delta: float) -> void:
	var weather := Game.main.weather
	if is_visible_in_tree() and (weather.look != _look or weather.hour != _hour):
		_look = weather.look
		_hour = weather.hour
		_list_sections()


func has_focus_inside() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused != null and is_ancestor_of(focused)


## Primero la hora actual, después los grupos del perfil y al final los acabados, que son de todo el juego.
func _list_sections() -> void:
	var finishes: FinishSet = load(FinishSet.PATH)
	_sections.clear()
	_add_section(CampusStory.TIMES[_hour], _look.hours[_hour], "", _look)
	for property in _look.get_property_list():
		if property.usage & PROPERTY_USAGE_GROUP and property.name != "Resource":
			_add_section(property.name, _look, property.name, _look)
	for finish in finishes.finishes:
		_add_section("Acabado " + finish.name, finish, "", finishes)
	for file: Resource in [_look, finishes]:
		if not _originals.has(file):
			_originals[file] = file.duplicate(true)
	var chosen := maxi(_picker.selected, 0)
	_picker.clear()
	for section in _sections:
		_picker.add_item(("%s · " % _look.resource_path.get_file().get_basename() if section.file == _look else "") + section.label)
	_picker.select(mini(chosen, _sections.size() - 1))
	_fill()


func _add_section(label: String, source: Resource, group: String, file: Resource) -> void:
	var section := Section.new()
	section.label = label
	section.source = source
	section.group = group
	section.file = file
	_sections.append(section)


func _fill() -> void:
	for old in _rows.get_children():
		old.free()
	var section := _sections[_picker.selected]
	var group := ""
	for property in section.source.get_property_list():
		if property.usage & (PROPERTY_USAGE_CATEGORY | PROPERTY_USAGE_GROUP):
			group = property.name if property.usage & PROPERTY_USAGE_GROUP else ""
		elif property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_EDITOR and group == section.group:
			_add_property(section, property)
	_note.text = section.file.resource_path.trim_prefix("res://")
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, get_viewport_rect().size.y - 260)
	reset_size()


func _add_property(section: Section, property: Dictionary) -> void:
	var source := section.source
	var id: String = property.name
	var value: Variant = source.get(id)
	var change := func(new_value: Variant) -> void:
		source.set(id, new_value)
		_apply(section)
	match property.type:
		TYPE_COLOR:
			var picker := ColorPickerButton.new()
			picker.color = value
			picker.edit_alpha = false
			picker.color_changed.connect(change)
			_add_row(id.capitalize(), picker)
		TYPE_BOOL:
			var check := CheckButton.new()
			check.button_pressed = value
			check.toggled.connect(change)
			_add_row(id.capitalize(), check)
		TYPE_VECTOR3:
			for axis in 3:
				_add_slider("%s %s" % [id.capitalize(), "XYZ"[axis]], value[axis], [-SPAN, SPAN, 0.5], func(amount: float) -> void:
					var moved: Vector3 = source.get(id)
					moved[axis] = amount
					change.call(moved))
		TYPE_FLOAT, TYPE_INT:
			if property.hint == PROPERTY_HINT_ENUM:
				var options := OptionButton.new()
				for option: String in property.hint_string.split(","):
					options.add_item(option.get_slice(":", 0))
				options.select(value)
				options.item_selected.connect(change)
				_add_row(id.capitalize(), options)
			elif property.hint == PROPERTY_HINT_RANGE:
				_add_slider(id.capitalize(), value, Array(property.hint_string.split_floats(",")), change)


func _add_slider(label: String, value: float, limits: Array, change: Callable) -> void:
	var slider := HSlider.new()
	slider.min_value = limits[0]
	slider.max_value = limits[1]
	slider.step = limits[2]
	slider.value = value
	var tag := _add_row(label, slider)
	tag.text = "%s  %.2f" % [label, value]
	slider.value_changed.connect(func(amount: float) -> void:
		tag.text = "%s  %.2f" % [label, amount]
		change.call(amount))


func _add_row(label: String, control: Control) -> Label:
	var tag := Label.new()
	tag.text = label
	tag.custom_minimum_size.x = 190
	tag.add_theme_font_size_override("font_size", 17)
	_rows.add_child(tag)
	control.custom_minimum_size.y = 26
	control.size_flags_horizontal = SIZE_EXPAND_FILL
	control.size_flags_vertical = SIZE_SHRINK_CENTER
	control.add_theme_font_size_override("font_size", 16)
	_rows.add_child(control)
	return tag


## Muestra el cambio en el juego. El archivo no se toca hasta guardarlo.
func _apply(section: Section) -> void:
	FinishSet.apply()
	Game.main.weather.refresh(Game.main._light, Game.main.audio, true)
	if section.group == "Cámara":
		Game.main.frame_look()
	_note.text = section.file.resource_path.trim_prefix("res://") + " · sin guardar"


func save() -> void:
	var file := _sections[_picker.selected].file
	var error := ResourceSaver.save(file)
	if error == OK:
		_originals[file] = file.duplicate(true)
	_note.text = "%s · %s" % [file.resource_path.trim_prefix("res://"), "guardado" if error == OK else "no se pudo guardar: " + error_string(error)]


## Devuelve el archivo que se está viendo a como estaba.
func undo() -> void:
	var section := _sections[_picker.selected]
	_copy(_originals[section.file], section.file)
	_apply(section)
	_fill()


## Descarta todo lo que no se guardó.
func undo_all() -> void:
	for file in _originals:
		_copy(_originals[file], file)
	FinishSet.apply()
	_look = null


## Copia los valores sin cambiar los objetos, para que los pisos sigan usando los mismos.
static func _copy(from: Resource, to: Resource) -> void:
	for property in from.get_property_list():
		if not property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var value: Variant = from.get(property.name)
		if value is Array and not value.is_empty() and value[0] is Resource:
			for i in value.size():
				_copy(value[i], to.get(property.name)[i])
		else:
			to.set(property.name, value)
