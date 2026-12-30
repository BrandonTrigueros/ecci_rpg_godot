class_name Check extends Node
## Una parte de la validación. Anota lo que está mal y lo que solo conviene revisar.

var errors: PackedStringArray = []
var warnings: PackedStringArray = []


## Lo implementa cada parte.
func run() -> void:
	pass


func expect(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
