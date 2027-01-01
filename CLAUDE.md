# ECCI RPG

Juego en Godot 4.8 + GDScript con estética HD-2D retro. El README explica qué es y dónde se cambia cada cosa. MAPA.md describe el campus exterior: leelo antes de tocar una zona y actualizalo en el mismo cambio.

## Reglas

- Código simple y corto, que una persona nueva entienda. Identificadores en inglés, comentarios `##` y textos del juego en español, tabulaciones y tipos siempre.
- El contenido va en `content/` o en el Inspector, no en el código.
- Usá `stable_id` para personas, objetos, tareas y recuerdos, y `board_id` para pizarras. Conservá las claves existentes al renombrar archivos. Las soluciones de tareas van en `tools/solutions/`.
- Las escenas son la única fuente de los mapas. Se pueden editar como texto; en el editor se ve lo mismo.
- Las colisiones deben coincidir con lo que se ve. Si algo tapa al personaje se desvanece el entorno, nunca el personaje.
- Todo debe poder usarse con teclado y con control.
- La identidad visual es un diorama universitario tropical: concreto envejecido, ladrillo, mucha vegetación, pavimento húmedo y desniveles. Los edificios se hacen mirando fotos, con geometría propia; ninguna foto se usa como textura.
- `referencias/` es local y no se sube a git. Sus imágenes sirven para mirar, no para publicar.
- Después de cada cambio, ejecutá el validador y corregí lo que marque.

## Comandos

```bash
godot --headless --path . --import                                  # tras agregar archivos
godot --headless --path . res://tools/validate.tscn [-- partes]     # contenido tareas mapa recorrido guardado campus episodio partida
godot --path . res://tools/screenshot.tscn -- lista.json carpeta    # capturas; el formato está en el script
```

## Cómo encaja todo

- `game/main.gd` une piso, jugador, cámara e interfaz. `Game`, `Progress`, `Professor` e `InputDevice` están disponibles en todas partes.
- `world/floor.gd` lee los nodos `Room`, `Doorway`, `Prop`, `Npc`, `Portal` y `Stairs` del piso, y genera muros, suelos y colisiones del contorno.
- Al aire libre se suman `Terrace`, `Steps`, `Creek`, `Trail` y `Thicket`. `world/relief.gd` calcula con ellos la altura del suelo, y todo lo demás la pregunta ahí: pies, objetos, plantas y colisiones.
- Un `Prop` con `prompt` se puede usar: abre `scenes/screens/<screen>.tscn` o la conversación `cue` de su `dialogue`. Si hay varias variantes se llaman `cue_1`, `cue_2`... y van rotando.
- Los diálogos piden cosas con `do Game...` y `do Progress...`.
- Un `Memory` es un recuerdo de los cuatro, en `content/memories/`. Su desenlace deja un hecho con `do Progress.fact(...)`, que abre la postal y los nodos `Keepsake`.
- Una pantalla hereda de `Screen`. Las pixeladas heredan de `PixelScreen` y se pintan enteras en `paint()`, a 384x216.
- `Game.lock()` y `Game.unlock()` detienen al jugador; siempre van en pareja.
- `render/room_shade.gd` calcula qué salas están reveladas y `render/occlusion_fader.gd`, qué se desvanece.
- Cada piso elige su luz, clima y cámara con un `ArtProfile` de `content/looks/`. Los materiales están en `content/finishes.tres` y las maquetas los usan por su posición: se agregan al final.
- Una maqueta hereda de `Maquette`, tiene sus colores principales como constantes y vive en el nodo `Modelo` de su prop.
- El C de las tareas pasa por `CLexer`, `CCompiler` y `CMachine`. Los errores se explican en español para estudiantes.

## Mapas

- Unidades: 1 celda = 1 metro. X crece al este y Z al sur. `gradas` y `aulas` están giradas 180° respecto al campus real; MAPA.md dice hacia dónde mira cada escena.
- Una sala mide celdas enteras. Una puerta se centra en la línea entre dos salas; girada 90° sirve para muros laterales.
- Los módulos de pared (`wall_*`) reemplazan tramos de muro: van sobre el borde norte de su sala.
- Los nombres de los nodos de un piso no se repiten dentro de la misma sala. El nombre de un portal es el que usan los demás pisos para llegar a él.

## Cuidado

- No declares constantes `Array[PackedStringArray]`: Godot 4.8 se cierra al usarlas con `in`. Usá `Array[Array]`.
- `texto % lista` solo reparte los valores si la lista es `Array`, no `PackedStringArray`.
- Una lista exportada se declara sin valor inicial, `@export var blocks: PackedStringArray`, o con su tipo, `PackedInt32Array([0, 1])`. Con `= []` el Inspector la borra al guardar el recurso y el juego exportado la recibe vacía. El validador lo revisa.
- El combate todavía no existe en esta versión: está pendiente de diseño.
