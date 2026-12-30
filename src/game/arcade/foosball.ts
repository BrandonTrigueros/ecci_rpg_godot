export type Team = 'player' | 'rival';

const GOALS = 5;
const SPACING = 34;
const TRAVEL = 16;
const PLAYER_SPEED = 95;
const RIVAL_SPEED = 38;
const KICK_SECONDS = 0.18;
const RIVAL_REST = 0.55;
const KICK_POWER = 270;
const FRICTION = 0.3;
const GOAL_HALF = 24;

/** Varillas de izquierda a derecha; el jugador ataca hacia la derecha. */
export const RODS = [
  { x: 14, team: 'player', men: 1 }, { x: 56, team: 'rival', men: 2 }, { x: 98, team: 'player', men: 3 },
  { x: 142, team: 'rival', men: 3 }, { x: 184, team: 'player', men: 2 }, { x: 226, team: 'rival', men: 1 },
] as const;

export class Foosball {
  static readonly WIDTH = 240;
  static readonly HEIGHT = 110;
  static readonly GOALS = GOALS;
  static readonly GOAL_HALF = GOAL_HALF;
  offsets: Record<Team, number> = { player: 0, rival: 0 };
  kicks: Record<Team, number> = { player: 0, rival: 0 };
  score: Record<Team, number> = { player: 0, rival: 0 };
  winner: Team | null = null;
  ball = { x: 120, y: 55, vx: 0, vy: 0 };
  private rest = 0;
  private still = 0;
  private readonly random: () => number;

  constructor(random: () => number = Math.random) {
    this.random = random;
    this.kickOff();
  }

  menOf({ team, men }: (typeof RODS)[number]): number[] {
    return Array.from({ length: men }, (_, i) => Foosball.HEIGHT / 2 + (i - (men - 1) / 2) * SPACING + this.offsets[team]);
  }

  kick(): void {
    if (this.kicks.player === 0) this.kicks.player = KICK_SECONDS;
  }

  /** `pointer` es la altura deseada, de -1 a 1; sin él se usan las teclas. */
  update(dt: number, axis: number, pointer: number | null): void {
    if (this.winner) return;
    const wanted = pointer === null ? this.offsets.player + axis * PLAYER_SPEED * dt : pointer * TRAVEL;
    this.slide('player', wanted, PLAYER_SPEED * dt);
    this.playRival(dt);
    for (const team of ['player', 'rival'] as const) this.kicks[team] = Math.max(this.kicks[team] - dt, 0);
    const steps = Math.ceil(dt * 180);
    for (let i = 0; i < steps && !this.winner; i++) this.advance(dt / steps);
  }

  private slide(team: Team, wanted: number, limit: number): void {
    const goal = Math.min(Math.max(wanted, -TRAVEL), TRAVEL);
    this.offsets[team] += Math.min(Math.max(goal - this.offsets[team], -limit), limit);
  }

  private playRival(dt: number): void {
    const { ball } = this;
    this.rest = Math.max(this.rest - dt, 0);
    const own = RODS.filter(({ team }) => team === 'rival');
    const rod = own.reduce((best, candidate) => (Math.abs(candidate.x - ball.x) < Math.abs(best.x - ball.x) ? candidate : best));
    const nearest = this.menOf(rod).reduce((best, y) => (Math.abs(y - ball.y) < Math.abs(best - ball.y) ? y : best));
    this.slide('rival', this.offsets.rival + ball.y - nearest, RIVAL_SPEED * dt);
    if (this.rest > 0 || Math.abs(rod.x - ball.x) > 8 || Math.abs(nearest - ball.y) > 7) return;
    this.kicks.rival = KICK_SECONDS;
    this.rest = RIVAL_REST;
  }

  private advance(dt: number): void {
    const { ball } = this;
    const { WIDTH, HEIGHT } = Foosball;
    const drag = Math.exp(-FRICTION * dt);
    const fromX = ball.x;
    ball.vx *= drag;
    ball.vy *= drag;
    ball.x += ball.vx * dt;
    ball.y += ball.vy * dt;
    if (ball.y < 3 || ball.y > HEIGHT - 3) {
      ball.y = Math.min(Math.max(ball.y, 3), HEIGHT - 3);
      ball.vy *= -0.9;
    }

    for (const rod of RODS) {
      const direction = rod.team === 'player' ? 1 : -1;
      for (const y of this.menOf(rod)) {
        const [dx, dy] = [ball.x - rod.x, ball.y - y];
        if (this.kicks[rod.team] > 0 && Math.abs(dx) < 9 && Math.abs(dy) < 9) {
          Object.assign(ball, { x: rod.x + direction * 9, vx: direction * KICK_POWER, vy: dy * 13 + (this.random() - 0.5) * 30 });
        } else if (ball.vx * direction <= 0 && Math.abs(dx) < 5 && Math.abs(dy) < 6) {
          const side = fromX < rod.x ? -1 : 1;
          Object.assign(ball, { x: rod.x + side * 5, vx: side * Math.abs(ball.vx) * 0.6 });
        }
      }
    }

    if (ball.x < 3 || ball.x > WIDTH - 3) {
      if (Math.abs(ball.y - HEIGHT / 2) < GOAL_HALF) {
        this.goal(ball.x < 3 ? 'rival' : 'player');
        return;
      }
      ball.x = Math.min(Math.max(ball.x, 3), WIDTH - 3);
      ball.vx *= -0.9;
    }

    // Si la bola se queda muerta entre varillas, alguien sacude la mesa.
    this.still = Math.hypot(ball.vx, ball.vy) < 16 ? this.still + dt : 0;
    if (this.still > 1.2) this.shake();
  }

  private goal(team: Team): void {
    this.score[team]++;
    if (this.score[team] === GOALS) this.winner = team;
    this.kickOff();
  }

  private kickOff(): void {
    Object.assign(this.ball, { x: Foosball.WIDTH / 2, y: Foosball.HEIGHT / 2 });
    this.shake();
  }

  private shake(): void {
    this.still = 0;
    const angle = this.random() * Math.PI * 2;
    Object.assign(this.ball, { vx: Math.cos(angle) * 60 + Math.sign(Math.cos(angle)) * 25, vy: Math.sin(angle) * 60 });
  }
}
