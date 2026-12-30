class_name WebPage extends Resource
## Página del navegador de la escuela. Cada archivo de content/web es una; su dirección es `archivo.ecci`.

const FOLDER := "res://content/web"
const DOMAIN := ".ecci"

@export var title := ""
## Los bloques que empiezan con `$ ` son código y los que empiezan con `> `, enlaces a otra página.
@export_multiline var blocks: PackedStringArray = []

var url := ""

static var _all: Array[WebPage] = []


static func all() -> Array[WebPage]:
	if _all.is_empty():
		for file in ResourceLoader.list_directory(FOLDER):
			var page: WebPage = load(FOLDER.path_join(file))
			page.url = file.get_basename() + DOMAIN
			_all.append(page)
	return _all


static func create(new_url: String, new_title: String, new_blocks: PackedStringArray) -> WebPage:
	var page := WebPage.new()
	page.url = new_url
	page.title = new_title
	page.blocks = new_blocks
	return page
