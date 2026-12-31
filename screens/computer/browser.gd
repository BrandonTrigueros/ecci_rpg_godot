class_name Browser extends VBoxContainer
## Navegador de la red de la escuela: direcciones, buscador, enlaces e historial.

const HOME := "inicio.ecci"
const MIN_WORD := 3

var _history: PackedStringArray = []
var _position := -1

@onready var _address: LineEdit = %Address
@onready var _page: Container = %Page
@onready var _back: Button = %Back
@onready var _forward: Button = %Forward


func _ready() -> void:
	_back.pressed.connect(_move.bind(-1))
	_forward.pressed.connect(_move.bind(1))
	(%Home as Button).pressed.connect(visit.bind(HOME))
	(%Go as Button).pressed.connect(func() -> void: visit(_address.text))
	_address.text_submitted.connect(visit)
	visit(HOME)


## Va a una dirección o, si no existe, busca esas palabras.
func visit(target: String) -> void:
	if not target.strip_edges():
		return
	_history.resize(_position + 1)
	_history.append(target.strip_edges())
	_move(1)


func _move(step: int) -> void:
	_position += step
	_back.disabled = _position == 0
	_forward.disabled = _position == _history.size() - 1
	_address.text = _history[_position]
	(%Scroll as ScrollContainer).scroll_vertical = 0
	for node in _page.get_children():
		_page.remove_child(node)
		node.queue_free()
	var page := _find(_history[_position])
	if page:
		_show_page(page)
	else:
		_show_results(_history[_position])


func _show_page(page: WebPage) -> void:
	_add_text(page.title, "HeadingLabel")
	for block in page.blocks:
		if block.begins_with("$ "):
			var panel := PanelContainer.new()
			panel.theme_type_variation = "CodePanel"
			var code := Label.new()
			code.text = block.substr(2)
			panel.add_child(code)
			_page.add_child(panel)
		elif block.begins_with("> "):
			_add_link(_find(block.substr(2)))
		else:
			_add_text(block)


func _show_results(query: String) -> void:
	_add_text("Resultados para \"%s\"" % query, "HeadingLabel")
	var words := Array(Grading.plain(query).split(" ", false)).filter(func(word: String) -> bool: return word.length() >= MIN_WORD)
	var scores: Dictionary[WebPage, int] = {}
	for page in _pages():
		var text := Grading.plain(page.title + " " + " ".join(page.blocks))
		var score := words.filter(func(word: String) -> bool: return text.contains(word)).size()
		if score > 0:
			scores[page] = score
	var found := scores.keys()
	found.sort_custom(func(a: WebPage, b: WebPage) -> bool: return scores[a] > scores[b])
	for page: WebPage in found:
		_add_link(page)
	if found.is_empty():
		_add_text("Sin resultados. Esta red solo llega a los servidores de la escuela.")


func _add_text(text: String, variation := "") -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = variation
	_page.add_child(label)


func _add_link(page: WebPage) -> void:
	var row := HBoxContainer.new()
	var link := Button.new()
	link.text = page.title
	link.theme_type_variation = "PageLink"
	link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	link.pressed.connect(visit.bind(page.url))
	var url := Label.new()
	url.text = page.url
	url.theme_type_variation = "MutedLabel"
	row.add_child(link)
	row.add_child(url)
	_page.add_child(row)


func _find(address: String) -> WebPage:
	var url := address.to_lower().trim_prefix("https://").trim_prefix("http://").trim_suffix("/")
	for page in _pages():
		if page.url == url or page.url == url + WebPage.DOMAIN:
			return page
	return null


## Las páginas escritas en content/web y las que dependen de la partida.
static func _pages() -> Array[WebPage]:
	return WebPage.all() + [_tasks_page(), _shop_page()]


static func _tasks_page() -> WebPage:
	var tasks := Task.all()
	var blocks: PackedStringArray = [
		"Aprobadas: %d de %d. Se entregan impresas a la profesora, en el Laboratorio 101." % [Progress.academics.tasks.size(), tasks.size()],
		"La nota: %d puntos por la salida, %d por la implementación y %d por la impresión. Se aprueba con %d." % [Grading.OUTPUT_POINTS, Grading.IMPLEMENTATION_POINTS, Grading.PRESENTATION_POINTS, Progress.PASSING_GRADE],
	]
	for task in tasks:
		var status := "nota %d" % Progress.academics.grades[task.id()] if Progress.academics.grades.has(task.id()) else "pendiente"
		blocks.append("%s (%s): %s. Beca de hasta %s. Teoría:" % [task.title, task.file, status, Game.money(task.reward)])
		blocks.append("> " + task.theory)
	return WebPage.create("tareas.ecci", "Tareas del curso", blocks)


static func _shop_page() -> WebPage:
	var blocks: PackedStringArray = ["Solo venta presencial. Sube las escaleras y sigue el pasillo."]
	for item in Item.from(Item.Source.TIENDA):
		blocks.append("%s: %s. %s" % [item.name, Game.money(item.price), item.description])
	return WebPage.create("tienda.ecci", "Tienda del segundo piso", blocks)
