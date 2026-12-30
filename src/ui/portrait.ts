import { PEOPLE, type PersonId, type Sheet, sheetOf } from '../game/characters.ts';

/** Recorte de la cabeza en un fotograma de 32x32; en hojas mayores se escala igual. */
const HEAD = { x: 4, size: 24 };
const COMMON_FRAME = 32;
const SCALE = 14;
const MOUTH_MS = 95;
const MOUTH_COLOR = '#5c1626';
const TONGUE_COLOR = '#b8485a';
/** Muelle con el que el cuerpo se balancea al empezar cada frase. */
const SPRING = { stiffness: 170, damping: 6, lean: 190, dip: 150 };
/** Lo que dura el ciclo de caminar en el mapa. */
const CYCLE_MS = 1333;

/** Cara ampliada de un personaje; mientras habla abre y cierra la boca. */
export class Portrait {
  readonly canvas = document.createElement('canvas');
  private readonly image = new Image();
  private readonly mouth: readonly [number, number, number];
  private readonly sheet: Sheet;
  private timer = 0;
  private opening = 0;
  private readonly lean = { at: 0, speed: 0 };
  private readonly dip = { at: 0, speed: 0 };
  private side = 1;
  private swaying = false;
  private talking = false;
  private cycling = false;
  private column: number;

  constructor(person: PersonId) {
    this.canvas.className = 'portrait-face';
    this.canvas.width = this.canvas.height = HEAD.size * SCALE;
    this.mouth = PEOPLE[person].mouth;
    this.sheet = sheetOf(person);
    this.column = this.sheet.idle;
    this.image.onload = () => this.draw();
    this.image.src = PEOPLE[person].sprite;
  }

  setTalking(talking: boolean): void {
    clearInterval(this.timer);
    this.opening = 0;
    this.talking = talking;
    if (talking) {
      if (this.sheet.headDrop) this.playCycle();
      else this.sway();
      this.timer = window.setInterval(() => {
        this.opening = this.opening === 0 ? 1 + Math.round(Math.random()) : 0;
        this.draw();
      }, MOUTH_MS);
    }
    this.draw();
  }

  /** Repite los fotogramas de caminar; al callarse termina el ciclo empezado. */
  private playCycle(): void {
    if (this.cycling) return;
    this.cycling = true;
    const { walk, idle } = this.sheet;
    let start = performance.now();
    const step = (now: number) => {
      if (now - start >= CYCLE_MS) {
        this.cycling = this.talking;
        start = now;
      }
      const progress = Math.max(now - start, 0) / CYCLE_MS;
      this.column = this.cycling ? walk[Math.floor(progress * walk.length)]! : idle;
      if (this.cycling) requestAnimationFrame(step);
      this.draw();
    };
    requestAnimationFrame(step);
  }

  /** Empuja el cuerpo a un lado, alternando, hasta que el muelle lo detiene. */
  private sway(): void {
    this.side = -this.side;
    this.lean.speed += this.side * SPRING.lean;
    this.dip.speed += SPRING.dip;
    if (this.swaying) return;
    this.swaying = true;
    let last = performance.now();
    const step = (now: number) => {
      const dt = Math.min(Math.max(now - last, 0) / 1000, 0.03);
      last = now;
      const springs = [this.lean, this.dip];
      for (const spring of springs) {
        spring.speed += (-SPRING.stiffness * spring.at - SPRING.damping * spring.speed) * dt;
        spring.at += spring.speed * dt;
      }
      this.swaying = springs.some(({ at, speed }) => Math.abs(at) > 0.4 || Math.abs(speed) > 4);
      if (this.swaying) requestAnimationFrame(step);
      else for (const spring of springs) spring.at = spring.speed = 0;
      this.draw();
    };
    requestAnimationFrame(step);
  }

  private draw(): void {
    const context = this.canvas.getContext('2d')!;
    const { width, height } = this.canvas;
    // La cabeza baja medio píxel al abrir la boca: da vida sin deformar el dibujo.
    const { frame, headDrop } = this.sheet;
    const bob = (this.opening && !headDrop ? SCALE / 2 : 0) + Math.round(Math.max(this.dip.at, 0));
    const density = frame / COMMON_FRAME;
    const size = HEAD.size * density;
    context.imageSmoothingEnabled = false;
    context.clearRect(0, 0, width, height);
    const pixel = SCALE / density;
    // La inclinación crece hacia arriba: los hombros casi no se mueven.
    const shift = (row: number) => Math.round(this.lean.at * (1 - row / size));
    for (let row = 0; row < size; row++) {
      context.drawImage(this.image, this.column * frame + HEAD.x * density, row, size, 1, shift(row), bob + row * pixel, width, pixel);
    }
    if (!this.opening) return;

    const [x, y, w] = this.mouth;
    const left = (x - HEAD.x * density) * pixel + shift(y);
    const drop = headDrop?.[this.column % headDrop.length] ?? 0;
    const top = (y + drop) * pixel + bob;
    const tall = SCALE * (this.opening === 2 ? 1.5 : 1);
    context.fillStyle = MOUTH_COLOR;
    context.fillRect(left, top, w * pixel, tall);
    if (this.opening === 2) {
      context.fillStyle = TONGUE_COLOR;
      context.fillRect(left + pixel / 2, top + SCALE, (w - 1) * pixel, SCALE / 2);
    }
  }
}
