# ECCI RPG

Juego de rol para navegador ambientado en la Escuela de Ciencias de la Computación e Informática (ECCI) de la UCR. Mezcla personajes en pixel art con escenarios 3D hechos con Three.js.

## Qué se puede hacer

- Recorrer los dos pisos de la ECCI, el campus y la calle de comidas, con sus locales.
- Resolver tareas de C en las computadoras, imprimirlas y entregárselas a la profesora.
- Armar circuitos, dibujar en las pizarras y jugar ping pong, futbolín o la consola retro.
- Viajar en el bus interno y cruzar la calle con cuidado: los carros atropellan.
- Pelear en combates 2.5D con habilidades propias de cada personaje.
- Cambiar entre la cámara desde arriba y la primera persona, y entre gráficos clásicos y realistas.

## Cómo ejecutarlo

Requiere [Node.js](https://nodejs.org/) 22.18 o posterior.

```bash
git clone https://github.com/BrandonTrigueros/rpg_test_2.git
cd rpg_test_2
npm install
npm run dev
```

Luego abre http://localhost:5173/.

## Controles

| Tecla | Acción |
| --- | --- |
| `WASD` | Moverse |
| `E` | Interactuar |
| `I` | Mochila |
| `Esc` | Opciones: personaje, cámara, gráficos y partida nueva |
| Ratón o `←` `→` | Mirar, en primera persona |
| `F2` | Editor de mapas, solo con `npm run dev` |

Los controles de cada pelea aparecen en pantalla.

## Comandos

| Comando | Para qué sirve |
| --- | --- |
| `npm run dev` | Servidor de desarrollo, con el editor de mapas |
| `npm run check` | Revisa los tipos, los mapas, el tráfico, las peleas, las tareas y los circuitos |
| `npm run build` | Ejecuta la revisión y genera la versión para publicar en `dist/` |
| `npm run preview` | Abre la versión de `dist/` |
| `npm run models` | Actualiza las medidas de los modelos tras cambiar los GLB |

Para publicarlo, sube `dist/` a un sitio estático que lo sirva desde la raíz del dominio, como Netlify.

## Estructura

```text
assets/        Modelos, sprites, suelos, letreros y texturas
scripts/       Generación de recursos y validación
src/maps/      Mapas en JSON; el editor los reescribe al guardar
src/world/     Convierte los mapas en salas, muros y colisiones
src/game/      Reglas del juego, sin dibujo
src/render/    Escena de Three.js, cámaras y luces
src/render/realism/  Capa opcional de gráficos realistas
src/ui/        Menús, diálogos, minijuegos y pantallas
src/editor/    Editor de mapas
```

La partida se guarda en el navegador de cada jugador.

## Créditos

- Texturas realistas: [Poly Haven](https://polyhaven.com/), con licencia CC0.
- Tipografías: Press Start 2P y VT323, instaladas desde Fontsource.
- Intérprete de C: [JSCPP](https://github.com/felixhao28/JSCPP).

Proyecto estudiantil sin fines comerciales y sin relación oficial con la UCR ni con los negocios que aparecen. Las marcas pertenecen a sus dueños.
