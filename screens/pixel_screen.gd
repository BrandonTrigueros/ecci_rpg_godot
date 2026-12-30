class_name PixelScreen extends Screen
## Pantalla pixelada de 384x216. Cada fotograma se pinta entero en `paint()`, que de paso declara
## lo que se puede pulsar. Funciona con ratón, teclado y control.

const WIDTH := 384
const HEIGHT := 216
## Ancho de una letra y alto de una línea.
const CHAR := 8
const LINE := 10
const INK := "#f3ead2"
## Color alrededor de la pantalla: el del fondo de scenes/ui/screen_host.tscn.
const MARGIN := "#05080d"
const FONT := preload("res://assets/fonts/pixel.tres")
const PALETTE: Dictionary[String, String] = {
	"k": "#1d2230", "w": "#f6f1e2", "r": "#d8483e", "o": "#e9a24a", "y": "#ffd866", "b": "#7a4a2c", "g": "#59b36a", "c": "#54c4d8", "n": "#33507a", "s": "#a9b4c2",
}
const HAND: PackedStringArray = ["...kk.......", "..kwwk......", "..kwwk......", "..kwwkkk....", "..kwwkwwkk..", ".kkwwkwwkwk.", "kwkwwwwwwwwk", "kwwwwwwwwwwk", ".kwwwwwwwwwk", "..kwwwwwwwk.", "...kwwwwwwk.", "...kkkkkkkk."]
const ARROW: PackedStringArray = ["k.......", "kk......", "kwk.....", "kwwk....", "kwwwk...", "kwwwwk..", "kwwwwwk.", "kwwwkkkk", "kwkwk...", "kk.kwk..", "...kwk..", "....k..."]
const DIRECTIONS: Dictionary[String, Vector2i] = { "derecha": Vector2i.RIGHT, "izquierda": Vector2i.LEFT, "abajo": Vector2i.DOWN, "arriba": Vector2i.UP }


## Zona que se puede pulsar.
class Spot:
	var label: String
	var rect: Rect2
	var action: Callable
	## Señalada con el puntero o las flechas.
	var hover := false
	var held := false


## Mandos de un juego en este fotograma.
class Controls:
	## De -1 a 1 en cada eje.
	var axis := Vector2.ZERO
	## Direcciones pulsadas desde el fotograma anterior, en orden.
	var taps: Array[Vector2i] = []
	## El puntero manda si fue lo último que se movió.
	var has_pointer := false
	var pointer := Vector2.ZERO


## Zona que se activa con la tecla de interactuar si no se está navegando con las flechas.
var primary := ""

var _delta := 0.0
var _spots: Array[Spot] = []
var _pointer := Vector2.ZERO
var _pointer_inside := false
var _hot := ""
var _held := ""
var _focused := ""
var _playing := false
var _steering := false
var _taps: Array[Vector2i] = []
## Desplazamiento y escala de lo que se está pintando.
var _offset := Vector2.ZERO
var _scale := 1.0

static var _colors: Dictionary[String, Color] = {}


## Pinta un fotograma. Lo implementa cada pantalla.
func paint(_step: float) -> void:
	pass


# --- Dibujo ---

func fill(color: String, x: float, y: float, w: float, h: float) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), _color(color))


## Caja con borde oscuro y bisel de un píxel; hundida si `pressed`.
func panel(x: float, y: float, w: float, h: float, face: String, pressed := false) -> void:
	fill("#0d1119", x, y, w, h)
	fill(face, x + 1, y + 1, w - 2, h - 2)
	var light := "#00000059" if pressed else "#ffffff4d"
	var dark := "#ffffff40" if pressed else "#0000004d"
	fill(light, x + 1, y + 1, w - 2, 1)
	fill(light, x + 1, y + 1, 1, h - 2)
	fill(dark, x + 1, y + h - 2, w - 2, 1)
	fill(dark, x + w - 2, y + 1, 1, h - 2)


## Círculo relleno por filas, sin suavizado.
func disc(color: String, x: float, y: float, radius: int) -> void:
	for dy in range(-radius, radius + 1):
		var half := roundi(sqrt(radius * radius - dy * dy))
		fill(color, x - half, y + dy, half * 2 + 1, 1)


## Dibujo con una letra de PALETTE por píxel; las demás son transparentes.
func sprite(rows: PackedStringArray, x: float, y: float, only_color := "") -> void:
	for dy in rows.size():
		for dx in rows[dy].length():
			if PALETTE.has(rows[dy][dx]):
				fill(only_color if only_color else PALETTE[rows[dy][dx]], x + dx, y + dy, 1, 1)


func picture(texture: Texture2D, x: float, y: float, w: float, h: float) -> void:
	draw_texture_rect(texture, Rect2(x, y, w, h), false)


func text(value: String, x: float, y: float, color := INK) -> void:
	var left := roundf(x)
	var base := roundf(y) + CHAR
	for i in value.length():
		# La fuente no trae el colón: una C con dos trazos.
		var colon := value[i] == "₡"
		draw_char(FONT, Vector2(left + i * CHAR, base), "C" if colon else value[i], CHAR, _color(color))
		if colon:
			fill(color, left + i * CHAR + 3, base - 9, 1, 10)
			fill(color, left + i * CHAR + 5, base - 9, 1, 10)


func centered(value: String, x: float, y: float, color := INK) -> void:
	text(value, x - value.length() * CHAR / 2.0, y, color)


## Escribe un párrafo y devuelve la altura donde termina.
func paragraph(value: String, x: float, y: float, columns: int, color := INK, max_lines := 99) -> float:
	var lines := wrap_text(value, columns).slice(0, max_lines)
	for i in lines.size():
		text(lines[i], x, y + i * LINE, color)
	return y + lines.size() * LINE


static func wrap_text(value: String, columns: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	var line := ""
	for word in value.replace("\n", " ").split(" ", false):
		if line and line.length() + 1 + word.length() > columns:
			lines.append(line)
			line = ""
		line = "%s %s" % [line, word] if line else word
		while line.length() > columns:
			lines.append(line.left(columns))
			line = line.substr(columns)
	if line:
		lines.append(line)
	return lines


## Lo que se pinte hasta `end_group` se desplaza y se amplía.
func begin_group(x: float, y: float, factor := 1.0) -> void:
	_offset = Vector2(x, y)
	_scale = factor
	_apply_transform()


func end_group() -> void:
	begin_group(0, 0)


# --- Interacción ---

## Declara una zona pulsable. Las últimas quedan por encima de las anteriores.
func hotspot(label: String, x: float, y: float, w: float, h: float, action := Callable()) -> Spot:
	var spot := Spot.new()
	spot.label = label
	spot.rect = Rect2(x, y, w, h)
	spot.action = action
	spot.hover = _hot == label
	spot.held = _held == label
	_spots.append(spot)
	return spot


func button(label: String, x: float, y: float, w: float, h: float, action: Callable, face := "#2f6d58") -> void:
	var spot := hotspot(label, x, y, w, h, action)
	panel(x, y, w, h, face, spot.held)
	if spot.hover:
		fill("#ffffff26", x + 1, y + 1, w - 2, h - 2)
	centered(label, x + w / 2, y + (h - CHAR) / 2 + (1 if spot.held else 0))


## Tapa lo pintado hasta ahora: solo responderá lo que se declare después.
func cover() -> void:
	fill("#080c14b3", 0, 0, WIDTH, HEIGHT)
	_spots.clear()


## Mientras se llame en cada fotograma, las flechas mueven el juego en vez de recorrer los botones.
func controls() -> Controls:
	_playing = true
	_focused = ""
	var now := Controls.new()
	now.axis = Input.get_vector("izquierda", "derecha", "arriba", "abajo")
	now.taps = _taps
	_taps = []
	now.has_pointer = _pointer_inside and not _steering
	now.pointer = _pointer
	return now


# --- Motor ---

func _ready() -> void:
	clip_contents = true
	mouse_entered.connect(_set_pointer_inside.bind(true))
	mouse_exited.connect(_set_pointer_inside.bind(false))


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_delta = minf(_delta + delta, 0.05)
	queue_redraw()


func _draw() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	end_group()
	_spots.clear()
	primary = ""
	_playing = false
	paint(_delta)
	_delta = 0.0
	end_group()
	_cover_margins()
	if not _playing:
		_taps.clear()
	if not _find(_focused):
		_focused = ""
	var under := _spot_under_pointer()
	_hot = _focused if _focused else (under.label if under else "")
	_draw_pointer()


## Tapa lo que se haya pintado fuera de los 384x216.
func _cover_margins() -> void:
	for x: float in [-WIDTH, WIDTH]:
		fill(MARGIN, x, -HEIGHT, WIDTH, HEIGHT * 3)
	for y: float in [-HEIGHT, HEIGHT]:
		fill(MARGIN, 0, y, WIDTH, HEIGHT)


func _draw_pointer() -> void:
	var focus := _find(_focused)
	if focus:
		var end := focus.rect.end
		for corner: Vector2 in [focus.rect.position - Vector2(2, 2), Vector2(end.x - 3, focus.rect.position.y - 2), Vector2(focus.rect.position.x - 2, end.y - 3), end - Vector2(3, 3)]:
			fill("#ffe08a", corner.x, corner.y, 5, 5)
	if not _pointer_inside or _steering:
		return
	if _hot:
		sprite(HAND, _pointer.x - 4, _pointer.y)
	else:
		sprite(ARROW, _pointer.x, _pointer.y)


func _apply_transform() -> void:
	var base := _base_scale()
	draw_set_transform(_origin() + _offset * base, 0.0, Vector2.ONE * base * _scale)


func _base_scale() -> float:
	return minf(size.x / WIDTH, size.y / HEIGHT)


func _origin() -> Vector2:
	return ((size - Vector2(WIDTH, HEIGHT) * _base_scale()) / 2).floor()


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if not mouse:
		return
	_pointer = ((mouse.position - _origin()) / _base_scale()).floor()
	_pointer_inside = true
	_focused = ""
	_steering = false
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_press(_spot_under_pointer())
		else:
			_held = ""


func _input(event: InputEvent) -> void:
	if event.is_action_released("continuar"):
		_held = ""
	if event.is_echo():
		return
	for action in DIRECTIONS:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			_steering = true
			if _playing:
				_taps.append(DIRECTIONS[action])
			else:
				_move_focus(DIRECTIONS[action].x + DIRECTIONS[action].y)
	if event.is_action_pressed("continuar"):
		get_viewport().set_input_as_handled()
		_press(_find(_focused if _focused else primary))


func _move_focus(step: int) -> void:
	if _spots.is_empty():
		return
	var current := -1
	for i in _spots.size():
		if _spots[i].label == (_focused if _focused else _hot):
			current = i
	if current < 0:
		current = -1 if step > 0 else 0
	_focused = _spots[posmod(current + step, _spots.size())].label


func _press(spot: Spot) -> void:
	_held = spot.label if spot else ""
	if spot and spot.action.is_valid():
		spot.action.call()


func _spot_under_pointer() -> Spot:
	if _pointer_inside and not _steering:
		for i in range(_spots.size() - 1, -1, -1):
			if _spots[i].rect.has_point(_pointer):
				return _spots[i]
	return null


func _find(label: String) -> Spot:
	for i in range(_spots.size() - 1, -1, -1):
		if label and _spots[i].label == label:
			return _spots[i]
	return null


func _set_pointer_inside(inside: bool) -> void:
	_pointer_inside = inside
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if inside else Input.MOUSE_MODE_VISIBLE


static func _color(code: String) -> Color:
	if not _colors.has(code):
		_colors[code] = Color(code)
	return _colors[code]
