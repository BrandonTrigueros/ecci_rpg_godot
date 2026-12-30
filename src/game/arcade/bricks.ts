const SPEED = 95;
const PADDLE_SPEED = 170;
const COLUMNS = 10;
const ROWS = 5;

/** Rompebloques: la paleta sigue al puntero o a las teclas. */
export class Bricks {
  static readonly WIDTH = 224;
  static readonly HEIGHT = 120;
  static readonly PADDLE = { width: 34, y: 112 };
  static readonly BRICK = { width: Bricks.WIDTH / COLUMNS, height: 7, top: 12 };
  static readonly RADIUS = 2;
  bricks = Bricks.wall();
  paddle = Bricks.WIDTH / 2;
  ball = { x: Bricks.WIDTH / 2, y: 100, vx: 0, vy: 0 };
  lives = 3;
  score = 0;
  level = 1;
  served = false;

  get over(): boolean {
    return this.lives === 0;
  }

  private static wall(): { column: number; row: number }[] {
    return Array.from({ length: COLUMNS * ROWS }, (_, i) => ({ column: i % COLUMNS, row: Math.floor(i / COLUMNS) }));
  }

  serve(): void {
    if (this.served || this.over) return;
    this.served = true;
    const speed = SPEED + (this.level - 1) * 15;
    Object.assign(this.ball, { vx: speed * 0.45, vy: -speed * 0.89 });
  }

  update(dt: number, axis: number, pointer: number | null): void {
    if (this.over) return;
    const half = Bricks.PADDLE.width / 2;
    const target = pointer ?? this.paddle + axis * PADDLE_SPEED * dt;
    this.paddle = Math.min(Math.max(target, half), Bricks.WIDTH - half);
    const { ball } = this;
    if (!this.served) {
      Object.assign(ball, { x: this.paddle, y: Bricks.PADDLE.y - 3 });
      return;
    }

    // Pasos cortos para no atravesar un bloque en un fotograma lento.
    const steps = Math.ceil(dt * 120);
    for (let i = 0; i < steps && this.served; i++) this.advance(dt / steps);
  }

  private advance(dt: number): void {
    const { ball } = this;
    const { RADIUS: r, WIDTH, HEIGHT, PADDLE } = Bricks;
    ball.x += ball.vx * dt;
    this.hitBricks('vx');
    ball.y += ball.vy * dt;
    this.hitBricks('vy');
    if (ball.x < r || ball.x > WIDTH - r) {
      ball.vx = ball.x < r ? Math.abs(ball.vx) : -Math.abs(ball.vx);
    }
    if (ball.y < r) ball.vy = Math.abs(ball.vy);

    const offset = (ball.x - this.paddle) / (PADDLE.width / 2 + r);
    if (ball.vy > 0 && ball.y + r >= PADDLE.y && ball.y < PADDLE.y + 5 && Math.abs(offset) <= 1) {
      const speed = Math.hypot(ball.vx, ball.vy);
      const angle = offset * 1.05;
      Object.assign(ball, { vx: Math.sin(angle) * speed, vy: -Math.cos(angle) * speed, y: PADDLE.y - r });
    }
    if (ball.y > HEIGHT + 6) {
      this.lives--;
      this.served = false;
    }
    if (this.bricks.length > 0) return;
    this.level++;
    this.bricks = Bricks.wall();
    this.served = false;
  }

  private hitBricks(axis: 'vx' | 'vy'): void {
    const { ball } = this;
    const { BRICK, RADIUS: r } = Bricks;
    const index = this.bricks.findIndex(({ column, row }) => {
      const [left, top] = [column * BRICK.width, BRICK.top + row * BRICK.height];
      return ball.x + r > left && ball.x - r < left + BRICK.width && ball.y + r > top && ball.y - r < top + BRICK.height;
    });
    if (index < 0) return;
    this.score += (ROWS - this.bricks[index]!.row) * 10;
    this.bricks.splice(index, 1);
    ball[axis] *= -1;
  }
}
