# ECCI RPG

Juego de rol ambientado en la Escuela de Ciencias de la Computación e Informática (ECCI) de la UCR: personajes en pixel art sobre escenarios 3D con aire retro. Está hecho en Godot 4.8 con GDScript.

## Qué se puede hacer

- Recorrer los dos pisos de la ECCI y caminar por el campus hasta El Pretil: el Anexo, la quebrada y su puente amarillo, Económicas, Mate, Aulas y las gradas. También podés ir en bus.
- Juntar recuerdos entre los cuatro amigos y guardarlos en el álbum.
- Resolver tareas de C en las computadoras, escribiendo o armándolas con bloques, imprimirlas y entregárselas a la profesora.
- Armar circuitos, dibujar en las pizarras y jugar ping pong, futbolín o la consola retro.
- Viajar en el bus interno y cruzar la calle con cuidado: los carros atropellan.

## De la ECCI a El Pretil

Al salir de la ECCI, bajá a la acera y seguí hacia la izquierda. Pasás por el Anexo, cruzás el puente amarillo, subís por la zona verde de Económicas, atravesás el pasadizo de Mate y llegás por las gradas. También podés esperar el bus. La calle de comidas queda en pausa.

[![Mapa de la ruta a pie](docs/mapa/mapa.png)](MAPA.md)

Hay dos recuerdos en el camino. Ambos son ejemplos ficticios y opcionales, para sustituir por anécdotas del grupo. Podés llegar con todos después del episodio, o llevar a cada quien por su cuenta.

- **Una foto de los cuatro.** En El Pretil, usá la banca curva con cada amigo. Con las cuatro versiones, mirá el agua junto a la Carlos Monge.
- **La carrera de barquitos.** En el puente amarillo, usá el barquito de papel con cada amigo. Con las cuatro versiones, asomate al otro lado.

Lo que elijas al final cambia la postal que queda en **R**.

- [Mapa, relieve, colores y fotos de cada parada](MAPA.md)
- [Dirección de arte, fuentes, pruebas y costos de cambio](PLAZA.md)
- [Cruzar documentos y conversaciones en local](RECUERDOS.md#cruzar-notas-con-los-grupos)

## El campus en La última hoja

El episodio avanza de mañana a noche por hitos. Cuando se atasca la impresora llueve, al entregar despeja y al terminar cae la noche. El cambio se oye también dentro del edificio. Los ventanales usan haces estilizados y hasta tres monitores cercanos iluminan el laboratorio. El material de las maquetas agrupa tonos y añade grano en coordenadas locales.

**Recuerdos.** En el primer piso, acercate de frente a un sillón del pasillo principal y usá la interacción. Volvé con cada amigo desde el menú de grupo. Con **R** o **Back** del mando podés leer lo que descubrieron. La cuarta versión revela un cierre compartido. «El campo del medio» es un ejemplo ficticio para sustituir por una anécdota del grupo.

**Taller en depuración.** Abrí **F2** mientras explorás. F2 de nuevo permite jugar la prueba con el guardado suspendido. El aviso «PRUEBA F2» permanece en el HUD. Para recuperar el progreso inicial, usá **Restaurar partida y salir** dentro del taller. Las marcas son temporales.

- Elegí un piso y una sala o ensayá un hito de la ruta de soporte. Los hitos reinician la simulación.
- Alterná la hora, lluvia, textura y audio. En exteriores podés aislar el sol y la profundidad. Mové el encuadre con WASD, ajustá el ángulo de visión con Q/E y guardá una captura en la carpeta de datos del usuario.
- El panel de la derecha retoca la luz, la lluvia, el aire, el suelo, la cámara y los materiales del lugar donde estás. El cambio se ve al instante. **Guardar archivo** lo escribe en `content/`; lo que no guardés se descarta al restaurar.
- Abrí F2 junto a un objeto interactivo para ver las condiciones de sus eventos y recuerdos. «Colisiones» dibuja límites, marcadores y rutas en el momento de activarlo.

**Para editar contenido.** Cada recuerdo es un archivo de `content/memories/` y se llena [en el Inspector](#un-recuerdo-nuevo). Lo demás está en `content/campus_story.gd`. En EVENTS gana la primera regla que cumpla todas sus condiciones; usá un ID estable. SKY elige luz y lluvia según el hito. SHIFTS indica los cuatro destinos diarios del guarda y el estudiante. Cada recorrido queda dentro de una sala. Para volver al origen se usa la ruta del propio NPC.

En Godot, mové los Marker3D locales de los muebles. Approach indica una posición de acercamiento, Look orienta al jugador y Seat, Left y Right permiten situar el sprite sin mover su cuerpo físico. No hay animación nueva de sentado. Para comprobar el recuerdo, el guardado, las rutas y el taller ejecutá `godot --headless res://tools/validate.tscn -- campus`.

## Cómo abrirlo

1. Descargá [Godot 4.8](https://godotengine.org/download) (la edición normal, sin .NET).
2. En el administrador de proyectos elegí **Importar** y seleccioná `project.godot`.
3. Pulsá `F5` para jugar.

## Controles

| Teclado | Control | Acción |
| --- | --- | --- |
| `WASD` o flechas | Palanca o cruceta | Moverse |
| `E` | A | Interactuar |
| `I` | Y | Mochila |
| `Tab` | X | Abrir o cerrar el grupo, responder y cambiar de protagonista |
| `Esc` | Start / B | Opciones / salir de una pantalla |

## La última hoja · Cómo jugar

Abrí el grupo con **Tab** o **X** durante la exploración. Podés elegir a cualquiera antes de contestar. Movete con WASD o la cruceta y elegí con E o A. La primera respuesta establece si prometen esperar el bus juntos. El panel indica el objetivo inmediato, quién participó y dónde está cada amigo. El episodio se puede completar con un personaje o entre los cuatro.

**Recorrido para probar los cuatro puntos de vista**

1. Con **Dav**, en el 103, usá una PC. Elegí una solución guiada o abrí el editor y pulsá **Probar**. Si usás la opción guiada sobre un intento manual, el intento queda en `documentos/intento_N.c` en la PC. Usá la impresora con `2_promedio.c`.
2. Pasá a **BT** en el cuarto de TI. Hablá con Soporte y pedí el esquema del circuito. Aparece una pista en el grupo.
3. Pasá a **Marquito**. Usá un banco del 105 y encendé el LED con la resistencia indicada. El enlace envía el último programa probado. También podés saltarte el circuito enviando directamente desde TI o comprando papel en el segundo piso y volviendo a imprimir.
4. Con **Jose**, entrá al 101 al extremo izquierdo del pasillo. Hablá con la profesora y defendé la entrega. Podés volver con otro amigo antes de defenderla. Si no alcanza la nota, corregí el programa y reintentá.
5. Salí por la entrada principal. Desde la puerta caminá a la derecha por la acera del campus. Elegí en la parada si te vas o esperás. Después de viajar revisá el grupo y la pizarra del 101. La promesa inicial cambia lo que queda escrito, incluso con idéntica nota.

**Guardar y retomar**. Cambiar desde el grupo o desde Opciones conserva ubicación, orientación, energía, dinero, mochila y expediente de cada amigo. Solo «Partida nueva» borra el progreso. El cambio espera a que cierres el diálogo, la tienda o el minijuego actual. Al viajar juntos se reúnen en la otra parada. Si viajás solo, cada amigo sigue donde quedó.

En una partida nueva Jose tiene ₡3 000 y los demás empiezan sin saldo. Hay una hoja para todos. Las hojas, archivos, entregas pendientes, circuitos, pizarras y récords se comparten. La nota personal corresponde a quien defiende. La beca se calcula por la mejora sobre la mejor nota del grupo para esa tarea. Las dos rutas digitales funcionan sin plata.

## Cambiar algo

| Quiero... | Dónde |
| --- | --- |
| Saber cómo es una zona de verdad | [MAPA.md](MAPA.md): plano, alturas, colores, plantas y fotos |
| Mover muebles, puertas o personas | Abrí un piso de `scenes/floors/` y mové sus nodos |
| Agregar una sala | Agregá un nodo `Room` al piso y dale tamaño y baldosa: los muros salen solos |
| Unir dos salas | Poné `scenes/world/doorway.tscn` o `door.tscn` sobre la línea que las separa |
| Agregar un mueble o un árbol | Arrastrá una escena de `scenes/props/` dentro de la sala |
| Hacer una loma, unas gradas, un sendero, una quebrada o un jardín | [Terreno al aire libre](#terreno-al-aire-libre) |
| Cambiar la luz, la lluvia, la cámara o los materiales | [Luz, color y materiales](#luz-color-y-materiales), desde el Inspector o en vivo con F2 |
| Hacer que un objeto haga algo | En el Inspector, llená `prompt` y un `dialogue` con su `cue`, o un `screen` |
| Crear o cambiar un recuerdo | Duplicá un archivo de `content/memories/` y [llenalo en el Inspector](#un-recuerdo-nuevo) |
| Ajustar el episodio | [Mensajes del grupo](content/last_sheet_text.gd), [diálogos](content/dialogue/ultima_hoja.dialogue), [transiciones](game/state/last_sheet.gd) y [perfiles](game/state/party.gd) |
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

### Terreno al aire libre

Un piso exterior se arma con nodos hijos del `Floor`. Las pendientes, los cortes y las colisiones salen solos. [quebrada.tscn](scenes/floors/quebrada.tscn) usa casi todos.

![La quebrada en el editor de Godot, con la curva del sendero seleccionada y un recuerdo en el Inspector](docs/capturas/editor.jpg)

| Nodo | Qué hace |
| --- | --- |
| `Room` | Su Y es la altura del suelo. Con `sloped`, el suelo se inclina solo entre las salas y terrazas vecinas. Con `open_air` no lleva muros |
| `Terrace` | Un plano horizontal: un descanso, una cima o el arranque de un puente |
| `Steps` | Gradas, rampa, abanico o puente. Se coloca sobre el desnivel, de −Z a +Z, y toma la altura de sus dos extremos |
| `Creek` | Quebrada. Excava el terreno a lo largo de su curva. La altura de cada punto es la del agua |
| `Trail` | Sendero pintado a lo largo de su curva. Con `guide` lleva la franja podotáctil |
| `Thicket` | Macizo de plantas. Elegí las especies y la densidad. Deja libres los senderos, el agua y las gradas. Con `solid` apagado se puede cruzar |

Las curvas se arrastran en el editor como cualquier `Path3D`. Una pendiente fuerte no se puede subir caminando: necesita gradas, una rampa o un trecho más largo.

### Luz, color y materiales

![El puente amarillo de mañana, con lluvia, al atardecer y de noche](docs/capturas/horas.jpg)

- **El perfil de un lugar** está en `content/looks/` y cada piso lo elige en su propiedad `look`. Guarda la luz de mañana, tarde, atardecer y noche, la lluvia, la bruma, las hojas en el aire, el musgo, los charcos, el color y la cámara. Varios pisos pueden compartirlo: `gradas` lo usan la plaza y Aulas.
- **Los materiales de las maquetas** están en `content/finishes.tres` y son de todo el juego: dibujo, fuerza, chorretes, musgo y humedad. Cada maqueta los pide por su posición. Para agregar uno, ponelo al final de la lista y en el mismo lugar del `enum` de [garden_mesh.gd](render/garden_mesh.gd).
- **El acabado de un modelo GLB** se elige en `models`, en ese mismo archivo. Después hay que reimportar el modelo.

### Un recuerdo nuevo

![Una voz en el puente y el recuerdo completo en el álbum](docs/capturas/recuerdos.jpg)

1. Duplicá un archivo de `content/memories/` y dale otro `stable_id`.
2. En **Dónde y cuándo**, indicá el piso, la sala y el objeto que lo despierta: su `cue`, o su `screen` si abre una pantalla. El objeto necesita un `prompt`.
3. En **Cuatro voces**, escribí qué recuerda cada quien y qué se entiende al juntarlas. Con esto ya funciona.
4. En **Recompensa** va el desenlace, si lo querés: un diálogo y su `ending`. Ese diálogo deja un hecho con `do Progress.fact("...")`; escribí el mismo texto en `reward`.
5. Ese hecho abre la postal de `scenes/postcards/` y hace aparecer en el mapa los nodos `Keepsake` que lo tengan en `fact`. `captions` cambia el pie de la postal según la decisión.

El validador avisa si falta algo y juega cada recuerdo completo. [RECUERDOS.md](RECUERDOS.md) explica cómo escoger la anécdota.

### Referencia visual del campus

Usá la sala `front` de [campus.tscn](scenes/floors/campus.tscn) como punto de comparación. Desde F2 viajá al frente de la ECCI y compará mañana, atardecer y lluvia desde el sendero a la parada. Probá también el paso entre el jardín y la puerta con la cámara en movimiento.

- **Silueta y capas.** Separá los volúmenes de concreto, ladrillo y vidrio. En la entrada, los listones de madera proyectan sombra sobre el acceso y las letras iluminadas identifican el edificio. Reservá el mayor contraste para la puerta, la señalización y los personajes.
- **Maquetas.** Los archivos `*_model.gd` de `render/` heredan de [Maquette](render/maquette.gd) y combinan piezas de [garden_mesh.gd](render/garden_mesh.gd) en una superficie reutilizable. El nodo Modelo vive dentro de la escena del objeto. Para moverlo, mové el padre junto con sus cajas de colisión.
- **Suelo y plantas.** El suelo usa muestras de 32 píxeles por celda con semilla fija. `wildflowers` añade hierbas transitables sobre el césped. Los árboles y las jardineras tienen colisión y sombra; la copa se desvanece cuando tapa al personaje.
- **Encuadre.** Los pasillos principales miden cinco celdas y los tramos norte y sur del primer piso, seis. Dejá libres los giros y los puntos de interacción. `lead`, en el perfil del lugar, adelanta la vista hacia la fachada. La referencia del campus es una celda y media.
- **Interfaz.** [campus_style.gd](ui/campus_style.gd) reúne colores y marcos. En el grupo la voz activa se alinea a la derecha. Para incluir un retrato en CHATS usá el nombre del personaje seguido de tres espacios y el mensaje. Una línea sin autor conocido se muestra como texto.

### Identidad y guardado

- En `content/people/`, `content/items/` y `content/tasks/`, `stable_id` es la identidad de cada recurso. Para crear uno por duplicación, cambiá esa clave. Para renombrar un archivo, mantenela. Usá letras, números y guiones bajos. Mantené las referencias de Godot al mover recursos. Cada instancia de pizarra necesita un `board_id` único y permanente.
- La ruta `file` de una tarea identifica el archivo que ve el estudiante. Mantenela estable para recuperar el código del estudiante. Cada tarea necesita también `tools/solutions/<stable_id>.tres`. Duplicá [este ejemplo](tools/solutions/hola.tres), ajustá el texto exacto `placeholder`, los bloques ordenados `lines` y las pruebas opcionales `variants`. Las soluciones quedan fuera de la exportación. Las habilidades de calificación nuevas sí requieren programar su regla.
- `Progress` coordina las acciones. [Wallet](game/state/wallet.gd), [Inventory](game/state/inventory.gd) y [AcademicProgress](game/state/academic_progress.gd) contienen las reglas. Usá las acciones de `Progress` para modificar la partida desde pantallas o diálogos. Así una compra se guarda entera.
- [SaveStore](game/state/save_store.gd) lee `user://partida.cfg`. Al guardar por primera vez una partida antigua, conserva el original con el sufijo `.v0.bak`, `.v1.bak`, `.v2.bak` o `.v3.bak` y escribe la versión 4. Quienes estaban en un local retirado o en la calle de comidas reaparecen en la acera de la ECCI. Al migrar desde la versión 2 se ajustan las posiciones de los cuatro personajes al nuevo ancho de los pasillos y a los árboles del campus. Las versiones anteriores conservan el inventario y el saldo del protagonista inicial. Las claves históricas siguen vigentes. Un archivo incompatible o de versión posterior queda protegido contra sobrescritura. Si ocurre, conservá una copia y abrilo con una versión compatible antes de seguir jugando.

La [propuesta de campaña](PROPUESTA_RPG.md) distingue el episodio disponible de los sistemas futuros. La [guía de recuerdos](RECUERDOS.md) incluye la herramienta opcional para buscar fechas en archivos privados fuera de Git.

## Revisar que todo siga bien

```bash
godot --headless --path . res://tools/validate.tscn
```

Encuentra muebles encimados, salas o puertas bloqueadas, recorridos que atraviesan cosas, diálogos o pantallas que no existen y tareas sin solución; además juega una partida corta. También comprueba las migraciones de partidas. Para revisar solo una parte, agregá al final `-- contenido`, `-- tareas`, `-- mapa`, `-- recorrido`, `-- guardado`, `-- campus`, `-- episodio` o `-- partida`.

## Generar el juego para publicar

En **Proyecto > Exportar** están listos Windows y Linux. La primera vez, Godot pide descargar las plantillas de exportación. También se puede desde la consola:

```bash
godot --headless --path . --export-release Windows "build/windows/ECCI RPG.exe"
godot --headless --path . --export-release Linux build/linux/ecci-rpg.x86_64
```

Godot guarda una copia convertida de cada recurso y solo la rehace si cambia el archivo del recurso. Si cambiaste el tipo o el valor inicial de una variable `@export`, borrá la carpeta `.godot/exported` antes de exportar.

## Estructura

```text
assets/     Modelos, sprites, suelos, letreros, iconos y fuentes
content/    Personas, objetos, tareas, diálogos, recuerdos, perfiles de luz y materiales: datos, sin código
scenes/     Pisos, muebles, postales y pantallas
world/      Piso, salas, terreno, senderos, muros, puertas, personas, jugador y tráfico
game/       Reglas: partida, viajes, interacción y calificación
render/     Shaders, luces, cámara, maquetas, plantas y revelado de salas
ui/         Diálogos, avisos, menú y tema
screens/    Tienda, computadora, impresora, circuitos y minijuegos
c/          Compilador de C que usa la computadora del juego
tools/      Validador y capturas; no se incluye al exportar
docs/       Imágenes de la documentación; Godot no las importa
addons/     Dialogue Manager 4.3 (licencia MIT)
```
