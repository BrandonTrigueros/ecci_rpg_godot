class_name Computer extends Screen
## Computadora de la escuela: escritorio con archivos, navegador y editor de C.

const WINDOW := preload("res://scenes/computer/window.tscn")
const EXPLORER := preload("res://scenes/computer/explorer.tscn")
const BROWSER := preload("res://scenes/computer/browser.tscn")
const EDITOR := preload("res://scenes/computer/editor.tscn")
const FOLDER_ICON := preload("res://assets/computer/folder.png")
const TEXT_ICON := preload("res://assets/computer/text.png")
const CODE_ICON := preload("res://assets/computer/code.png")
const GLOBE_ICON := preload("res://assets/computer/globe.png")
## Cada ventana nueva se corre un poco respecto a la anterior.
const FIRST_PLACE := Vector2(150, 10)
const CASCADE := Vector2(28, 24)
const CASCADE_LENGTH := 4

var _windows: Dictionary[String, DesktopWindow] = {}
var _tasks: Dictionary[String, Button] = {}

@onready var _area: Control = %Area
@onready var _menu: Control = %Menu


func _ready() -> void:
	for button: Button in [%Files, %MenuFiles]:
		button.pressed.connect(_open_explorer)
	for button: Button in [%Browser, %MenuBrowser]:
		button.pressed.connect(open_page.bind(""))
	for button: Button in [%Notes, %MenuNotes]:
		button.pressed.connect(open_file.bind(ComputerFiles.NOTES))
	for button: Button in [%MenuFiles, %MenuBrowser, %MenuNotes]:
		button.pressed.connect(_menu.hide)
	(%Off as Button).pressed.connect(close)
	(%Start as Button).pressed.connect(_toggle_menu)
	(%Files as Button).grab_focus()
	if Progress.episode.step == "debug":
		open_file.call_deferred(Task.find(LastSheet.TASK).file)


func _process(_delta: float) -> void:
	(%Clock as Label).text = Time.get_time_string_from_system().left(5)


## Abre el navegador; con "" se queda donde estaba.
func open_page(url: String) -> void:
	var browser := _open("navegador", "Navegador ECCI", GLOBE_ICON, BROWSER) as Browser
	if url:
		browser.visit(url)


func open_file(path: String) -> void:
	var is_new := not _windows.has(path)
	var editor := _open(path, path.get_file(), CODE_ICON if path.ends_with(".c") else TEXT_ICON, EDITOR) as FileEditor
	if is_new:
		editor.open(path)
		editor.page_requested.connect(open_page)


func _open_explorer() -> void:
	var is_new := not _windows.has("explorador")
	var explorer := _open("explorador", "Mis archivos", FOLDER_ICON, EXPLORER) as Explorer
	if is_new:
		explorer.file_opened.connect(open_file)


## Abre una ventana o trae al frente la que ya tenía ese id. Devuelve su contenido.
func _open(id: String, title: String, icon: Texture2D, content_scene: PackedScene) -> Control:
	if not _windows.has(id):
		var window: DesktopWindow = WINDOW.instantiate()
		_area.add_child(window)
		window.set_up(title, icon, content_scene.instantiate())
		window.position = FIRST_PLACE + CASCADE * (_windows.size() % CASCADE_LENGTH)
		window.closed.connect(_forget.bind(id))
		_windows[id] = window
		_add_task(id, title, icon)
	_raise(id)
	return (_windows[id].get_node("%Body") as Node).get_child(-1)


func _add_task(id: String, title: String, icon: Texture2D) -> void:
	var task := Button.new()
	task.text = title
	task.icon = icon
	task.expand_icon = true
	task.toggle_mode = true
	task.clip_text = true
	task.alignment = HORIZONTAL_ALIGNMENT_LEFT
	task.theme_type_variation = "TaskButton"
	task.custom_minimum_size.x = 190
	task.pressed.connect(_raise.bind(id))
	%Tasks.add_child(task)
	_tasks[id] = task


## Al frente solo hay una; con teclado o control no se puede pasar a las de atrás.
func _raise(id: String) -> void:
	var front := _windows[id]
	front.show()
	front.move_to_front()
	for other in _windows:
		_tasks[other].set_pressed_no_signal(other == id)
		_windows[other].focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if other == id else Control.FOCUS_BEHAVIOR_DISABLED
	var focused := get_viewport().gui_get_focus_owner()
	if not focused or not front.is_ancestor_of(focused):
		(front.get_node("%Close") as Control).find_next_valid_focus().grab_focus()


func _forget(id: String) -> void:
	_tasks[id].queue_free()
	_tasks.erase(id)
	_windows.erase(id)
	(%Files as Button).grab_focus()


func _toggle_menu() -> void:
	_menu.visible = not _menu.visible
	if _menu.visible:
		(%MenuFiles as Button).grab_focus()


## Un clic en cualquier otra parte cierra el menú, y en una ventana la trae al frente.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if not click or not click.pressed:
		return
	if _menu.visible and not _menu.get_global_rect().has_point(click.position) and not (%Start as Button).get_global_rect().has_point(click.position):
		_menu.hide()
	if not _area.get_global_rect().has_point(click.position) or _menu.visible:
		return
	for i in range(_area.get_child_count() - 1, -1, -1):
		var window := _area.get_child(i) as DesktopWindow
		if window and window.visible and window.get_global_rect().has_point(click.position):
			_raise(_windows.find_key(window))
			return
