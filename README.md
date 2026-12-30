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
| Agregar una persona, un objeto o una tarea | Duplica un archivo de `content/people/`, `items/` o `tasks/` |
| Cambiar una página del navegador | `content/web/` |

Las posiciones de los muebles se cuentan desde la esquina noroeste de su sala, en celdas de un metro.

## Revisar que todo siga bien

```bash
godot --headless --path . res://tools/validate.tscn
```

Encuentra muebles encimados, salas o puertas bloqueadas, recorridos que atraviesan cosas, diálogos o pantallas que no existen y tareas sin solución; además juega una partida corta. Tarda menos de un minuto. Para revisar solo una parte, agrega al final `-- contenido`, `-- tareas`, `-- mapa`, `-- recorrido` o `-- partida`.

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
