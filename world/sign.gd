@tool
class_name Sign extends MeshInstance3D
## Letrero de pared: escribe `text` o elige una imagen. Se dibuja con letras de 5x7 píxeles.

const SHADER := preload("res://render/world.gdshader")
const PIXELS_PER_CELL := 32.0
const LETTER := 6
const HEIGHT := 17
const TEXT_COLOR := Color("fff0b8")
## Compensa la inclinación de la cámara para que el texto conserve su proporción.
const STRETCH := 1.5

## Cada letra son siete filas; cada fila, dos cifras hexadecimales.
const GLYPHS := {
	"A": "0e11111f111111", "B": "1e11111e11111e", "C": "0e11101010110e", "D": "1e11111111111e", "E": "1f10101e10101f", "F": "1f10101e101010", "G": "0e11101711110e",
	"H": "1111111f111111", "I": "0e04040404040e", "J": "0702020202120c", "K": "11121418141211", "L": "1010101010101f", "M": "111b1515111111", "N": "11191513111111",
	"Ñ": "0e001119151311", "O": "0e11111111110e", "P": "1e11111e101010", "Q": "0e11111115120d", "R": "1e11111e141211", "S": "0f10100e01011e", "T": "1f040404040404",
	"U": "1111111111110e", "V": "11111111110a04", "W": "1111111515150a", "X": "11110a040a1111", "Y": "11110a04040404", "Z": "1f01020408101f",
	"0": "0e11131519110e", "1": "040c040404040e", "2": "0e11010204081f", "3": "1f02040201110e", "4": "02060a121f0202", "5": "1f101e0101110e", "6": "0608101e11110e",
	"7": "1f010204080808", "8": "0e11110e11110e", "9": "0e11110f01020c", ".": "00000000000c0c", ",": "000000000c0408", ":": "000c0c000c0c00", "-": "0000001f000000",
	"+": "0004041f040400", "/": "00010204081000", "!": "04040404000004", "?": "0e110102040004", "¡": "04000004040404", "¿": "0400040810110e",
	"&": "0c12140815120d", "#": "0a0a1f0a1f0a0a", "(": "02040808080402", ")": "08040202020408", "'": "04040800000000", "\"": "0a0a0a00000000", "←": "0004081f080400", "→": "0004021f020400", "↑": "040e1504040404", "↓": "04040404150e04",
}

@export var text := "SALA":
	set(value):
		text = value
		_redraw()
@export var color := Color("1f5468"):
	set(value):
		color = value
		_redraw()
## Dibujo en lugar de texto.
@export var image: Texture2D:
	set(value):
		image = value
		_redraw()


func _ready() -> void:
	_redraw()


func bounds() -> Rect2:
	var width := (mesh as QuadMesh).size.x
	return Rect2(global_position.x - width / 2, global_position.z - 0.02, width, 0.02)


func bottom() -> float:
	return global_position.y - (mesh as QuadMesh).size.y / 2


func top() -> float:
	return global_position.y + (mesh as QuadMesh).size.y / 2


func _redraw() -> void:
	if not is_inside_tree():
		return
	var picture := image if image else ImageTexture.create_from_image(draw_label(text, color))
	var quad := QuadMesh.new()
	quad.size = picture.get_size() / PIXELS_PER_CELL * Vector2(1, STRETCH)
	mesh = quad
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("albedo_map", picture)
	material.set_shader_parameter("unlit", true)
	material.set_shader_parameter("always_visible", true)
	quad.material = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func draw_label(value: String, background: Color) -> Image:
	var letters := _plain(value)
	var width := maxi(32, letters.length() * LETTER + 11)
	var label := Image.create_empty(width, HEIGHT, false, Image.FORMAT_RGBA8)
	label.fill(Color("14283a"))
	label.fill_rect(Rect2i(1, 1, width - 2, HEIGHT - 3), background)
	label.fill_rect(Rect2i(1, 1, width - 2, 1), background.lerp(Color.WHITE, 0.4))
	label.fill_rect(Rect2i(1, 1, 3, HEIGHT - 3), Color("f0a848"))
	var left := 4 + roundi((width - 5 - (letters.length() * LETTER - 1)) / 2.0)
	for i in letters.length():
		var rows: String = GLYPHS.get(letters[i], "")
		for y in rows.length() / 2:
			var bits := rows.substr(y * 2, 2).hex_to_int()
			for x in 5:
				if bits & (16 >> x):
					label.set_pixel(left + i * LETTER + x, 5 + y, TEXT_COLOR)
	return label


## Mayúsculas y sin tildes, que no caben en siete filas; la Ñ sí.
static func _plain(value: String) -> String:
	var result := value.to_upper()
	for pair: String in ["ÁA", "ÉE", "ÍI", "ÓO", "ÚU", "ÜU"]:
		result = result.replace(pair[0], pair[1])
	return result
