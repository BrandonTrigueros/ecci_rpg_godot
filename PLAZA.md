# Un cajón entre clases

**Objetivo jugable.** Que un estudiante de la UCR reconozca un punto de encuentro antes de leer el rótulo y que una persona de fuera quiera saber por qué cuatro amigos recuerdan la misma foto de formas distintas.

## Un recorrido de prueba

1. Salí de la ECCI. Bajá a la acera y caminá hacia la izquierda. Los postes guían por el Anexo, el puente amarillo, Económicas, el pasadizo de Mate, Aulas y las gradas. La parada también permite viajar en bus.
2. Frente al girasol, acercate al cuaderno de la banca curva y usá E. Con Tab cambiá de perspectiva. Cada personaje mantiene su ubicación. Si tomaron juntos el último bus, quedan todos en la misma parada.
3. Con la cuarta versión buscá el reflejo en la fuente de la Carlos Monge. La elección cambia la orientación y el pie de la postal en el álbum de R. Cerrar y volver a abrir conserva la decisión.
4. Volvé a pie por las gradas, a la derecha de Generales, o en bus. Esta visita opcional no resuelve la entrega ni sustituye la decisión final de esperar al grupo en la ECCI.

La prueba se llama **Una foto de los cuatro**. Es ficción del prototipo, igual que *El campo del medio* y *La carrera de barquitos*. No las presentemos como vivencias de los autores. [Cómo reemplazarla con un recuerdo acordado](RECUERDOS.md).

## Referencias y licencias de diseño

| Referencia consultada | Qué tomamos | Qué adaptamos |
|---|---|---|
| [Plano UCR de Finca 1, página 2](https://www.ucr.ac.cr/medios/documentos/2025/mapa_puntos-ubicacion_25_digital-67a66e0aeb093.pdf#page=2) | Computación 25, Carlos Monge 28 y Estudios Generales 33 como hitos | Cinco escenas exteriores con el camino comprimido. [MAPA.md](MAPA.md) compara cada parada con el campus. |
| [Sitios emblemáticos de la UCR](https://www.ucr.ac.cr/acerca-u/campus/sitios-emblematicos.html) y [galería de la plaza](https://www.ucr.ac.cr/multimedios/galerias/reinauguracion-del-pretil.html) | El Pretil como lugar para esperar, estudiar y hacer grupo. La banca curva. | Acercamos el girasol de la cara sur de Generales a la banca para que ambos orienten a la vez. |
| [Fotografía del mural de Generales](https://www.ucr.ac.cr/noticias/2022/8/12/que-humanismo-debemos-formar-en-la-ucr.html) | Sol, mosaico, sombra de árboles, alero y fachada acristalada. El original es de Eduardo Torijano. | Relieve nuevo de pétalos facetados y teselas. No usamos la foto como textura. |
| [Fuente frente a la biblioteca](https://www.ucr.ac.cr/noticias/2015/8/22/75-anos-de-grandes-acciones-grandes-logros.html) | Pátina verde, base circular, dos niveles, biblioteca detrás. | Silueta de cisne simplificada. El reflejo es una ilustración narrativa en el álbum. Las ondas en el mundo son animación de material. |
| [Servicio interno, documento de 2024](https://www.ucr.ac.cr/medios/documentos/2024/horario-bus-interno-i-2024-b-660d7d839027d.pdf) y [fotografías de autobuses](https://www.ucr.ac.cr/noticias/2015/08/24/clases-inician-con-mejoras-en-servicio-de-transporte.html) | Circulación por la Milla, andén, color del bus en la postal. | El enlace directo ECCI–Pretil y sus rótulos son ficción. No se reproducen paradas ni tiempos de viaje reales. |

Los edificios nuevos son exteriores. El acceso a ambos pisos de la ECCI continúa disponible. Los locales se conservan para edición en el proyecto. Quedan fuera de la partida normal y de F2. Eso por sí solo no reduce el peso de una exportación que incluya todos los recursos.

## Estilo visual de la sede

![El Girasol, la fuente y la entrada de la ECCI antes y después de la vegetación y los perfiles de luz](docs/capturas/antes_y_despues.jpg)

La identidad parte del campus húmedo. Usar sombra azul verdosa, concreto crema, bronce con pátina, ladrillo tostado y brotes de veranera. Reservar los amarillos más claros para el sol, la luz y las pistas. Elegir una silueta propia para cada plaza. Dejar un vacío de lectura cerca de los pies y colocar el detalle fino en los bordes.

- **Primer plano.** Copas, maceteros, borde de la acera. El voladizo visual de cada árbol activa la transparencia delante del jugador sin agrandar la colisión de la base.
- **Plano de juego.** Sprites originales, sombras de contacto impresas en el piso, bordes de césped con brotes y recorridos libres. La piedra usa juntas, la tela trama, la madera vetas y el metal pequeñas rayas. Respetar pantallas y señalética.
- **Fondo.** Aleros con sombra, celosías de la biblioteca y pétalos de dos valores. La óptica enfría y suaviza el fondo en función de la pendiente de cámara. La aproximación usa el plano del suelo y puede desenfocar la parte alta de un edificio. No es un cálculo por profundidad de cada fragmento.
- **Tiempo.** La hierba se mueve más en las puntas que en el suelo. El agua rompe la luz en pinceladas animadas. Los faroles se encienden con lluvia o al atardecer. Los NPC caminan en zonas delimitadas.

Las fotos del usuario orientan la composición por planos, los distintos valores de luz y la lectura en miniatura. Una siguiente maqueta necesita boceto de silueta, paleta, una función jugable y dos vistas aprobadas antes de multiplicarla por el mapa. Las fachadas aquí se escribieron con geometría propia. Muchos muebles todavía conservan geometría y atlas de origen.

## Aplicación de los videos de Coding Quests

[Why 3D Games Look Bad in Godot](https://www.youtube.com/watch?v=0792U-wuwjA), especialmente 2:20, 5:14, 7:09, 10:02, 14:41 y 17:01. Primero cambiar la incidencia del sol y revisar cómo se lee el lado en sombra. Agregar contacto, movimientos pequeños y profundidad. Volver a mirar con el sol apagado. El juego tiene renderer Mobile. Mantuvimos un acabado compartido, cielo, rebote, capas en pantalla y sombra de contacto estática. No se activó SDFGI, SSIL ni niebla volumétrica. Las escenas de vegetación se agrupan en mallas. Medir el costo en el dispositivo objetivo antes de pasar a instancias o añadir más luces con sombra.

[They Both Used AI to Make Games. What Went Wrong?](https://www.youtube.com/watch?v=2liuhWXHQ6A). Antes de aceptar un cambio, quien lo integra debe poder explicar dónde empieza, qué otro comportamiento comparte y qué evidencia demostraría un error. Ejemplo del bus. Cambiar el texto del destino deja vigente el enlace físico. Cambiar únicamente el enlace rompe la llegada de los amigos si faltan los tres marcadores. El validador revisa el contrato. La prueba del episodio ejecuta los dos desenlaces.

### Ejercicios de entrega entre compañeros

| Cambio pequeño | Predicción | Prueba |
|---|---|---|
| Desactivar «Sol» en F2 | Desaparece la luz directa. Se mantienen rebote y faroles | Comparar la fuente al atardecer con el mismo encuadre. |
| Desactivar «Profundidad» | Se elimina el tratamiento añadido al exterior. Queda la óptica base del juego. | Verificar que se lea el sprite y que no cambien las colisiones. |
| Mover la banca en la escena | Se mueven modelo, cajas y acción. El ID del recuerdo se mantiene. | Ejecutar mapa y campus. Buscar la banca con dos protagonistas. |
| Ocultar un barrio | El taller y los destinos activos coinciden. Las partidas antiguas siguen abriendo. | Ejecutar contenido, guardado, recorrido y episodio. |
| Editar una voz | Solo cambia el texto de esa persona. | Borrar la voz en una copia de trabajo. La prueba de contenido debe fallar. Restaurarla y abrir R. |

## Dónde se edita y qué habría facilitado el cambio

| Área | Implementación | Próxima simplificación si crece |
|---|---|---|
| Ruta | [Catálogo](world/campus_catalog.gd) y los cinco pisos de [MAPA.md](MAPA.md). Cada Portal apunta a una llegada. | Un recurso de ruta con ID, modo, dos extremos, nombre público y punto de rescate. Generaría rótulos y alternativas del diálogo. Hoy queda una parada de bus por escena y el atropello asume ese mismo punto. Hacerlo antes de una tercera parada. |
| Edición | F2 toma las escenas activas, deja seleccionar la sala y probar hora, hito y colisión. El panel de la derecha edita el perfil y los materiales, y los guarda. El trazado se guarda en Godot o en el .tscn. | Anotar en cada perfil los puntos de vista que se capturan, para comparar siempre lo mismo. |
| Arte | [Perfiles](content/looks), [materiales](content/finishes.tres), [maquetas](render/maquette.gd), [primitivas](render/garden_mesh.gd), [acabado](render/world_surface.gdshaderinc) y [óptica](render/optics.gdshader). Las colisiones son hijas de Prop. | Las maquetas eligen material por pieza, pero cada modelo GLB lleva uno solo. Si un mueble mezcla madera y metal, rehacerlo como maqueta. |
| Relato | [Recuerdos](content/memories), [desenlaces](content/dialogue/recuerdos.dialogue), [reglas del episodio](content/campus_story.gd), [álbum](screens/album.gd). El aviso y la interacción consultan la misma regla. | La condición `step` de un recuerdo usa los hitos de La última hoja. Con un segundo capítulo, cada capítulo debería traer los suyos. |
| Partidas | [SaveStore](game/state/save_store.gd) v4 devuelve personajes del barrio pausado a puntos distintos de la acera. La posición permanece por personaje. | Usar anclas persistentes por zona y un desplazamiento local. Evitaría migrar coordenadas absolutas al mover un pasillo. Congelar las migraciones antiguas. |
| Archivo privado | Dos comandos Python sin dependencias. Solo una ficha revisada sale del archivo de trabajo. | Antes de automatizar más, etiquetar una muestra independiente por semestre y medir cuántos recuerdos distintos recuperamos y a qué costo de lectura. |

## Comprobación local

Desde una copia limpia con Godot 4.8 ejecutar la importación y después las pruebas. Si en el primer arranque Godot intenta abrir el tema antes de importar las fuentes, completar la importación y reabrir el proyecto. El complemento de diálogos puede reportar recursos de editor al salir. Para capturar, usar un entorno gráfico. Utilizar únicamente listas de confianza, porque el capturador histórico admite expresiones. La lista de la plaza usa campos declarativos.

```bash
godot --headless --import
godot --headless --fixed-fps 60 res://tools/validate.tscn
python3 -B tools/recuerdos/test_seleccionar.py
godot --resolution 1440x810 --fixed-fps 15 --rendering-method gl_compatibility res://tools/screenshot.tscn -- tools/plaza.json ../capturas-ucr
```

[La lista reproducible](tools/plaza.json) recorre la ruta a pie, compara el mismo punto de vista en la fuente con y sin sol, y fija el estado de la postal para revisarla. Los peatones pueden moverse entre tomas. La comprobación jugable del desbloqueo se hace en [check_campus](tools/checks/check_campus.gd). No usar los FPS del modo de captura con reloj fijo como medida de rendimiento real.

## Crecimiento por escenas

| Prioridad | Trayecto propuesto | Qué debería aportar |
|---|---|---|
| 1 | Caminar de la ECCI a la fuente con dos personas ajenas al grupo | Saber si encuentran el camino sin mapa, dónde se les hace largo y si entienden el malentendido de la foto sin que alguien se lo explique. |
| 2 | Un recuerdo aprobado en Aulas, Mate o Económicas | Hoy esas paradas solo tienen conversaciones. Con lluvia, el pasadizo de Mate sirve para elegir entre seguir o esperar a alguien. |
| 3 | Enlace peatonal hacia Finca 2 frente al bus interno | Dar valor al viaje compartido, una conversación que solo ocurre en esa compañía o una oportunidad de explorar. Revisar fotos y trayectos del semestre elegido antes de producir. |
| 4 | Cicloparqueo o acceso al tren | Solo incorporarlo si una anécdota requiere ese medio. Verificar para el año del capítulo. |

Un semestre queda listo para ampliar cuando cada personaje ofrece información exclusiva, al menos una elección deja rastro, una persona ajena al grupo puede explicar el remate y un compañero logra editar una escena sin pedirle a la IA que rehaga el mapa.
