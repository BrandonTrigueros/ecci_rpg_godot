import { PingPong } from '../../game/arcade/pingpong.ts';
import { type Brush, centered, disc, fill, panel, text } from '../pixel/art.ts';
import { HEIGHT, pixelScreen, WIDTH } from '../pixel/stage.ts';
import type { Screen } from '../screen.ts';

const CENTER = 192;
const NEAR = { y: 180, half: 140 };
const FAR = { y: 84, half: 76 };

/** Proyecta un punto de la mesa: más lejos, más pequeño y más arriba. */
function project(x: number, depth: number, height = 0): { x: number; y: number; scale: number } {
  const scale = 1 / (1 + depth * (NEAR.half / FAR.half - 1));
  const t = (1 - scale) / (1 - FAR.half / NEAR.half);
  return { x: CENTER + x * NEAR.half * scale, y: NEAR.y + (FAR.y - NEAR.y) * t - height * 110 * scale, scale };
}

export function createPingPong(): Screen {
  let game = new PingPong();
  let swing = 0;
  let rally = 0;

  return pixelScreen('Ping pong', (stage, dt) => {
    const { c } = stage;
    if (!game.winner) {
      const { x, pointer } = stage.controls();
      game.update(dt, x, pointer && (pointer.x - CENTER) / NEAR.half);
      swing = game.rally !== rally ? 0.16 : Math.max(swing - dt, 0);
      rally = game.rally;
    }

    drawRoom(c);
    drawRival(c, project(game.rival, 1.06));
    drawTable(c);
    const ball = game.ball;
    const spot = project(ball.x, ball.depth, ball.height);
    const shadow = project(ball.x, ball.depth);
    if (ball.depth > 0.5) drawBall(c, spot, shadow);
    drawNet(c);
    if (ball.depth <= 0.5) drawBall(c, spot, shadow);
    drawPaddle(c, project(game.player, 0).x, 178 - swing * 60, '#d8483e', 1);

    panel(c, 132, 4, 120, 20, '#141d2a');
    text(c, `Tú ${game.score.player}`, 140, 10, '#ffdf9a');
    text(c, `${game.score.rival} Rival`, 188, 10, '#8fd6e2');
    if (game.rally > 3) centered(c, `Peloteo ${game.rally}`, CENTER, 30, '#f6f1e2');
    if (!game.winner) {
      if (game.serving) centered(c, 'Mueve la raqueta', CENTER, 128, '#f6f1e2');
      return;
    }
    stage.cover();
    centered(c, game.winner === 'player' ? '¡Ganaste!' : 'Ganó el rival', CENTER, 84, '#ffd866');
    centered(c, `${game.score.player} a ${game.score.rival}`, CENTER, 100);
    stage.button('Revancha', 132, 120, 120, 22, () => {
      game = new PingPong();
      rally = 0;
    });
    stage.primary = 'Revancha';
  });
}

function drawRoom(c: Brush): void {
  fill(c, '#4b5d78', 0, 0, WIDTH, 96);
  for (let x = 0; x < WIDTH; x += 32) fill(c, '#43546e', x, 0, 16, 96);
  fill(c, '#2b3548', 0, 92, WIDTH, 4);
  fill(c, '#8a6242', 0, 96, WIDTH, HEIGHT - 96);
  for (let y = 100, gap = 5; y < HEIGHT; y += gap, gap += 2) fill(c, '#7a5538', 0, y, WIDTH, 1);
  panel(c, 24, 20, 64, 40, '#c9a06a');
  for (const [x, y, color] of [[30, 26, '#f6f1e2'], [52, 28, '#ffd866'], [68, 25, '#8fd6e2'], [36, 42, '#e98a7a'], [58, 43, '#f6f1e2']] as const) fill(c, color, x, y, 14, 11);
  panel(c, 306, 18, 46, 44, '#2f6fa0');
  fill(c, '#a9dcec', 309, 21, 40, 38);
  fill(c, '#2b3548', 328, 21, 2, 38);
}

/** Trapecio relleno fila por fila entre dos profundidades. */
function plane(c: Brush, color: string, left: number, right: number, near: number, far: number): void {
  const [bottom, top] = [Math.round(project(0, near).y), Math.round(project(0, far).y)];
  for (let y = top; y <= bottom; y++) {
    const half = FAR.half + ((NEAR.half - FAR.half) * (y - FAR.y)) / (NEAR.y - FAR.y);
    fill(c, color, CENTER + left * half, y, Math.max((right - left) * half, 1), 1);
  }
}

function drawTable(c: Brush): void {
  for (const [x, depth, height] of [[-0.88, 0.05, 40], [0.88, 0.05, 40], [-0.88, 0.95, 26], [0.88, 0.95, 26]] as const) {
    const leg = project(x, depth);
    fill(c, '#22272f', leg.x - 3 * leg.scale, leg.y, 6 * leg.scale, height);
  }
  plane(c, '#1d6a86', -1, 1, 0, 1);
  fill(c, '#134a5e', CENTER - NEAR.half, NEAR.y + 1, NEAR.half * 2, 6);
  plane(c, '#f3ecd8', -1, -0.975, 0, 1);
  plane(c, '#f3ecd8', 0.975, 1, 0, 1);
  plane(c, '#d9e4e4', -0.008, 0.008, 0, 1);
  fill(c, '#f3ecd8', CENTER - NEAR.half, NEAR.y - 2, NEAR.half * 2, 2);
  fill(c, '#f3ecd8', CENTER - FAR.half, FAR.y, FAR.half * 2, 1);
}

function drawNet(c: Brush): void {
  const { y, scale } = project(0, 0.5);
  const half = NEAR.half * scale * 1.06;
  const tall = 14;
  for (let x = -half; x < half; x += 4) fill(c, '#e4e9ec66', CENTER + x, y - tall, 1, tall);
  for (let row = 3; row < tall; row += 4) fill(c, '#e4e9ec55', CENTER - half, y - tall + row, half * 2, 1);
  fill(c, '#f6f1e2', CENTER - half, y - tall - 1, half * 2, 2);
  for (const side of [-1, 1]) fill(c, '#1d2230', CENTER + side * half - 1, y - tall - 2, 3, tall + 6);
}

function drawBall(c: Brush, { x, y, scale }: { x: number; y: number; scale: number }, shadow: { x: number; y: number }): void {
  const radius = Math.max(Math.round(5 * scale), 2);
  fill(c, '#00000055', shadow.x - radius, shadow.y - 1, radius * 2, 2);
  disc(c, '#1d2230', x, y, radius + 1);
  disc(c, '#fff6e0', x, y, radius);
  fill(c, '#ffffff', x - radius / 2, y - radius / 2, 2, 2);
}

function drawPaddle(c: Brush, x: number, y: number, color: string, scale: number): void {
  const size = Math.round(15 * scale);
  fill(c, '#1d2230', x - 4 * scale, y + size - 2, 8 * scale, 18 * scale);
  fill(c, '#b57a45', x - 3 * scale, y + size - 2, 6 * scale, 17 * scale);
  disc(c, '#1d2230', x, y, size + 1);
  disc(c, color, x, y, size);
  disc(c, '#ffffff22', x - size / 4, y - size / 4, Math.round(size / 2));
}

function drawRival(c: Brush, { x, y }: { x: number; y: number }): void {
  const top = y - 46;
  fill(c, '#1d2230', x - 15, top + 22, 30, 30);
  fill(c, '#3f8f6a', x - 14, top + 23, 28, 29);
  fill(c, '#357a5a', x - 14, top + 38, 28, 3);
  fill(c, '#1d2230', x - 10, top, 20, 23);
  fill(c, '#e8b48a', x - 9, top + 4, 18, 18);
  fill(c, '#3a2a22', x - 10, top, 20, 7);
  fill(c, '#3a2a22', x - 10, top + 6, 3, 6);
  for (const eye of [-5, 3]) fill(c, '#1d2230', x + eye, top + 11, 2, 3);
  fill(c, '#a8604a', x - 2, top + 18, 5, 1);
  fill(c, '#e8b48a', x + 11, top + 30, 8, 5);
  drawPaddle(c, x + 21, top + 24, '#2f6fc4', 0.55);
}
