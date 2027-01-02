# De WhatsApp a una escena de ECCI RPG

**Pregunta de dirección** · ¿En qué momento empezamos a guardarnos campo sin que nadie lo pidiera? Tomémosla como una hipótesis para el primer taller. Si otra pregunta representa mejor a los cuatro, cambien la pregunta antes de escoger escenas.

La conversación de meses sobre un proyecto puede caber en tres minutos. Una tarde de seis mensajes puede sostener todo un capítulo. El archivo sirve para reencontrar detalles y contrastar versiones. Ustedes deciden qué vale la pena contar. La ficción conecta esos recuerdos con decisiones que otra persona pueda disfrutar.

## El primer ensayo, en un semestre

En una sesión de una hora, cada integrante lleva tres recuerdos escritos por separado antes de leer los chats. Uno que todavía le da risa, uno en que alguien le ayudó y uno que cree que los demás recuerdan distinto. Anotar en privado también lo que queda fuera del juego. Nadie tiene que contar por qué excluye algo.

| Minutos | Actividad | Resultado |
|---|---|---|
| 0–10 | Compartir las doce tarjetas. Agrupar varias versiones del mismo suceso sin votar cuál es la verdadera. | Una línea de tiempo con huecos explícitos. |
| 10–25 | Contrastar con hasta doce fechas sugeridas por el índice. Cada uno puede rescatar un momento que no salió. | Entre cuatro y seis candidatos para conversar. |
| 25–40 | Cada uno cuenta qué quería en ese momento y qué supo después. Buscar qué habría cambiado de tomar otra decisión. | Dos situaciones con intereses en tensión. |
| 40–55 | Actuar una escena dos veces con elecciones distintas, usando objetos y habitaciones del juego. | Una misión principal de 15–25 minutos y, como máximo, dos escenas opcionales de 2–4 minutos. |
| 55–60 | Acordar qué puede publicarse, quién revisa el guion y qué se guarda para otra ocasión. | Ficha aprobada o pendiente. La duda deja la escena pendiente. |

En la primera prueba usen los dos grupos. Cada pareja puede proponer después un resumen acordado de un intercambio privado que cambie la lectura del evento. Con cuatro personas hay seis parejas posibles. Eviten importar esos seis historiales por defecto.

## Preparación local

[seleccionar.py](tools/recuerdos/seleccionar.py) trabaja sin red, sin paquetes externos y sin modelo. Requiere Python 3.10 o posterior. Guarda únicamente un índice privado. Los nombres de autores se usan en memoria para contar voces aproximadas. El CSV contiene fechas, números de mensajes y autores, categorías generales y referencias de línea por archivo. Sigue siendo información privada.

1. Acuerden las fuentes y periodos permitidos. Exporten los grupos autorizados como TXT sin multimedia. Extraigan los TXT del ZIP **fuera del repositorio** en una carpeta privada sin sincronización pública. Usen una copia por conversación, respetando el mismo horario y orden de fecha. Conserven aparte cuál fue el primer archivo (C1), el segundo (C2) y así sucesivamente.
2. Creen opcionalmente un archivo `fechas.txt` junto a los TXT, una fecha ISO por línea. Una fecha marcada dentro del intervalo entra aunque no tenga mensajes. Si solo recuerdan el mes, mantengan la tarjeta sin fecha y revisen ese mes por separado.
3. Desde la raíz del proyecto, ajusten el intervalo y las rutas. El ejemplo usa fechas ficticias.

```bash
python3 -B tools/recuerdos/seleccionar.py \
  --desde 2022-03-01 --hasta 2022-07-31 --limite 12 \
  --fechas ../archivo-privado/fechas.txt \
  --salida ../archivo-privado/semestre-1.csv \
  ../archivo-privado/grupo-a.txt ../archivo-privado/grupo-b.txt
```

Cada archivo debe tener fechas numéricas con día primero, o mes primero con `--mes-primero` para toda la ejecución. Se admiten variantes habituales como `[3/5/22, 7:11:02 p. m.] Autor: texto` y `03/05/2022, 19:11 - Autor: texto`. Verifiquen manualmente un día al inicio y otro al final de cada archivo. Dos fechas ambiguas o un cambio de teléfono pueden desordenar la historia. El script rechaza rutas dentro del proyecto y no sobrescribe un CSV existente.

**Cómo se eligen las fechas.** Primero se reservan las marcadas. Después se busca un día con hasta 15 mensajes y alguna pista de apoyo o cambio. Para el resto se valoran diversidad de temas, coincidencia de canales, participación y cobertura de meses diferentes. El volumen deja de sumar a partir de 60 mensajes. Los candidatos automáticos restantes se separan por más de dos días para evitar que una misma entrega ocupe toda la lista. Pueden salir menos fechas que el límite.

**Qué revisar.** Una referencia como `C2 L118-145` apunta a las líneas del segundo TXT. Miren también la preparación y el día siguiente. ¿Se repitió el chiste meses después? ¿Se ayudaron sin decirlo en el chat? ¿El conflicto del lunes y la entrega del viernes eran el mismo proyecto? Reúnan las fechas bajo un mismo identificador si comparten una causa. Conserven por separado el origen de cada detalle. Los nombres cambiantes, mensajes de sistema, archivos omitidos y copias duplicadas pueden distorsionar los conteos. Las palabras clave no detectan ironía ni permiten deducir sentimientos.

Las pruebas usan texto inventado. Ejecutar con `python3 -B tools/recuerdos/test_seleccionar.py`.

## Cruzar notas con los grupos

Hay dos preguntas distintas. `seleccionar.py` sugiere días para redescubrir historias. [cruzar.py](tools/recuerdos/cruzar.py) parte de lo que ya recuerdan y localiza pasajes candidatos. Se pueden correr por separado. Ambos leen los TXT de WhatsApp línea por línea y escriben fuera del proyecto. Los dos CSV son privados. No los distribuyan con el juego.

Para esta pasada escriban **una anécdota por párrafo** de Word DOCX, o una por línea en TXT o Markdown. Si saben el día, comiencen con AAAA-MM-DD. Para un recuerdo sin fecha agreguen dos o tres palabras concretas, como un nombre de proyecto y un objeto. Mejor «girasol cuaderno» que «aquel día después de clases». Un párrafo sin título también sirve. No se leen imágenes, notas de voz, PDF ni el formato antiguo .doc.

```bash
python3 -B tools/recuerdos/cruzar.py \
  --desde 2022-03-01 --hasta 2022-07-31 \
  --nota ../archivo-privado/historias.docx --nota ../archivo-privado/dav.md \
  --salida ../archivo-privado/cruces-1.csv \
  ../archivo-privado/grupo-a.txt ../archivo-privado/grupo-b.txt
```

- `D2 P7` refiere al séptimo párrafo o línea del segundo documento. `C1 L320-331` localiza el pasaje en el primer chat. No reordenen los archivos hasta terminar de revisar.
- **Fecha indicada** conserva el día dentro del semestre aunque nadie haya escrito. Se muestran los rangos completos de ese día. Una fecha del documento fuera del intervalo se omite.
- **Por revisar** propone hasta dos días distintos por nota sin fecha. Cuenta palabras distintas de cinco letras o más, sin acentos, omitiendo algunos términos comunes. Exige al menos dos en una ventana de hasta 20 líneas del mismo chat y día. Los dos términos pueden estar en mensajes distintos. Una coincidencia tampoco confirma quién estaba ahí.
- **Sin pista** conserva el número de la nota para el taller. Los apodos cortos, audios, sinónimos y chistes con faltas de ortografía se pueden perder. No inventen diálogos para tapar esos huecos.
- Las parejas pueden aportar notas acordadas sin compartir la conversación privada. Los dos grupos bastan para empezar. No hay envío a servicios ni importación automática al juego.

**Ensayo reproducible.** `python3 -B tools/recuerdos/test_seleccionar.py` verifica ambos comandos con material sintético. En un ensayo adicional de volumen con 150 días y dos TXT de 150 000 mensajes cada uno, se recuperó una pista sembrada en C2 L43830, una fecha explícita y una nota sin pista. Eso prueba el recorrido técnico. Para medir utilidad real, prueben con veinte recuerdos reservados de un semestre. Comparen las doce sugerencias sin fechas marcadas contra los doce días de mayor volumen y anoten cuántos episodios distintos rescatan, cuáles faltan y cuánto tardaron en revisarlos.

### Del recuerdo a la escena

Para cada finalista, escriban el lugar, qué quería cada persona, qué sabía solo una de ellas y qué decisión se puede jugar. Ensayen con alguien ajeno al grupo. Si necesita que se le explique el chiste, cambien la acción o la pista. Si una versión incomoda, retiren la ficha y su adaptación. Conserven fuera de Git quién aprobó cada versión y sus derivados.

En la ficción de prueba `foto`, un cuaderno, un bus y un malentendido se reparten entre los cuatro. El jugador reúne las voces en la banca, deduce dónde buscar el remate y decide cómo guardar el reflejo. La versión depurada se escribe en [foto.tres](content/memories/foto.tres) y el remate en [recuerdos.dialogue](content/dialogue/recuerdos.dialogue). El álbum obtiene la ilustración de los sprites del juego. Nunca necesita los TXT, ni el índice, ni una foto real.

## Ficha para el documento privado de recuerdos

Copien una por evento. Al inicio usen A, B, C y D. La relación entre letras y personas se queda fuera de Git. Guarden solo las referencias necesarias y acuerden cuándo borrar los archivos de trabajo.

| Campo | Qué anotar |
|---|---|
| ID, periodo, lugar | S2-04, semana aproximada, curso, lugar y objeto característico. |
| Antes y después | Qué hacíamos antes y qué cambió la siguiente vez. |
| Cuatro miradas | De A, B, C y D, qué quería, qué sabía y qué no vio. «No estaba» es válido. |
| Evidencia | Hecho documentado, recuerdo, versión incompatible, duda o invención. Anotar fuente y confianza por detalle. |
| Gesto o frase | Paráfrasis breve de lo que reconocen como propio. Evitar citas y datos de terceros. |
| Decisión | Dos cosas valiosas que no alcanzaba el tiempo para hacer juntas. |
| Consecuencia | Qué verá, oirá o podrá hacer el jugador más tarde. |
| Permisos | Omitir, ficción compuesta, solo para el grupo o apta para publicación. Fecha de revisión y personas que deben aprobar. |

**De la ficha al juego.** Una ficha aprobada se convierte en un archivo de `content/memories/`, sin programar. El lugar y el objeto van en **Dónde y cuándo**, las cuatro miradas en **Cuatro voces** y la consecuencia en **Recompensa**. El README explica [cómo llenarlo](README.md#un-recuerdo-nuevo). «La carrera de barquitos» y «El campo del medio» son otros dos ejemplos inventados, para copiar su forma y sustituirlos.

**Límites editoriales.** Un permiso para leer un chat no implica que quieran publicarlo o mandarlo a un servicio externo. Solo con acuerdo de las personas involucradas se comparte una ficha depurada. Eviten teléfonos, nombres de terceros, detalles íntimos, problemas de salud y acusaciones reconocibles. Cambiar un nombre puede ser insuficiente si el curso, fecha y anécdota identifican a alguien. Ante un veto, se retira la escena y sus derivados. Mantengan los textos crudos, índices, resúmenes íntimos y permisos fuera de Git, de Godot y del paquete de Steam.

## Qué se gana un capítulo

Cada uno califica de 0 a 2 estas cuatro preguntas. Usen la mediana de cada pregunta y calculen **3 × cambio en la amistad + 3 × decisión jugable + 2 × detalle propio + 2 × claridad para alguien de afuera**. Máximo 20. El puntaje ordena la conversación. Una escena con cero en decisión puede ser un gran diálogo de pasillo. El permiso se evalúa antes y por separado.

| Ejemplo inventado | Cambio | Decisión | Propio | Claridad | Uso |
|---|---:|---:|---:|---:|---|
| Un amigo vuelve a la parada por otro y pierde su campo | 2 | 2 | 2 | 2 | 20 · escena central |
| Compilaron hasta el amanecer por un error de una línea | 1 | 1 | 2 | 2 | 14 · obstáculo de la misma escena |
| Una frase graciosa del curso repetida cientos de veces | 0 | 0 | 2 | 1 | 6 · detalle opcional que reaparece |

Para toda la carrera, prueben con **seis acontecimientos centrales**. Usen los semestres como índice del archivo. Puede haber dos acontecimientos en un semestre y un salto de un año. Dibujen una matriz de seis filas por cuatro protagonistas. En cada fila marquen quién inicia, quién conoce algo que los demás ignoran y quién carga con la consecuencia. Si uno solo resuelve todo o siempre es el chiste, cambien la perspectiva. Revisen las seis parejas sin imponer una misión por pareja. Alternen presión académica, días tranquilos y momentos absurdos.

## Ejemplo de adaptación para La última hoja

Imaginemos que dos personas recuerdan una entrega, una recuerda la espera en la parada y otra solo recuerda el bulto que ocupaba un asiento. En una misma tarde ficticia, la entrega pone presión, el asiento crea una promesa y el bulto se convierte en el remate. El jugador puede sacar 100 y aun así dejar plantado a alguien. Si decide reparar la amistad, al volver al laboratorio encuentra otra respuesta. Si espera, puede ver a los cuatro reunidos al bajarse. Es la decisión la que hace comprensible el chiste a quien nunca estuvo en la ECCI.

Para personalizar el primer episodio sin reescribirlo, prueben a sustituir **tres detalles aprobados**. El fallo de la tarea, la razón por la que alguien tuvo que quedarse y el chiste que vuelve en la pizarra. Ajusten los casos de prueba si cambia el problema. Conserven el recorrido y comparen ambas versiones.

## Para qué usar un modelo

Al inicio conviene que un modelo proponga montajes a partir de fichas depuradas y autorizadas. No hay que entrenarlo con todas las conversaciones. Este es un prompt para una ficha aprobada para ese uso.

> Actuá como guionista de un RPG universitario costarricense. Trabajá únicamente con las fichas incluidas. Devolvé dos escenas alternativas de máximo 250 palabras, una desde quien esperaba y otra desde quien llegó tarde. En cada una identificá la pregunta dramática, el objetivo de cada amigo presente, la información que cambia al controlar a otro, dos acciones posibles y una consecuencia que pueda observarse en el campus. Usá como máximo dos salas y una mecánica existente. Señalá por separado los IDs de origen, los detalles inventados y los desacuerdos. No atribuyás motivos desconocidos ni copies conversaciones. Si algo solo funciona para quienes estuvieron ahí, proponé cómo mostrarlo con una acción. Si falta permiso para un detalle, excluilo.

El siguiente paso técnico, solo si el índice encuentra buenos candidatos, sería etiquetar unas 20 ventanas del semestre entre los cuatro. Reservar algunas como prueba sin ajustar reglas con ellas. Comparar el índice automático sin fechas marcadas con una lista basada solo en volumen. Medir cuántos recuerdos conocidos recupera entre doce fechas, cuántas historias nuevas eligen conservar, cuántas repiten el mismo evento y cuánto tarda revisarlas. Medir aparte los recuerdos sin conversación. Si falla, revisar apodos de proyectos, agrupación entre días y búsquedas por temas antes de sumar tecnología.

## Qué entra al juego

En Git solo entra la versión de ficción aprobada. [Recuerdos](content/memories), [mensajes y pistas](content/last_sheet_text.gd), [conversaciones](content/dialogue/ultima_hoja.dialogue), [reglas del episodio](game/state/last_sheet.gd) y [pruebas](tools/checks/check_episode.gd) son puntos de entrada distintos. La herramienta de archivo nunca se ejecuta durante una partida.

Prueben el episodio con una persona del grupo y otra ajena a la U. A la primera pregúntenle qué detalle sintió propio y qué le incomodó. A la segunda, qué quería cada personaje, qué decidió y qué cambió. Si recuerda la nota pero no a quién dejó esperando, toca revisar la escena.
