class_name Explorer extends VBoxContainer
## Explorador de archivos: las tareas del curso y los documentos propios.

signal file_opened(path: String)

const FOLDERS: PackedStringArray = ["tareas", "documentos"]
const OWN_FOLDER := "documentos"
const VALID_NAME := r"^[\w-]{1,24}\.(txt|c)$"
const NEW_PROGRAM := "#include <stdio.h>\n\nint main() {\n\n  return 0;\n}\n"

@onready var _items: Container = %Items
@onready var _name: LineEdit = %Name
@onready var _notice: Label = %Notice


func _ready() -> void:
	(%Back as Button).pressed.connect(_show_folder.bind(""))
	(%Create as Button).pressed.connect(_create)
	_name.text_submitted.connect(func(_text: String) -> void: _create())
	_show_folder("")


## Con "" muestra las carpetas.
func _show_folder(folder: String) -> void:
	for item in _items.get_children():
		_items.remove_child(item)
		item.queue_free()
	(%Address as Label).text = "C:\\ECCI" + ("\\" + folder if folder else "")
	(%Back as Button).visible = folder != ""
	(%NewFile as Control).visible = folder == OWN_FOLDER
	_notice.text = ""
	if not folder:
		for name_of_folder in FOLDERS:
			_add_shortcut(name_of_folder, Computer.FOLDER_ICON, _show_folder.bind(name_of_folder))
	else:
		for path in ComputerFiles.paths():
			if path.begins_with(folder + "/"):
				_add_file(path)
	if _items.get_child_count() > 0:
		(_items.get_child(0) as Control).grab_focus()


func _add_file(path: String) -> void:
	var detail := ""
	for task in Task.all():
		if task.file == path and Progress.academics.grades.has(task.id()):
			detail = "\nnota %d" % Progress.academics.grades[task.id()]
	_add_shortcut(path.get_file() + detail, Computer.CODE_ICON if path.ends_with(".c") else Computer.TEXT_ICON, file_opened.emit.bind(path))
	if ComputerFiles.defaults().has(path):
		return
	var erase := Button.new()
	erase.text = "Borrar"
	erase.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	erase.pressed.connect(func() -> void:
		Progress.erase_file(path)
		_show_folder(OWN_FOLDER))
	_items.add_child(erase)


func _add_shortcut(label: String, icon: Texture2D, action: Callable) -> void:
	var shortcut := Button.new()
	shortcut.text = label
	shortcut.icon = icon
	shortcut.expand_icon = true
	shortcut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shortcut.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	shortcut.custom_minimum_size = Vector2(160, 104)
	shortcut.theme_type_variation = "ShortcutButton"
	shortcut.pressed.connect(action)
	_items.add_child(shortcut)


func _create() -> void:
	var file := _name.text.strip_edges()
	var path := OWN_FOLDER.path_join(file)
	if not RegEx.create_from_string(VALID_NAME).search(file):
		_notice.text = "Usa letras, números o guiones y termina en .txt o .c"
	elif ComputerFiles.exists(path):
		_notice.text = "Ya existe."
	else:
		Progress.set_file(path, NEW_PROGRAM if path.ends_with(".c") else "")
		_name.clear()
		_show_folder(OWN_FOLDER)
		file_opened.emit(path)
