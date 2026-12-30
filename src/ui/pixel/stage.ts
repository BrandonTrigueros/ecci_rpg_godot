import { h } from '../dom.ts';
import type { Screen } from '../screen.ts';
import { type Brush, fill, loadFont, panel, sprite, text, CHAR } from './art.ts';

export const WIDTH = 384;
export const HEIGHT = 216;

const HAND = ['...kk.......', '..kwwk......', '..kwwk......', '..kwwkkk....', '..kwwkwwkk..', '.kkwwkwwkwk.', 'kwkwwwwwwwwk', 'kwwwwwwwwwwk', '.kwwwwwwwwwk', '..kwwwwwwwk.', '...kwwwwwwk.', '...kkkkkkkk.'];
const ARROW = ['k.......', 'kk......', 'kwk.....', 'kwwk....', 'kwwwk...', 'kwwwwk..', 'kwwwwwk.', 'kwwwkkkk', 'kwkwk...', 'kk.kwk..', '...kwk..', '....k...'];

const DIRECTIONS: Readonly<Record<string, readonly [x: number, y: number]>> = {
  ArrowRight: [1, 0], ArrowLeft: [-1, 0], ArrowDown: [0, 1], ArrowUp: [0, -1], KeyD: [1, 0], KeyA: [-1, 0], KeyS: [0, 1], KeyW: [0, -1],
};

export interface Controls {
  x: number;
  y: number;
  /** Direcciones pulsadas desde el fotograma anterior, en orden. */
  taps: readonly (readonly [x: number, y: number])[];
  /** Puntero, si fue lo último que se movió. */
  pointer: { x: number; y: number } | null;
}

interface Hotspot {
  label: string;
  x: number;
  y: number;
  w: number;
  h: number;
  action?: () => void;
}

export function pixelScreen(title: string, draw: (stage: PixelStage, dt: number) => void): Screen {
  const stage = new PixelStage(title, draw);
  return { title, content: stage.root, dispose: () => stage.dispose() };
}

/** Pantalla pixelada: `draw` pinta cada fotograma y declara de paso lo que se puede pulsar. */
export class PixelStage {
  readonly root: HTMLElement;
  readonly c: Brush;
  /** Zona que activa Espacio cuando no se está navegando con las flechas. */
  primary: string | null = null;
  private readonly canvas = h('canvas', { width: WIDTH, height: HEIGHT, tabIndex: 0 });
  private readonly draw: (stage: PixelStage, dt: number) => void;
  private readonly title: string;
  private spots: Hotspot[] = [];
  private pointer: { x: number; y: number } | null = null;
  private hot: string | null = null;
  private held: string | null = null;
  private focused: string | null = null;
  private playing = false;
  private steering = false;
  private readonly keys = new Set<string>();
  private taps: (readonly [number, number])[] = [];
  private last = performance.now();
  private request = 0;

  constructor(title: string, draw: (stage: PixelStage, dt: number) => void) {
    this.title = title;
    this.draw = draw;
    this.c = this.canvas.getContext('2d')!;
    this.c.imageSmoothingEnabled = false;
    this.canvas.ariaLabel = title;
    this.root = h('div', { className: 'stage' }, this.canvas);
    this.canvas.addEventListener('pointermove', (event) => this.aim(event));
    this.canvas.addEventListener('pointerleave', () => { this.pointer = null; });
    this.canvas.addEventListener('pointerdown', (event) => {
      this.canvas.setPointerCapture(event.pointerId);
      this.aim(event);
      this.press(this.spotUnderPointer());
    });
    this.canvas.addEventListener('lostpointercapture', this.release);
    window.addEventListener('keydown', this.onKeyDown);
    window.addEventListener('keyup', this.onKeyUp);
    window.addEventListener('blur', this.onBlur);
    void loadFont();
    this.request = requestAnimationFrame(this.frame);
  }

  /** Declara una zona pulsable. Las últimas quedan por encima de las anteriores. */
  hotspot(label: string, x: number, y: number, w: number, h: number, action?: () => void): { hover: boolean; held: boolean } {
    this.spots.push({ label, x, y, w, h, action });
    return { hover: this.hot === label, held: this.held === label };
  }

  /** Tapa lo dibujado hasta ahora: solo responderá lo que se declare después. */
  cover(): void {
    fill(this.c, '#080c14b3', 0, 0, WIDTH, HEIGHT);
    this.spots = [];
  }

  button(label: string, x: number, y: number, w: number, h: number, action: () => void, face = '#2f6d58'): void {
    const { hover, held } = this.hotspot(label, x, y, w, h, action);
    panel(this.c, x, y, w, h, face, held);
    if (hover) fill(this.c, '#ffffff26', x + 1, y + 1, w - 2, h - 2);
    text(this.c, label, x + (w - label.length * CHAR) / 2, y + (h - CHAR) / 2 + (held ? 1 : 0));
  }

  dispose(): void {
    cancelAnimationFrame(this.request);
    window.removeEventListener('keydown', this.onKeyDown);
    window.removeEventListener('keyup', this.onKeyUp);
    window.removeEventListener('blur', this.onBlur);
  }

  /** Mientras se llame en cada fotograma, las flechas mueven el juego en vez de recorrer los botones. */
  controls(): Controls {
    this.playing = true;
    this.focused = null;
    const { taps } = this;
    this.taps = [];
    const held = [...this.keys].map((code) => DIRECTIONS[code]!);
    const axis = (i: 0 | 1) => Math.sign(held.reduce((sum, direction) => sum + direction[i], 0));
    return { x: axis(0), y: axis(1), taps, pointer: this.steering ? null : this.pointer };
  }

  private readonly frame = (now: number): void => {
    const dt = Math.min(Math.max(now - this.last, 0) / 1000, 0.05);
    this.last = now;
    this.spots = [];
    this.primary = null;
    this.playing = false;
    this.draw(this, dt);
    if (!this.playing) this.taps = [];
    if (this.focused && !this.spots.some(({ label }) => label === this.focused)) this.focused = null;
    this.hot = this.focused ?? this.spotUnderPointer()?.label ?? null;
    this.drawPointer();
    this.request = requestAnimationFrame(this.frame);
  };

  private drawPointer(): void {
    const focus = this.spots.findLast(({ label }) => label === this.focused);
    if (focus) {
      const { x, y, w, h: tall } = focus;
      for (const [cx, cy] of [[x - 2, y - 2], [x + w - 3, y - 2], [x - 2, y + tall - 3], [x + w - 3, y + tall - 3]] as const) {
        fill(this.c, '#ffe08a', cx, cy, 5, 5);
      }
    }
    if (!this.pointer) return;
    if (this.hot) sprite(this.c, HAND, this.pointer.x - 4, this.pointer.y);
    else sprite(this.c, ARROW, this.pointer.x, this.pointer.y);
  }

  private aim({ clientX, clientY }: PointerEvent): void {
    const box = this.canvas.getBoundingClientRect();
    const scale = Math.min(box.width / WIDTH, box.height / HEIGHT);
    this.pointer = {
      x: Math.floor((clientX - box.left - (box.width - WIDTH * scale) / 2) / scale),
      y: Math.floor((clientY - box.top - (box.height - HEIGHT * scale) / 2) / scale),
    };
    this.focused = null;
    this.steering = false;
  }

  private spotUnderPointer(): Hotspot | undefined {
    const { pointer } = this;
    if (!pointer) return undefined;
    return this.spots.findLast(({ x, y, w, h: tall }) => pointer.x >= x && pointer.x < x + w && pointer.y >= y && pointer.y < y + tall);
  }

  private press(spot: Hotspot | undefined): void {
    this.held = spot?.label ?? null;
    spot?.action?.();
  }

  private readonly release = (): void => {
    this.held = null;
  };

  private readonly onKeyUp = ({ code }: KeyboardEvent): void => {
    this.keys.delete(code);
    this.release();
  };

  private readonly onBlur = (): void => {
    this.keys.clear();
    this.release();
  };

  private readonly onKeyDown = (event: KeyboardEvent): void => {
    if (event.ctrlKey || event.metaKey || event.altKey) return;
    const direction = DIRECTIONS[event.code];
    if (direction && this.playing) {
      event.preventDefault();
      if (!event.repeat) this.taps.push(direction);
      this.keys.add(event.code);
      this.steering = true;
      return;
    }
    if (event.target instanceof HTMLButtonElement) return;
    const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.code];
    if (step) {
      event.preventDefault();
      const count = this.spots.length;
      if (count === 0) return;
      const index = this.spots.findIndex(({ label }) => label === (this.focused ?? this.hot));
      this.focused = this.spots[index < 0 ? (step > 0 ? 0 : count - 1) : (index + step + count) % count]!.label;
      this.canvas.ariaLabel = `${this.title}: ${this.focused}`;
      return;
    }
    if (!['Space', 'Enter', 'KeyE'].includes(event.code)) return;
    event.preventDefault();
    if (event.repeat) return;
    const target = this.focused ?? this.primary;
    this.press(this.spots.findLast(({ label }) => label === target));
  };
}
