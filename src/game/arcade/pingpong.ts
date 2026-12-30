export type Side = 'player' | 'rival';

const POINTS = 7;
const REACH = 0.24;
const PLAYER_SPEED = 2.6;
const RIVAL_SPEED = 0.95;
const SERVE_SECONDS = 0.9;
/** Momento del vuelo en que la bola pica en la mesa. */
const BOUNCE = 0.62;

const clamp = (value: number) => Math.min(Math.max(value, -1), 1);

/** Ping pong: `x` va de -1 a 1 a lo ancho y `depth` de 0 (jugador) a 1 (rival). */
export class PingPong {
  static readonly POINTS = POINTS;
  player = 0;
  rival = 0;
  score: Record<Side, number> = { player: 0, rival: 0 };
  winner: Side | null = null;
  rally = 0;
  private from: Side = 'player';
  private start = 0;
  private target = 0;
  private time = 0;
  private wait = SERVE_SECONDS;
  private aim = 0;
  private readonly random: () => number;

  constructor(random: () => number = Math.random) {
    this.random = random;
  }

  get serving(): boolean {
    return this.wait > 0;
  }

  private get duration(): number {
    return Math.max(0.55, 1.15 - this.rally * 0.045);
  }

  get ball(): { x: number; depth: number; height: number } {
    if (this.serving) return { x: this.from === 'player' ? this.player : this.rival, depth: this.from === 'player' ? 0 : 1, height: 0.3 };
    const t = this.time / this.duration;
    const hop = t < BOUNCE ? t / BOUNCE : (t - BOUNCE) / (1 - BOUNCE);
    const arc = 4 * hop * (1 - hop);
    const height = t < BOUNCE ? 0.3 * (1 - hop) + arc * 0.3 : arc * 0.22 + hop * 0.2;
    return { x: this.start + (this.target - this.start) * t, depth: this.from === 'player' ? t : 1 - t, height };
  }

  /** `pointer` es la posición deseada de la raqueta; sin él se usan las teclas. */
  update(dt: number, axis: number, pointer: number | null): void {
    if (this.winner) return;
    this.player = clamp(pointer ?? this.player + axis * PLAYER_SPEED * dt);
    const goal = this.from === 'player' && !this.serving ? this.target + this.aim : 0;
    this.rival += Math.min(Math.max(goal - this.rival, -RIVAL_SPEED * dt), RIVAL_SPEED * dt);

    if (this.serving) {
      this.wait -= dt;
      if (!this.serving) this.hit(this.from, this.random() * 1.2 - 0.6);
      return;
    }
    this.time += dt;
    if (this.time < this.duration) return;

    const receiver: Side = this.from === 'player' ? 'rival' : 'player';
    const offset = (this.target - this[receiver]) / REACH;
    if (Math.abs(offset) > 1) {
      this.point(this.from);
      return;
    }
    this.rally++;
    // Golpear con el borde de la raqueta abre el ángulo.
    this.hit(receiver, receiver === 'player' ? offset * 0.95 : this.random() * 1.8 - 0.9);
  }

  private hit(from: Side, target: number): void {
    const start = from === 'player' ? this.player : this.rival;
    // El rival se cansa: cuanto más largo el peloteo, peor apunta.
    const aim = (this.random() - 0.5) * (0.4 + this.rally * 0.045);
    Object.assign(this, { from, start, target: clamp(target), time: 0, wait: 0, aim });
  }

  private point(side: Side): void {
    this.score[side]++;
    this.rally = 0;
    this.wait = SERVE_SECONDS;
    this.from = side;
    if (this.score[side] === POINTS) this.winner = side;
  }
}
