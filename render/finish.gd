@tool
class_name Finish extends Resource
## Un material de las maquetas: qué dibujo lleva y cómo lo cambia la intemperie.

## Dibujo que pinta el shader, en el mismo orden que `pattern` en world_surface.gdshaderinc.
enum Pattern { LISO, PIEDRA, LADRILLO, MADERA, VIDRIO, HOJA, LUZ, TELA, METAL, AGUA, CONCRETO, CORTEZA, TIERRA, LAMINA, CALADO, LAMAS }

@export var name := ""
@export var pattern := Pattern.LISO
## Fuerza del dibujo sobre el color de cada pieza.
@export_range(0, 2, 0.05) var strength := 1.0
@export_group("Intemperie")
## Chorretes y manchas que deja la lluvia en las paredes.
@export_range(0, 1, 0.05) var streaks := 0.0
## Musgo en lo que mira al cielo y al pie de los muros.
@export_range(0, 1, 0.05) var moss := 0.0
## Cuánto se oscurece al mojarse.
@export_range(0, 1, 0.05) var wet := 0.0
