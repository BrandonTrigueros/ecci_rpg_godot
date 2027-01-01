class_name Keepsake extends Node3D
## Lo que un recuerdo deja en el mundo: aparece, con todos sus hijos, cuando ya ocurrió `fact`.

## El mismo texto que `reward` en el recuerdo, o cualquier otro hecho de la partida.
@export var fact := ""


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	if not visible and Progress.facts.has(fact):
		show()
		_appear()


## Para lo que se arma en el momento de aparecer.
func _appear() -> void:
	pass
