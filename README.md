# ECCI RPG

Juego de rol ambientado en la Escuela de Ciencias de la Computación e Informática (ECCI) de la UCR: personajes en pixel art sobre escenarios 3D con aire retro. Está hecho en Godot 4.8 con GDScript.

## Qué se puede hacer

- Recorrer los dos pisos de la ECCI, el campus y la calle de comidas, con sus locales.
- Resolver tareas de C en las computadoras, escribiendo o armándolas con bloques, imprimirlas y entregárselas a la profesora.
- Armar circuitos, dibujar en las pizarras y jugar ping pong, futbolín o la consola retro.
- Viajar en el bus interno y cruzar la calle con cuidado: los carros atropellan.

## Cómo abrirlo

1. Descarga [Godot 4.8](https://godotengine.org/download) (la edición normal, sin .NET).
2. En el administrador de proyectos elige **Importar** y selecciona `project.godot`.
3. Pulsa `F5` para jugar.

## Controles

| Teclado | Control | Acción |
| --- | --- | --- |
| `WASD` o flechas | Palanca o cruceta | Moverse |
| `E` | A | Interactuar |
| `I` | Y | Mochila |
| `Esc` | Start / B | Opciones / salir de una pantalla |

## Cambiar algo

| Quiero... | Dónde |
| --- | --- |
| Mover muebles, puertas o personas | Abre un piso de `scenes/floors/` y mueve sus nodos |
| Agregar una sala | Agrega un nodo `Room` al piso y dale tamaño y baldosa: los muros salen solos |
| Unir dos salas | Pon `scenes/world/doorway.tscn` o `door.tscn` sobre la línea que las separa |
| Agregar un mueble | Arrastra una escena de `scenes/props/` dentro de la sala |
| Hacer que un objeto haga algo | En el Inspector, llena `prompt` y un `dialogue` con su `cue`, o un `screen` |
| Cambiar un diálogo | `content/dialogue/` (pestaña **Dialogue** de Godot) |
| Agregar una persona, un objeto o una tarea | Duplicá un recurso en `content/people/`, `items/` o `tasks/` y seguí la guía de identidad y guardado |
| Cambiar una página del navegador | `content/web/` |

Las posiciones de los muebles se cuentan desde la esquina noroeste de su sala, en celdas de un metro.

### Una habitación, dos formas de trabajar

El mapa que ejecuta el juego es la escena del piso. La persona que usa el editor y el agente que modifica texto trabajan sobre el mismo `.tscn`. Hacé una sola edición por vez. Si el editor detecta cambios externos, recargá la escena antes de guardar para no sobrescribirlos.

**Ejemplo reproducible**. En el [primer piso](scenes/floors/first.tscn), corré medio metro al oeste la impresora del 101. La posición es local a `lab101`. Su esquina noroeste está en `(-17, 0, -9)`, por lo que la nueva posición global de la impresora será `(-1.3, 0, -8.25)`.

1. **En Godot**, abrí `first.tscn`, seleccioná `lab101/printer` en el árbol, y en el Inspector cambiá `Transform > Position > X` de `16.2` a `15.7`. Guardá la escena y probá con F5. La impresora ya trae su modelo, su colisión y su interacción.
2. **En VS Code o con IA**, buscá el nodo por el par `parent="lab101"` y `name="printer"`. Cambiá solo la traslación de su `Transform3D`. Las primeras nueve cifras representan los ejes de la transformación y las últimas tres son X, Y, Z. Conservá el número de recurso que tenga tu escena.

```diff
 [node name="printer" parent="lab101" instance=ExtResource("30")]
-transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 16.2, 0, 0.75)
+transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 15.7, 0, 0.75)
```

Para reproducirlo desde GDScript en una escena de pruebas, `var room := floor_node.get_node("lab101") as Room` y `room.get_node("printer").position.x = 15.7` cambian la instancia en memoria. Para conservar un cambio, editá el `.tscn`. Si automatizás la creación con `PackedScene.pack()`, asigná `owner` al piso en los nodos nuevos y guardá primero en una escena de prueba. Revisá el diff antes de sustituir el original.

**Para construir una sala nueva**

- Creá un nodo `Room` bajo la raíz `Floor` o duplicá en texto el bloque de una sala vacía que use `world/room.gd`. Dale un nombre único, `title`, `size` y `tile`. Una celda equivale a un metro. X crece al este y Z al sur. Para un aula de 8 por 6 al este de una sala que empieza en X=0 y mide 10, la esquina nueva comienza en X=10. Verificá que haya espacio libre.
- Colocá los muebles como hijos de la sala. Instanciá recursos de `scenes/props/`. El Inspector de `Prop` expone `prompt`, `screen` y `dialogue` con `cue`. Si se indican ambos, `screen` tiene prioridad. En el texto, reutilizá el `ExtResource` de la escena del mueble o declará uno único.
- En el grupo `Puertas` del piso, instanciá `scenes/world/door.tscn` para una puerta o `doorway.tscn` para un vano. Centrá el nodo en el borde común. Para una pared paralela a Z, giralo 90° sobre Y. Un `Portal` cambia de escenario y requiere un destino. Un `Doorway` abre el muro dentro del mismo escenario.
- El 101 ocupa dos rectángulos. `Puertas/hall-lab101` comunica el pasillo con `lab101-entry` en `(4, 0, 0)`. `Puertas/lab101-inner` abre cinco metros entre esa entrada y `lab101` en `(0, 0, -4.5)`. Un título visible puede abarcar varias salas.
- [Floor](world/floor.gd) recorre los nodos y regenera suelo, paredes y colisiones del perímetro. En el editor espera medio segundo o pulsá **Regenerar muros y suelos** en el piso. En ejecución se reconstruyen al cargarlo. No edites el nodo interno `Generado`.

En una copia recién clonada, importá primero con `godot --headless --path . --import`. Después de cualquiera de las dos ediciones, corré estas comprobaciones desde la raíz.

```bash
godot --headless --path . res://tools/validate.tscn -- contenido mapa recorrido
```

Para pedir el cambio a un agente, indicá piso, ruta del nodo, desplazamiento y límites. Por ejemplo, «En `first.tscn` mové `lab101/printer` 0,5 m al oeste. Conservá su giro, su interacción y el resto del piso. Revisá el diff y validá contenido, mapa y recorrido».

### Identidad y guardado

- En `content/people/`, `content/items/` y `content/tasks/`, `stable_id` es la identidad de cada recurso. Para crear uno por duplicación, cambiá esa clave. Para renombrar un archivo, mantenela. Usá letras, números y guiones bajos. Mantené las referencias de Godot al mover recursos. Cada instancia de pizarra necesita un `board_id` único y permanente.
- La ruta `file` de una tarea identifica el archivo que ve el estudiante. Mantenela estable para recuperar el código del estudiante. Cada tarea necesita también `tools/solutions/<stable_id>.tres`. Duplicá [este ejemplo](tools/solutions/hola.tres), ajustá el texto exacto `placeholder`, los bloques ordenados `lines` y las pruebas opcionales `variants`. Las soluciones quedan fuera de la exportación. Las habilidades de calificación nuevas sí requieren programar su regla.
- `Progress` coordina las acciones. [Wallet](game/state/wallet.gd), [Inventory](game/state/inventory.gd) y [AcademicProgress](game/state/academic_progress.gd) contienen las reglas. Usá las acciones de `Progress` para modificar la partida desde pantallas o diálogos. Así una compra se guarda entera.
- [SaveStore](game/state/save_store.gd) lee `user://partida.cfg`. Al guardar por primera vez una partida antigua, conserva el original en `user://partida.cfg.v0.bak` y escribe la versión 1. Las claves históricas siguen vigentes. Un archivo incompatible o de versión posterior queda protegido contra sobrescritura. Si ocurre, conservá una copia y abrilo con una versión compatible antes de seguir jugando.

La [propuesta de campaña](PROPUESTA_RPG.md) describe el diseño futuro de la historia y los sistemas pendientes.

## Revisar que todo siga bien

```bash
godot --headless --path . res://tools/validate.tscn
```

Encuentra muebles encimados, salas o puertas bloqueadas, recorridos que atraviesan cosas, diálogos o pantallas que no existen y tareas sin solución; además juega una partida corta. También comprueba las migraciones de partidas. Para revisar solo una parte, agregá al final `-- contenido`, `-- tareas`, `-- mapa`, `-- recorrido`, `-- guardado` o `-- partida`.

## Generar el juego para publicar

En **Proyecto > Exportar** están listos Windows y Linux. La primera vez, Godot pide descargar las plantillas de exportación. También se puede desde la consola:

```bash
godot --headless --path . --export-release Windows "build/windows/ECCI RPG.exe"
godot --headless --path . --export-release Linux build/linux/ecci-rpg.x86_64
```

## Estructura

```text
assets/     Modelos, sprites, suelos, letreros, iconos y fuentes
content/    Personas, objetos, tareas, diálogos y páginas: datos, sin código
scenes/     Pisos, muebles y pantallas
world/      Piso, salas, muros, puertas, personas, jugador y tráfico
game/       Reglas: partida, viajes, interacción y calificación
render/     Shaders, luces, cámara y revelado de salas
ui/         Diálogos, avisos, menú y tema
screens/    Tienda, computadora, impresora, circuitos y minijuegos
c/          Compilador de C que usa la computadora del juego
tools/      Validador y capturas; no se incluye al exportar
addons/     Dialogue Manager 4.3 (licencia MIT)
```
