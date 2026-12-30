class_name ItemRow extends PanelContainer
## Renglón de un objeto con su botón: comprar en la tienda o usar en la mochila.

signal chosen

@onready var button: Button = %Action


func _ready() -> void:
	button.pressed.connect(chosen.emit)


func show_item(item: Item, title: String, detail: String, action: String) -> void:
	(%Icon as TextureRect).texture = item.icon
	(%Title as Label).text = title
	(%Detail as Label).text = detail
	button.text = action
