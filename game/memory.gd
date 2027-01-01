class_name Memory extends Resource
## Un recuerdo de los cuatro. Cada quien cuenta su parte en el mismo lugar y, al juntar las cuatro voces,
## algo cambia. Cada archivo de content/memories es uno y se edita completo en el Inspector.

const FOLDER := "res://content/memories"

## Clave permanente de la partida. Al duplicar el recurso, dale una clave nueva.
@export var stable_id := ""
@export var title := ""
## Orden en el álbum.
@export var order := 0

@export_group("Dónde y cuándo")
## Archivo de scenes/floors, sin extensión.
@export var floor_id := ""
## Nodo de la sala. Vacío: en cualquier sala del piso.
@export var room := ""
## El objeto que lo despierta: su `cue`, o su `screen` si abre una pantalla.
@export var object := ""
## Cómo se llama ese lugar en el álbum.
@export var place := ""
## Hecho que tiene que haber ocurrido antes. Vacío: ninguno.
@export var requires := ""
## Hito de «La última hoja» en que se puede recordar.
@export_enum("siempre", "invitation", "debug", "printer", "rescue", "review", "bus", "end") var step := "siempre"

@export_group("Cuatro voces")
## Lo que recuerda Jose.
@export_multiline var player := ""
## Lo que recuerda Dav.
@export_multiline var red := ""
## Lo que recuerda BT.
@export_multiline var purple := ""
## Lo que recuerda Marquito.
@export_multiline var marquito := ""
## Lo que se entiende al juntar las cuatro.
@export_multiline var together := ""

@export_group("Recompensa")
## Diálogo con el desenlace. Sin diálogo, el recuerdo termina al juntar las voces.
@export var dialogue: DialogueResource
@export var ending := ""
## Objeto del mismo piso donde ocurre el desenlace. Vacío: ahí mismo, apenas se juntan las voces.
@export var ending_object := ""
## Hecho que deja el desenlace con `do Progress.fact(...)`. Abre la postal y los Keepsake del mundo.
@export var reward := ""
## Postal del álbum: una escena con una imagen o con un dibujo que herede de Postcard.
@export var postcard: PackedScene
## Pie de la postal según la decisión: hecho -> texto. Gana el primero que haya ocurrido.
@export var captions: Dictionary[String, String] = {}

static var _all: Array[Memory] = []


static func all() -> Array[Memory]:
	if _all.is_empty():
		for file in ResourceLoader.list_directory(FOLDER):
			if file.ends_with(".tres"):
				_all.append(load(FOLDER.path_join(file)))
		_all.sort_custom(func(a: Memory, b: Memory) -> bool: return a.order < b.order)
	return _all


## El recuerdo que despierta este objeto en este momento, o null.
static func at(prop: Prop) -> Memory:
	for memory in all():
		if memory.why_not(prop) == "":
			return memory
	return null


## Qué falta para recordarlo con este objeto; vacío si ya se puede. El taller muestra este texto.
func why_not(prop: Prop) -> String:
	if not is_about(prop):
		return "Ocurre en %s, con «%s»" % [floor_id, object]
	if step not in ["siempre", Progress.episode.step]:
		return "Espera el hito «%s»" % step
	if requires and not Progress.facts.has(requires):
		return "Falta que ocurra «%s»" % requires
	return ""


## El objeto es donde se cuentan las voces o, cuando ya están todas, donde ocurre el desenlace.
func is_about(prop: Prop) -> bool:
	var here := Game.floor_id() == floor_id and room in ["", String(prop.get_parent().name)]
	return here and (prop.id() == object or _ends_at(prop) and is_complete())


## Cuenta la parte de quien se está jugando y, si corresponde, el desenlace.
func recall(prop: Prop) -> void:
	if is_complete() and _ends_at(prop):
		await Game.talk(dialogue, ending)
		return
	await Game.think(voice(Progress.character))
	Progress.fact(stable_id + "/" + Progress.character)
	if count() < LastSheet.FRIENDS.size() or is_complete():
		return
	await Game.think(together)
	Progress.fact(stable_id)
	if _ends_at(prop):
		await Game.talk(dialogue, ending)


func voice(friend: String) -> String:
	return get(friend)


func knows(friend: String) -> bool:
	return Progress.facts.has(stable_id + "/" + friend)


func count() -> int:
	return LastSheet.FRIENDS.filter(knows).size()


## Ya se juntaron las cuatro voces.
func is_complete() -> bool:
	return Progress.facts.has(stable_id)


func is_rewarded() -> bool:
	return reward != "" and Progress.facts.has(reward)


func caption() -> String:
	for fact: String in captions:
		if Progress.facts.has(fact):
			return captions[fact]
	return ""


func _ends_at(prop: Prop) -> bool:
	return dialogue != null and prop.id() == (ending_object if ending_object else object)
