import { Bricks } from '../../game/arcade/bricks.ts';
import { Snake } from '../../game/arcade/snake.ts';
import type { Progress, RecordId } from '../../game/progress.ts';
import { type Brush, centered, disc, fill, panel, text } from '../pixel/art.ts';
import { HEIGHT, type PixelStage, pixelScreen, WIDTH } from '../pixel/stage.ts';
import type { Screen } from '../screen.ts';

/** Vidrio de la tele, en píxeles de la pantalla. */
const GLASS = { x: 58, y: 28, w: 240, h: 152 };
const FIELD = { x: GLASS.x + 8, y: GLASS.y + 22 };
const CELL = 8;
const BRICK_COLORS = ['#d8483e', '#e9a24a', '#ffd866', '#59b36a', '#54c4d8'];

type Channel = 'menu' | RecordId;

export function createArcade(progress: Progress): Screen {
  let channel: Channel = 'menu';
  let snake = new Snake();
  let bricks = new Bricks();
  let elapsed = 0;
  let noise = 0.4;
  let time = 0;
  let isRecord = false;

  const tune = (next: Channel) => {
    channel = next;
    snake = new Snake();
    bricks = new Bricks();
    elapsed = 0;
    noise = 0.3;
    isRecord = false;
  };

  const drawMenu = (stage: PixelStage) => {
    const { c } = stage;
    centered(c, 'ECCI-TRON 64', 178, 44, '#ffd866');
    centered(c, 'Elige un cartucho', 178, 60, '#8fd6e2');
    stage.button('Culebrita', 98, 82, 160, 22, () => tune('snake'));
    stage.button('Rompebloques', 98, 112, 160, 22, () => tune('bricks'), '#3d5f96');
    const { snake: longest = 0, bricks: best = 0 } = progress.state.records;
    centered(c, `Récords ${longest} y ${best}`, 178, 150, '#a9b4c2');
    if (time % 1 < 0.6) centered(c, 'Inserta café', 178, 166, '#e9a24a');
  };

  const drawEnd = (stage: PixelStage, points: number) => {
    stage.cover();
    centered(stage.c, 'Fin del juego', 178, 66, '#ffd866');
    centered(stage.c, isRecord ? `${points}: nuevo récord` : `Puntos: ${points}`, 178, 82);
    const current = channel;
    stage.button('Otra vez', 98, 102, 160, 20, () => tune(current));
    stage.button('Cambiar juego', 98, 128, 160, 20, () => tune('menu'), '#3d5f96');
    stage.primary = 'Otra vez';
  };

  const playSnake = (stage: PixelStage, dt: number) => {
    const { c } = stage;
    fill(c, '#12261c', FIELD.x, FIELD.y, Snake.COLUMNS * CELL, Snake.ROWS * CELL);
    text(c, `Largo ${snake.body.length}`, FIELD.x, GLASS.y + 8, '#8fe0a0');
    if (!snake.over) {
      for (const [x, y] of stage.controls().taps) snake.turn(x, y);
      elapsed += dt;
      while (elapsed > snake.pace && !snake.over) {
        elapsed -= snake.pace;
        snake.step();
      }
      if (snake.over) isRecord = progress.score('snake', snake.score);
    }
    const cell = (color: string, x: number, y: number, inset: number) =>
      fill(c, color, FIELD.x + x * CELL + inset, FIELD.y + y * CELL + inset, CELL - inset * 2, CELL - inset * 2);
    cell('#d8483e', snake.food.x, snake.food.y, 1);
    fill(c, '#59b36a', FIELD.x + snake.food.x * CELL + 4, FIELD.y + snake.food.y * CELL, 2, 2);
    snake.body.forEach(({ x, y }, i) => cell(i === 0 ? '#c8f7a0' : i % 2 ? '#59b36a' : '#4a9c5a', x, y, i === 0 ? 0 : 0.5));
    if (snake.over) drawEnd(stage, snake.score);
  };

  const playBricks = (stage: PixelStage, dt: number) => {
    const { c } = stage;
    fill(c, '#131a30', FIELD.x, FIELD.y, Bricks.WIDTH, Bricks.HEIGHT);
    text(c, `${bricks.score}`, FIELD.x, GLASS.y + 8, '#ffd866');
    text(c, `Nivel ${bricks.level}`, FIELD.x + 80, GLASS.y + 8, '#8fd6e2');
    for (let i = 0; i < bricks.lives; i++) disc(c, '#f6f1e2', FIELD.x + 216 - i * 10, GLASS.y + 11, 3);
    if (!bricks.over) {
      const { x, pointer } = stage.controls();
      stage.hotspot('Lanzar', FIELD.x, FIELD.y, Bricks.WIDTH, Bricks.HEIGHT, () => bricks.serve());
      stage.primary = 'Lanzar';
      bricks.update(dt, x, pointer && pointer.x - FIELD.x);
      if (bricks.over) isRecord = progress.score('bricks', bricks.score);
    }
    const { width, height, top } = Bricks.BRICK;
    for (const { column, row } of bricks.bricks) {
      const [left, right] = [Math.round(column * width), Math.round((column + 1) * width)];
      fill(c, BRICK_COLORS[row]!, FIELD.x + left, FIELD.y + top + row * height, right - left - 1, height - 1);
      fill(c, '#ffffff40', FIELD.x + left, FIELD.y + top + row * height, right - left - 1, 1);
    }
    fill(c, '#f6f1e2', FIELD.x + bricks.paddle - Bricks.PADDLE.width / 2, FIELD.y + Bricks.PADDLE.y, Bricks.PADDLE.width, 4);
    if (bricks.ball.y < Bricks.HEIGHT) fill(c, '#ffd866', FIELD.x + bricks.ball.x - 2, FIELD.y + bricks.ball.y - 2, 4, 4);
    if (!bricks.served && !bricks.over) centered(c, 'Espacio: lanzar', 178, 128, '#f6f1e2');
    if (bricks.over) drawEnd(stage, bricks.score);
  };

  return pixelScreen('Consola retro', (stage, dt) => {
    const { c } = stage;
    time += dt;
    noise = Math.max(noise - dt, 0);
    drawSet(c);
    if (channel === 'menu') drawMenu(stage);
    else if (channel === 'snake') playSnake(stage, dt);
    else playBricks(stage, dt);
    drawGlass(c, noise, time);
    if (channel !== 'menu') stage.button('Menú', 312, 128, 52, 18, () => tune('menu'), '#5a4a3a');
  });
}

/** El mueble, la tele y la consola, con el vidrio todavía apagado. */
function drawSet(c: Brush): void {
  fill(c, '#3a4a5e', 0, 0, WIDTH, HEIGHT);
  for (let x = 0; x < WIDTH; x += 24) fill(c, '#34435a', x, 0, 12, HEIGHT);
  fill(c, '#5b3a22', 0, 196, WIDTH, HEIGHT - 196);
  fill(c, '#7d5030', 0, 196, WIDTH, 3);
  panel(c, 36, 10, 338, 188, '#7a4a2c');
  for (let y = 16; y < 194; y += 9) fill(c, '#6b4026', 38, y, 334, 2);
  panel(c, 46, 18, 264, 172, '#2a2f38', true);
  fill(c, '#0b1a1c', GLASS.x, GLASS.y, GLASS.w, GLASS.h);
  for (const [i, y] of [42, 78].entries()) {
    disc(c, '#0d1119', 338, y, 13);
    disc(c, '#c9b98c', 338, y, 11);
    fill(c, '#5a4a3a', 337, y - 9 + i * 3, 3, 9);
  }
  for (let y = 154; y < 188; y += 5) fill(c, '#1d2230', 318, y, 40, 2);
}

/** Líneas de barrido, brillo y nieve del cambio de canal. */
function drawGlass(c: Brush, noise: number, time: number): void {
  for (let y = GLASS.y; y < GLASS.y + GLASS.h; y += 2) fill(c, '#00000030', GLASS.x, y, GLASS.w, 1);
  fill(c, '#ffffff0a', GLASS.x, GLASS.y + ((time * 40) % (GLASS.h - 14)), GLASS.w, 14);
  if (noise > 0) {
    for (let i = 0; i < 900; i++) {
      const shade = Math.random() < 0.5 ? '#dfe6ea' : '#20262e';
      fill(c, shade, GLASS.x + Math.random() * (GLASS.w - 4), GLASS.y + Math.random() * (GLASS.h - 2), 4, 2);
    }
  }
  for (const [dx, dy] of [[0, 0], [GLASS.w - 4, 0], [0, GLASS.h - 4], [GLASS.w - 4, GLASS.h - 4]] as const) fill(c, '#2a2f38', GLASS.x + dx, GLASS.y + dy, 4, 4);
}
