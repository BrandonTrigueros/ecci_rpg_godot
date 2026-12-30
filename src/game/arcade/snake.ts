/** Culebrita sobre una cuadrícula; cada `step` avanza una celda. */
export class Snake {
  static readonly COLUMNS = 28;
  static readonly ROWS = 15;
  body = [{ x: 8, y: 7 }, { x: 7, y: 7 }, { x: 6, y: 7 }];
  food = { x: 18, y: 7 };
  score = 0;
  over = false;
  private direction = { x: 1, y: 0 };
  private readonly turns: { x: number; y: number }[] = [];
  private readonly random: () => number;

  constructor(random: () => number = Math.random) {
    this.random = random;
  }

  /** Segundos entre pasos: acelera al crecer. */
  get pace(): number {
    return Math.max(0.07, 0.15 - this.score * 0.004);
  }

  turn(x: number, y: number): void {
    const last = this.turns.at(-1) ?? this.direction;
    if (this.turns.length < 2 && (x !== 0) !== (last.x !== 0)) this.turns.push({ x, y });
  }

  step(): void {
    if (this.over) return;
    this.direction = this.turns.shift() ?? this.direction;
    const head = { x: this.body[0]!.x + this.direction.x, y: this.body[0]!.y + this.direction.y };
    const eats = head.x === this.food.x && head.y === this.food.y;
    // La cola se aparta en este mismo paso, salvo que la culebra crezca.
    const solid = eats ? this.body : this.body.slice(0, -1);
    const outside = head.x < 0 || head.y < 0 || head.x >= Snake.COLUMNS || head.y >= Snake.ROWS;
    if (outside || solid.some(({ x, y }) => x === head.x && y === head.y)) {
      this.over = true;
      return;
    }
    this.body = [head, ...solid];
    if (!eats) return;
    this.score++;
    const free = Array.from({ length: Snake.COLUMNS * Snake.ROWS }, (_, i) => ({ x: i % Snake.COLUMNS, y: Math.floor(i / Snake.COLUMNS) }))
      .filter((cell) => !this.body.some(({ x, y }) => x === cell.x && y === cell.y));
    if (free.length === 0) this.over = true;
    else this.food = free[Math.floor(this.random() * free.length)]!;
  }
}
