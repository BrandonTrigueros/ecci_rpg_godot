extends Screen
## Mostrador de una tienda o soda: quien atiende habla mientras se compra.

const ROW := preload("res://scenes/ui/item_row.tscn")
const TALK_SECONDS := 1.1

@export var seller: Person
@export var source := Item.Source.TIENDA
@export var greeting := ""

var _rows: Dictionary[Item, ItemRow] = {}

@onready var _portrait: Portrait = %Portrait
@onready var _speech: Label = %Speech
@onready var _wallet: Label = %Wallet
@onready var _talking: Timer = %Talking


func _ready() -> void:
	_portrait.person = seller
	_talking.timeout.connect(func() -> void: _portrait.talking = false)
	for item in Item.from(source):
		var row: ItemRow = ROW.instantiate()
		%List.add_child(row)
		row.chosen.connect(_buy.bind(item))
		_rows[item] = row
	_refresh()
	_say(greeting)
	if _rows:
		(_rows.values()[0] as ItemRow).button.grab_focus()


func _input(event: InputEvent) -> void:
	UiFocus.handle(event, get_viewport())


func _refresh() -> void:
	_wallet.text = Game.money(Progress.money)
	for item in _rows:
		var owned := Progress.inventory.sheets if item.paper_sheets > 0 else Progress.count(item.id())
		_rows[item].show_item(item, item.name, "%s Tienes: %d." % [item.description, owned], Game.money(item.price))


func _buy(item: Item) -> void:
	_say("%s, listo. ¿Algo más?" % item.name if Progress.buy(item) else "No te alcanza. Resuelve tareas o circuitos y vuelves.")
	_refresh()


func _say(text: String) -> void:
	_speech.text = text
	_portrait.talking = true
	_talking.start(TALK_SECONDS)
