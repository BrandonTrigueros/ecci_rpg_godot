import { Foosball, RODS } from '../../game/arcade/foosball.ts';
import { type Brush, centered, disc, fill, panel, text } from '../pixel/art.ts';
import { HEIGHT, pixelScreen, WIDTH } from '../pixel/stage.ts';
import type { Screen } from '../screen.ts';

const FIELD = { x: 72, y: 44 };
const COLORS = { player: '#d8483e', rival: '#2f6fc4' } as const;
/** Recorrido del puntero, en píxeles, que lleva las varillas de un tope al otro. */
const REACH = 45;

export function createFoosball(): Screen {
  let game = new Foosball();

  return pixelScreen('Futbolín', (stage, dt) => {
    const { c } = stage;
    if (!game.winner) {
      const { y, pointer } = stage.controls();
      stage.hotspot('Patear', 0, 26, WIDTH, HEIGHT - 26, () => game.kick());
      stage.primary = 'Patear';
      game.update(dt, y, pointer && Math.min(Math.max((pointer.y - FIELD.y - Foosball.HEIGHT / 2) / REACH, -1), 1));
    }

    drawTable(c);
    const ball = { x: FIELD.x + game.ball.x, y: FIELD.y + game.ball.y };
    fill(c, '#00000055', ball.x - 2, ball.y + 3, 6, 2);
    disc(c, '#1d2230', ball.x, ball.y, 4);
    disc(c, '#fff6e0', ball.x, ball.y, 3);
    for (const rod of RODS) {
      const x = FIELD.x + rod.x;
      const offset = game.offsets[rod.team];
      fill(c, '#00000033', x + 2, FIELD.y, 3, Foosball.HEIGHT);
      fill(c, '#c7d0d6', x - 1, 22 + offset, 3, 156);
      fill(c, '#f6fafc', x - 1, 22 + offset, 1, 156);
      const handle = rod.team === 'player' ? 172 + offset : 14 + offset;
      panel(c, x - 5, handle, 11, 18, COLORS[rod.team]);
      const kick = game.kicks[rod.team] > 0 ? (rod.team === 'player' ? 5 : -5) : 0;
      for (const y of game.menOf(rod)) drawMan(c, x, FIELD.y + y, COLORS[rod.team], kick);
    }

    panel(c, 122, 2, 140, 18, '#141d2a');
    text(c, `Tú ${game.score.player}`, 130, 7, '#ff9a8a');
    text(c, `${game.score.rival} Rival`, 200, 7, '#8fc0ff');
    if (!game.winner) {
      centered(c, 'Arriba/abajo: mover   Espacio: patear', 192, 202, '#e8dcc0');
      return;
    }
    stage.cover();
    centered(c, game.winner === 'player' ? '¡Ganaste!' : 'Ganó el rival', 192, 84, '#ffd866');
    centered(c, `${game.score.player} a ${game.score.rival}`, 192, 100);
    stage.button('Revancha', 132, 120, 120, 22, () => { game = new Foosball(); });
    stage.primary = 'Revancha';
  });
}

function drawTable(c: Brush): void {
  const { WIDTH: wide, HEIGHT: tall, GOAL_HALF: goal } = Foosball;
  fill(c, '#5a4a4e', 0, 0, WIDTH, HEIGHT);
  for (let x = 0; x < WIDTH; x += 48) for (let y = (x / 48) % 2 ? 0 : 24; y < HEIGHT; y += 48) fill(c, '#54454a', x, y, 48, 24);
  panel(c, FIELD.x - 22, FIELD.y - 14, wide + 44, tall + 28, '#8a5a34');
  fill(c, '#a9713f', FIELD.x - 20, FIELD.y - 12, wide + 40, 3);
  fill(c, '#1d2230', FIELD.x - 1, FIELD.y - 1, wide + 2, tall + 2);
  for (let i = 0; i < 8; i++) fill(c, i % 2 ? '#2f8f4e' : '#34985a', FIELD.x + i * 30, FIELD.y, 30, tall);
  const middle = FIELD.y + tall / 2;
  for (const x of [FIELD.x - 12, FIELD.x + wide]) fill(c, '#12161d', x, middle - goal, 12, goal * 2);
  const line = '#e9f3e4';
  fill(c, line, FIELD.x + wide / 2, FIELD.y, 1, tall);
  for (let i = 0; i < 48; i++) fill(c, line, FIELD.x + wide / 2 + Math.cos((i * Math.PI) / 24) * 18, middle + Math.sin((i * Math.PI) / 24) * 18, 1, 1);
  for (const x of [FIELD.x, FIELD.x + wide - 26]) {
    fill(c, line, x, middle - 32, 26, 1);
    fill(c, line, x, middle + 32, 26, 1);
  }
  fill(c, line, FIELD.x + 26, middle - 32, 1, 65);
  fill(c, line, FIELD.x + wide - 26, middle - 32, 1, 65);
}

function drawMan(c: Brush, x: number, y: number, color: string, kick: number): void {
  if (kick) fill(c, '#1d2230', x + Math.min(kick, 0) - 2, y - 3, 5 + Math.abs(kick), 6);
  fill(c, '#1d2230', x - 4, y - 7, 9, 14);
  fill(c, color, x - 3, y - 6, 7, 12);
  fill(c, '#ffffff40', x - 3, y - 6, 7, 2);
  disc(c, '#1d2230', x, y, 3);
  disc(c, '#e8b48a', x, y, 2);
}
