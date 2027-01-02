# Mapa canónico

La ruta a pie de El Pretil a la ECCI: cómo es en la UCR y cómo está en el juego. Empezá por acá antes de construir o cambiar una zona exterior. Si el juego y este documento dejan de coincidir, corregilos en el mismo cambio.

![Mapa ilustrado de la ruta, con nueve paradas](docs/mapa/mapa.png)

| # | Parada | Escena y sala | Altura en el juego | Altura en el campus |
| --- | --- | --- | ---: | ---: |
| 1 | [El Pretil](#1--el-pretil) | [pretil](scenes/floors/pretil.tscn), `plaza` | 0 | 0 |
| 2 | [Gradas y niños](#2--gradas-y-niños) | [gradas](scenes/floors/gradas.tscn), `alto` y `plaza` | 0 a −2,4 | −1,0 |
| 3 | [Plaza 24 de Abril](#3--plaza-24-de-abril) | [gradas](scenes/floors/gradas.tscn), `plaza` y `bajo` | −2,4 a −4,6 | −2,3 |
| 4 | [Aulas](#4--aulas) | [aulas](scenes/floors/aulas.tscn), `aulas` | −4,6 | −2,7 |
| 5 | [Pasadizo de Mate](#5--pasadizo-de-mate) | [aulas](scenes/floors/aulas.tscn), `mate` | −5,2 | −0,5 |
| 6 | [Económicas](#6--económicas) | [quebrada](scenes/floors/quebrada.tscn), `salida` y `economicas` | −5,2 | −3,5 |
| 7 | [Puente amarillo](#7--puente-amarillo) | [quebrada](scenes/floors/quebrada.tscn), `bosque` y `ribera` | −8,8 | −7,2 |
| 8 | [Anexo de la ECCI](#8--anexo-de-la-ecci) | [quebrada](scenes/floors/quebrada.tscn), `acera` | −6,4 | −6,6 |
| 9 | [ECCI](#9--ecci) | [campus](scenes/floors/campus.tscn), `front` | −6,4 | −4,5 |

Las alturas son metros respecto a El Pretil. Las del campus salen de dos modelos satelitales con un dato cada 30 metros, que entre ellos difieren hasta casi 4. Sirven para saber qué sube y qué baja, no para medir una grada.

![Perfil de la ruta: el juego baja casi lo mismo que el campus real](docs/mapa/perfil.svg)

La caminata real mide unos 480 metros. La del juego, cerca de 220: se acortaron los trechos entre edificios, no los desniveles.

## Hacia dónde mira cada escena

La cámara siempre mira hacia −Z. Cada escena acomoda el campus para que lo más reconocible quede al fondo, así que el norte cambia de lugar.

| Escena | Al fondo | A la derecha | Salidas |
| --- | --- | --- | --- |
| pretil | Norte | Este | `sendero` a la derecha, hacia las gradas; `bus` en la parada |
| gradas | Sur | Oeste | `pretil` arriba a la izquierda; `aulas` abajo a la derecha |
| aulas | Sur | Oeste | `gradas` a la izquierda; `mate` al fondo del pasadizo |
| quebrada | Norte | Este | `mate` abajo; `ecci` arriba a la derecha |
| campus | Norte | Este | `sendero` a la izquierda; `bus` en la parada |

El norte cambia entre El Pretil y las gradas, y de nuevo dentro del pasadizo de Mate. Ahí el giro no se nota: se entra caminando hacia el fondo de la pantalla y se sale igual.

## Las nueve paradas

Las fotos que no son de Wikimedia son momentos de dos recorridos en video; el enlace abre en el segundo exacto. Los colores son los que usa cada maqueta.

### 1 · El Pretil

![El Pretil en el juego](docs/mapa/1_pretil.jpg)

- **Se reconoce por** el Girasol sobre el vestíbulo de mosaico verde, la marquesina verde, la fuente del cisne y las bandas de celosía de la Carlos Monge.
- **Colores** en [plaza_model.gd](render/plaza_model.gd): torre `33503f`, malva `93706b`, losa `a39c8c`, marquesina `3f7a35`, bronce `27312f`, pátina `4f6c61`.
- **Plantas:** roble de sabana, jacaranda, cortez y pinos.
- **En el juego:** el Girasol, la biblioteca y la fuente están más juntos que en la realidad. Faltan el monumento a Rodrigo Facio, el piso de piedrilla y la araucaria. El bus directo a la ECCI es inventado.
- **Fotos:** [Girasol](https://commons.wikimedia.org/wiki/File:UCR_Generales.jpg), [Girasol y vestíbulo, 16:50](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1010s), [fuente, 18:12](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1092s), [detalle de la fuente](https://commons.wikimedia.org/wiki/File:Estudiantes_Universidad_de_Costa_Rica_(fuente).jpg), [Carlos Monge](https://commons.wikimedia.org/wiki/File:Biblioteca-Carlos-Monge-UCR.JPG), [monumento](https://commons.wikimedia.org/wiki/File:UCR_Rodrigo_Facio.jpg), [roble en flor, 18:20](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1100s), [araucaria, 17:25](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1045s), [bus interno](https://commons.wikimedia.org/wiki/File:Autob%C3%BAs_interno_de_la_Universidad_de_Costa_Rica_(UCR).jpg).

### 2 · Gradas y niños

![Gradas y niños en el juego](docs/mapa/2_gradas.jpg)

- **Se reconoce por** las gradas en abanico con baranda de tubo, el muro de concreto y los niños de bronce que juegan en él. Detrás quedan los corredores abiertos de Generales, con sus calados rojos.
- **Colores** en [gradas_model.gd](render/gradas_model.gd): malva `7f5c58`, calado `d94a28`, lila `a79bab`, azul `5d7f9b`, bronce `46392b`, losa `a39c8c`.
- **Plantas:** aves del paraíso junto a la biblioteca, árbol de copa redonda a la par del muro.
- **En el juego:** el abanico quedó simétrico para que se lea de frente. Generales va a la izquierda y la Carlos Monge a la derecha.
- **Fotos:** [niños y Generales, 1:20](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=80s), [niños, 19:01](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1141s), [gradas curvas, 19:17](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1157s), [desde abajo, 18:56](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1136s), [Carlos Monge, 1:36](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=96s).

### 3 · Plaza 24 de Abril

![Plaza 24 de Abril en el juego](docs/mapa/3_plaza.jpg)

- **Se reconoce por** el adoquín con hojas secas, las bancas de concreto en fila, el busto en pedestal blanco, el poste azul de emergencia y los árboles que se abren desde abajo.
- **Colores:** los de las gradas. El adoquín es la baldosa `brick` de [campus_tiles.gd](render/campus_tiles.gd).
- **Plantas:** cañas de indio alrededor del busto, robles de sabana, pinos.
- **En el juego:** «Juan y María» está junto al camino de abajo. Faltan «Cromoescultura II» y «El avance de la civilización».
- **Fotos:** [adoquín y bancas, 19:49](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1189s), [bancas frente a Aulas, 2:08](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=128s), [busto, 2:10](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=130s), [poste azul, 19:25](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1165s), [plaza desde abajo, 1:53](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=113s).

### 4 · Aulas

![Aulas en el juego](docs/mapa/4_aulas.jpg)

- **Se reconoce por** las columnas grises con anillos, las cajas de lámina celestes y amarillas del último piso, la rampa entre muros bajos y el jardín de monsteras.
- **Colores** en [aulas_model.gd](render/aulas_model.gd): gris `8a94a0`, blanco `c9ced2`, celeste `8fb4cf`, amarillo `eaa718`.
- **Plantas:** monstera al pie del edificio, roble de sabana, cortez.
- **En el juego:** los cuatro pisos están comprimidos, porque la cámara solo muestra los primeros cinco metros. La fachada va al fondo, aunque según los puntos cardinales debería quedar detrás de la cámara.
- **Fotos:** [fachada, 2:03](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=123s), [rampa, 19:38](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1178s), [balcón amarillo, 20:01](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1201s), [monsteras, 19:32](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1172s), [costado oeste, 2:13](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=133s).

### 5 · Pasadizo de Mate

![Pasadizo de Mate en el juego](docs/mapa/5_mate.jpg)

- **Se reconoce por** el pasillo techado entre el edificio blanco de bandas azules y el auditorio, el pasamanos amarillo y los pinos.
- **Colores** en [aulas_model.gd](render/aulas_model.gd): blanco `c9ced2`, banda azul `3f72ad`.
- **Plantas:** pinos altos, palmas y cañas de indio junto al camino de tablones.
- **En el juego:** cruzar el pasadizo cambia de escena. De la cubierta solo se dibujan los arcos, para que no tape al personaje.
- **Fotos:** [pasadizo, 2:19](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=139s), [Mate entre pinos, 2:29](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=149s), [auditorio, 20:11](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1211s), [tablones, 20:15](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1215s).

### 6 · Económicas

![Económicas en el juego](docs/mapa/6_economicas.jpg)

- **Se reconoce por** el alero azul, las franjas amarillas, la escalera exterior, los faroles de globo y la palma de la entrada.
- **Colores** en [quebrada_model.gd](render/quebrada_model.gd): concreto `9d978a`, amarillo `e0a81f`, azul `243f86`, alero `3d6d9c`.
- **Plantas:** palma, tradescantia, cañas de indio. Al bajar empiezan los pinos y los eucaliptos.
- **En el juego:** solo está el costado que da a la zona verde. Faltan el parqueo y el mural de hojas de la entrada.
- **Fotos:** [entrada, 2:45](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=165s), [escalera, 20:32](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1232s), [costado amarillo, 20:38](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1238s), [jardinera, 20:27](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=1227s), [desde el parqueo](https://commons.wikimedia.org/wiki/File:Facultad_de_Ciencias_Econ%C3%B3micas,_Universidad_de_Costa_Rica.jpg).

### 7 · Puente amarillo

![Puente amarillo en el juego](docs/mapa/7_puente.jpg)

- **Se reconoce por** el amarillo de las barandas contra el verde, los eucaliptos de tronco blanco, el bambú y las hojas secas.
- **Colores** en [quebrada_model.gd](render/quebrada_model.gd): amarillo `e0a81f`. El resto lo ponen las plantas y el perfil [quebrada](content/looks/quebrada.tres).
- **Plantas:** pino, eucalipto, bambú, guarumo, rabo de mico; abajo, monstera, platanillo, helecho, cañas de indio.
- **En el juego:** es la zona más adaptada. Lo que los videos muestran es una acera junto a la vía, con baranda gris, pasamanos amarillo y franja táctil. En el juego es un puente pequeño y todo amarillo, metido en el bosque. La acera real aparece al llegar al Anexo.
- **Fotos:** [paso con barandas, 0:57](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=57s), [paso y Anexo, 4:04](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=244s), [eucaliptos, 1:05](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=65s), [baranda de la vía, 0:31](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=31s), [bosque, 4:11](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=251s), [sotobosque](https://commons.wikimedia.org/wiki/File:Jard%C3%ADn_Bot%C3%A1nico_Jos%C3%A9_Mar%C3%ADa_Orozco.jpg).

### 8 · Anexo de la ECCI

![Anexo de la ECCI en el juego](docs/mapa/8_anexo.jpg)

- **Se reconoce por** las dos torres de concreto claro, las persianas blancas de lámina, el techo inclinado y la planta baja de vidrio.
- **Colores** en [quebrada_model.gd](render/quebrada_model.gd): concreto `c2b9a6`, persianas `dfe1dd`.
- **Plantas:** pinos y eucaliptos grandes en el talud de enfrente.
- **En el juego:** es solo la fachada. Faltan la calle y la ciclovía celeste.
- **Fotos:** [dos torres, 0:59](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=59s), [persianas, 1:15](https://www.youtube.com/watch?v=NNQ4NpxwF3g&t=75s), [Anexo e Informática, 4:21](https://www.youtube.com/watch?v=OIYbpvfgsFU&t=261s).

### 9 · ECCI

![ECCI en el juego](docs/mapa/9_ecci.jpg)

- **Se reconoce por:** falta una foto de la entrada. La fachada de ladrillo, vidrio verde y letras encendidas es una interpretación.
- **Colores** en [campus_model.gd](render/campus_model.gd): crema `e1c9a0`, jade `1b514f`, tinta `162e38`, bronce `d2904a`.
- **Plantas:** roble de sabana y pinos; en las jardineras, monstera, tiquisque, platanillo y aves del paraíso.
- **En el juego:** del Anexo se llega directo. El camino real pasa entre el Centro de Informática y Geología, que se omitieron a propósito.

## Obras de arte público

Las figuras del juego son modelos propios, pero recuerdan obras con autoría. La ley costarricense de derechos de autor permite reproducir obras en la vía pública «sin fines comerciales», así que **antes de vender el juego hay que pedir permiso** por las cuatro primeras o sustituirlas. Esto es una alerta, no un criterio legal.

| Obra | Autoría | En el juego |
| --- | --- | --- |
| Mural Conmemorativo del 50 Aniversario de Estudios Generales, «el Girasol» (2007) | Dirección artística de Eduardo Torijano Chacón | El Pretil |
| «Despertar» (2014) | Juan Luis Rodríguez Sibaja | Muro detrás de la fuente |
| «Juan y María» (1992) | Leda Astorga | Camino de abajo de la plaza |
| «Jardín Escultórico» (2007) | Karyna Calderón, Giselle Fonseca, Rashid Jaén, Gabriela Monge, Jonathan Torres y Claudio Vidor | Los niños de bronce. Por lugar y fecha debería ser esta obra; falta leer la placa |
| Fuente «Cupido y el cisne» (1868) | Hecha en Inglaterra | El Pretil. Por su antigüedad no preocupa |

## Plantas

Las especies se eligen por nombre en cada macizo (`Thicket`) y los árboles son escenas `tree_*`. Estas se confirmaron en el campus con observaciones de iNaturalist o en los videos: roble de sabana (*Tabebuia rosea*), jacaranda, guarumo (*Cecropia*), bambú (*Bambusa vulgaris*), pino (*Pinus oocarpa*), araucaria, eucalipto, monstera (*Monstera deliciosa*), ave del paraíso (*Strelitzia reginae*), platanillo (*Heliconia*), pavoncillo (*Megaskepasma*), caña de indio (*Cordyline fruticosa*) y tradescantia (*Tradescantia pallida*).

La floración fuerte es entre febrero y marzo. Eucaliptos y coníferas son introducidos, y el plan forestal de la universidad ha intervenido sobre todo eucaliptos: en un capítulo de otro año la sombra puede ser distinta.

## Fotos que faltan

Vale más una foto de ustedes que otra hora buscando en internet. Guardalas en `referencias/`, en la carpeta de su zona.

- La entrada de la ECCI, de frente y completa.
- El puente amarillo desde cada extremo, y el cauce visto desde arriba.
- La placa de los niños de bronce y la del busto de la plaza.
- El interior del pasadizo de Mate y su salida hacia Económicas.
- La puerta del Anexo.
- «Cromoescultura II».

`referencias/` está en `.gitignore`: tiene cuadros de los videos y el mapa ilustrado del Semanario, que no podemos publicar. Su `LEEME.md` dice de dónde salió cada imagen.

## Para agregar una zona

1. Marcá la parada en la tabla de arriba y juntá de tres a seis fotos. Anotá qué la hace reconocible, cuatro o cinco colores y las plantas.
2. Creá el piso en `scenes/floors/`. Las salas son planas; lo que sube o baja va con `Terrace`, `Steps`, `Creek` y `Room.sloped`. Los senderos son `Trail` y los macizos, `Thicket`.
3. Elegí un perfil de `content/looks/` en la propiedad `look` del piso, o duplicá uno y afinalo con F2.
4. Uní el piso con un `Portal` en cada lado. El taller y el validador lo encuentran solos.
5. Corré el validador y agregá una captura a [tools/plaza.json](tools/plaza.json).

El [README](README.md) explica cada nodo. Para volver a dibujar el mapa, el perfil o las capturas, los guiones están en `referencias/mapa_fuente/`, con sus datos.

## Fuentes

- Plano: © colaboradores de [OpenStreetMap](https://www.openstreetmap.org/copyright), ODbL. Relieve: SRTM (NASA) y ASTER GDEM (METI y NASA), consultados en [Open Topo Data](https://www.opentopodata.org/).
- [Mapa oficial de la sede central](https://www.ucr.ac.cr/mapas/sede-central/) y [plano de la Finca 1](https://www.ucr.ac.cr/medios/documentos/2025/mapa_puntos-ubicacion_25_digital-67a66e0aeb093.pdf#page=2).
- Videos: [Tour por la UCR](https://www.youtube.com/watch?v=NNQ4NpxwF3g), de Andres M0622 (2021), y [Parte 1-Tour por el Campus de la UCR Rodrigo Facio](https://www.youtube.com/watch?v=OIYbpvfgsFU), de Señor Twin (2022).
- Edificios, vestíbulos y árboles: Museo de la UCR, [Radiografía del patrimonio](https://museo.ucr.ac.cr/rpaucr.pdf) (2021).
- Obras: Grettel Andrade, [Arte público en la Universidad de Costa Rica](https://dialnet.unirioja.es/descarga/articulo/8771336.pdf) (2015); [El Girasol Cósmico](https://dialnet.unirioja.es/descarga/articulo/8810660.pdf); [El mural Despertar](https://dialnet.unirioja.es/descarga/articulo/8771335.pdf); [catálogo de la colección](https://museo.ucr.ac.cr/ccucr.pdf), para la fuente.
- Reproducción de obras: [resumen de la Ley 6683, artículo 71](https://commons.wikimedia.org/wiki/Commons:Copyright_rules_by_territory/Costa_Rica). Falta revisar el texto oficial.
- Árboles: [plan de manejo forestal](https://semanariouniversidad.com/universitarias/ucr-ejecuta-plan-de-manejo-forestal-para-mejorar-seguridad-y-paisaje-del-campus/) y [floración de marzo](https://semanariouniversidad.com/cultura/el-san-jose-primaveral-de-marzo/).
