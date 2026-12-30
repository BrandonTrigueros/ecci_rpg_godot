class_name UiFocus
## Ayudas para manejar botones con teclado o control.

const STEPS: Dictionary[String, String] = { "arriba": "ui_up", "abajo": "ui_down", "izquierda": "ui_left", "derecha": "ui_right" }


## Enfoca el primer botón de una lista vertical y une el último con el primero.
static func chain(list: Container) -> void:
	var buttons := list.get_children().filter(func(node: Node) -> bool: return node is Button and not node.is_queued_for_deletion())
	if buttons.is_empty():
		return
	var first: Button = buttons.front()
	var last: Button = buttons.back()
	first.focus_neighbor_top = first.get_path_to(last)
	last.focus_neighbor_bottom = last.get_path_to(first)
	first.grab_focus()


## Pulsa el botón enfocado con la tecla de interactuar y permite moverse con WASD. Devuelve true si usó el evento.
static func handle(event: InputEvent, viewport: Viewport) -> bool:
	var focused := viewport.gui_get_focus_owner()
	if not focused or not event is InputEventKey or not event.is_pressed():
		return false
	if event.is_action_pressed("interactuar") and focused is BaseButton:
		viewport.set_input_as_handled()
		(focused as BaseButton).pressed.emit()
		return true
	for action in STEPS:
		if event.is_action_pressed(action, true) and not event.is_action(STEPS[action]):
			viewport.set_input_as_handled()
			var side: Side = { "arriba": SIDE_TOP, "abajo": SIDE_BOTTOM, "izquierda": SIDE_LEFT, "derecha": SIDE_RIGHT }[action]
			var next := focused.find_valid_focus_neighbor(side)
			if next:
				next.grab_focus()
			return true
	return false
