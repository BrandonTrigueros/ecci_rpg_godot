import type { Circuit, Outcome } from '../game/circuits.ts';
import { type Brush, centered, disc, fill, panel, text } from './pixel/art.ts';

type Point = readonly [x: number, y: number];

interface Slot {
  key: string;
  kind: 'resistor' | 'capacitor' | 'gate';
  x: number;
  y: number;
  vertical?: boolean;
}

interface Layout {
  supply: string | null;
  wires: readonly (readonly Point[])[];
  slots: readonly Slot[];
  lamp?: { x: number; y: number; label: string };
}

export const BOARD = { x: 32, y: 53, w: 252, h: 118 };

const RETURN_WIRE: readonly Point[] = [[180, 72], [180, 100], [30, 100], [30, 78]];
const RC: Pick<Layout, 'wires' | 'slots'> = {
  wires: [[[30, 42], [30, 20], [80, 20]], [[124, 20], [180, 20], [180, 48]], RETURN_WIRE],
  slots: [{ key: 'r', kind: 'resistor', x: 102, y: 20 }, { key: 'c', kind: 'capacitor', x: 180, y: 60 }],
};

/** Posiciones sobre la placa de cada circuito; los cables siguen el sentido de la corriente. */
export const LAYOUTS: Record<Circuit['drawing'], Layout> = {
  led: {
    supply: '9V',
    wires: [[[30, 42], [30, 20], [80, 20]], [[124, 20], [180, 20], [180, 50]], RETURN_WIRE],
    slots: [{ key: 'r', kind: 'resistor', x: 102, y: 20 }],
    lamp: { x: 180, y: 60, label: 'LED' },
  },
  divider: {
    supply: '12V',
    wires: [
      [[30, 42], [30, 20], [70, 20]], [[114, 20], [136, 20], [136, 40]], [[136, 84], [136, 100], [30, 100], [30, 78]],
      [[136, 30], [222, 30], [222, 50]], [[222, 72], [222, 100], [136, 100]],
    ],
    slots: [{ key: 'r1', kind: 'resistor', x: 92, y: 20 }, { key: 'r2', kind: 'resistor', x: 136, y: 62, vertical: true }],
    lamp: { x: 222, y: 60, label: 'SENSOR' },
  },
  parallel: {
    supply: '5V',
    wires: [
      [[30, 42], [30, 20], [190, 20], [190, 40]], [[100, 20], [100, 40]], [[100, 84], [100, 100]],
      [[190, 84], [190, 100], [30, 100], [30, 78]],
    ],
    slots: [{ key: 'r1', kind: 'resistor', x: 100, y: 62, vertical: true }, { key: 'r2', kind: 'resistor', x: 190, y: 62, vertical: true }],
  },
  rc: { supply: '5V', ...RC },
  filter: { supply: 'MIC', ...RC },
  adder: {
    supply: null,
    wires: [
      [[34, 30], [104, 30]], [[34, 84], [104, 84]], [[52, 30], [52, 72], [104, 72]], [[70, 84], [70, 42], [104, 42]],
      [[156, 36], [212, 36]], [[156, 78], [212, 78]],
    ],
    slots: [{ key: 's', kind: 'gate', x: 130, y: 36 }, { key: 'c', kind: 'gate', x: 130, y: 78 }],
  },
};

const BANDS = ['#1b1512', '#7a3f1d', '#d0382f', '#ee7f22', '#f2cf33', '#3b9b48', '#2f62c9', '#8a47b8', '#8d9299', '#f3f1ea'];

/** Resistencia con el código de colores real de su valor. */
function resistor(c: Brush, x: number, y: number, value: number, vertical = false): void {
  const put = (color: string, dx: number, dy: number, w: number, h: number) =>
    vertical ? fill(c, color, x + dy, y + dx, h, w) : fill(c, color, x + dx, y + dy, w, h);
  put('#c7ccd2', -22, -1, 44, 2);
  put('#5b3a22', -15, -6, 30, 12);
  put('#d9b487', -14, -5, 28, 10);
  put('#f0d3ab', -14, -5, 28, 2);
  const exponent = Math.floor(Math.log10(value) + 1e-9) - 1;
  const digits = Math.round(value / 10 ** exponent);
  [Math.floor(digits / 10), digits % 10, exponent].forEach((digit, i) => put(BANDS[digit]!, -10 + i * 6, -5, 3, 10));
  put('#c9a227', 9, -5, 2, 10);
}

/** Cerámico para valores pequeños y electrolítico para los grandes, como en la realidad. */
function capacitor(c: Brush, x: number, y: number, value: number): void {
  if (value < 1e-6) {
    fill(c, '#c7ccd2', x - 1, y - 12, 2, 24);
    disc(c, '#7a3d12', x, y, 8);
    disc(c, '#e08a33', x, y, 7);
    fill(c, '#f5b266', x - 4, y - 5, 4, 2);
    return;
  }
  fill(c, '#c7ccd2', x - 1, y - 12, 2, 24);
  fill(c, '#0e1a33', x - 9, y - 10, 18, 20);
  fill(c, '#2a4f94', x - 8, y - 9, 16, 18);
  fill(c, '#4b78c4', x - 8, y - 9, 4, 18);
  fill(c, '#d5dbe4', x + 4, y - 9, 3, 18);
  for (let i = 0; i < 3; i++) fill(c, '#2a4f94', x + 5, y - 6 + i * 5, 1, 2);
}

function gate(c: Brush, x: number, y: number, name: string): void {
  for (let i = 0; i < 6; i++) {
    fill(c, '#c7ccd2', x - 21 + i * 8, y - 14, 3, 4);
    fill(c, '#c7ccd2', x - 21 + i * 8, y + 10, 3, 4);
  }
  panel(c, x - 25, y - 11, 50, 22, '#22262e');
  fill(c, '#0d1119', x - 24, y - 2, 3, 4);
  centered(c, name, x + 1, y - 4, '#d9e2ea');
}

export function drawPart(c: Brush, { kind, x, y, vertical }: Slot, value: number, name: string): void {
  if (kind === 'resistor') resistor(c, x, y, value, vertical);
  else if (kind === 'capacitor') capacitor(c, x, y, value);
  else gate(c, x, y, name);
}

function battery(c: Brush, x: number, y: number, name: string): void {
  if (name === 'MIC') {
    fill(c, '#5d6672', x - 3, y + 2, 6, 14);
    disc(c, '#0d1119', x, y - 4, 11);
    disc(c, '#8a94a1', x, y - 4, 10);
    for (let i = -6; i <= 6; i += 3) for (let j = -6; j <= 6; j += 3) if (i * i + j * j < 60) fill(c, '#3b444f', x + i, y - 4 + j, 1, 1);
    return;
  }
  fill(c, '#c7ccd2', x - 7, y - 18, 5, 4);
  fill(c, '#c7ccd2', x + 2, y - 18, 5, 4);
  panel(c, x - 14, y - 15, 28, 32, '#2b303a');
  fill(c, '#d98a2b', x - 13, y + 2, 26, 14);
  centered(c, name, x, y + 5, '#20150a');
  text(c, '+', x - 8, y - 11, '#ff8c7a');
}

/** Bombilla o LED: `glow` por encima de 1 lo quema si es un LED. */
function lamp(c: Brush, x: number, y: number, glow: number, name: string, time: number): void {
  const burnt = name === 'LED' && glow > 1;
  const level = burnt ? 0 : Math.min(glow, 1);
  if (level > 0) {
    c.globalAlpha = 0.16 * level;
    for (const radius of [24, 18, 13]) disc(c, '#ff7a55', x, y, Math.round(radius * (0.6 + level * 0.4)));
    c.globalAlpha = 1;
  }
  const body = burnt ? '#3a3f47' : level > 0.6 ? '#ff5a45' : level > 0.2 ? '#c23b30' : '#7d2a26';
  fill(c, '#c7ccd2', x - 1, y - 12, 2, 24);
  disc(c, '#0d1119', x, y, 9);
  disc(c, body, x, y, 8);
  fill(c, burnt ? '#59606a' : level > 0.6 ? '#ffe0c9' : '#e07b6c', x - 4, y - 5, 3, 3);
  if (burnt) {
    for (let i = 0; i < 3; i++) {
      const rise = (time * 14 + i * 9) % 27;
      disc(c, '#9aa2adaa', x + Math.round(Math.sin(rise / 4 + i) * 3), y - 10 - Math.round(rise), 2 + Math.round(rise / 12));
    }
  }
}

function wires(c: Brush, layout: Layout, powered: boolean, time: number): void {
  for (const points of layout.wires) {
    points.slice(1).forEach(([x, y], i) => {
      const [fromX, fromY] = points[i]!;
      const [left, top] = [Math.min(x, fromX), Math.min(y, fromY)];
      fill(c, '#0f3b2b', left - 1, top - 1, Math.abs(x - fromX) + 4, Math.abs(y - fromY) + 4);
      fill(c, '#d9a441', left, top, Math.abs(x - fromX) + 2, Math.abs(y - fromY) + 2);
    });
  }
  if (!powered) return;
  for (const points of layout.wires) {
    let travelled = 0;
    points.slice(1).forEach(([x, y], i) => {
      const [fromX, fromY] = points[i]!;
      const length = Math.abs(x - fromX) + Math.abs(y - fromY);
      for (let at = (((time * 40 - travelled) % 14) + 14) % 14; at < length; at += 14) {
        fill(c, '#fff6c2', fromX + ((x - fromX) * at) / length, fromY + ((y - fromY) * at) / length, 2, 2);
      }
      travelled += length;
    });
  }
}

/** Placa con el circuito montado, en las coordenadas de BOARD. */
export function drawBoard(c: Brush, circuit: Circuit, values: Readonly<Record<string, number>>, outcome: Outcome | null, time: number): void {
  const layout = LAYOUTS[circuit.drawing];
  c.save();
  c.translate(BOARD.x, BOARD.y);
  panel(c, 0, 0, BOARD.w, BOARD.h, '#1f6b4c');
  for (let x = 10; x < BOARD.w - 6; x += 8) for (let y = 9; y < BOARD.h - 6; y += 8) fill(c, '#17543b', x, y, 1, 1);
  for (const [x, y] of [[4, 4], [BOARD.w - 9, 4], [4, BOARD.h - 9], [BOARD.w - 9, BOARD.h - 9]] as const) {
    fill(c, '#c9a227', x, y, 5, 5);
    fill(c, '#0d1119', x + 1, y + 1, 3, 3);
  }

  const powered = outcome !== null;
  wires(c, layout, powered, time);
  if (layout.supply) battery(c, 30, 60, layout.supply);
  for (const slot of layout.slots) {
    const value = values[slot.key]!;
    const { label, options } = circuit.controls.find(({ key }) => key === slot.key)!;
    const name = options.find((option) => option.value === value)!.label;
    drawPart(c, slot, value, name);
    if (slot.kind === 'gate') centered(c, label, slot.x, slot.y + (slot.key === 's' ? -26 : 17), '#c9f2d8');
    else if (slot.vertical || slot.kind === 'capacitor') {
      text(c, label, slot.x + 14, slot.y - 9, '#c9f2d8');
      text(c, name, slot.x + 14, slot.y + 2);
    } else centered(c, `${label} ${name}`, slot.x + 6, slot.y + 11);
  }

  if (layout.lamp) {
    const { x, y, label } = layout.lamp;
    lamp(c, x, y, outcome?.glow ?? 0, label, time);
    if (label === 'LED') text(c, label, x + 14, y - 4, '#c9f2d8');
    else centered(c, label, x, 17, '#c9f2d8');
  }
  if (circuit.drawing === 'adder') {
    const row = outcome?.table?.[Math.floor(time) % 4];
    const pins = [['A', 28, 30, row?.[0]], ['B', 28, 84, row?.[1]], ['S', 220, 36, row?.[2]], ['C', 220, 78, row?.[3]]] as const;
    for (const [name, x, y, value] of pins) {
      disc(c, '#0d1119', x, y, 7);
      disc(c, value ? '#ff5a45' : '#5f2724', x, y, 6);
      text(c, name, x < 100 ? x - 20 : x + 11, y - 4, '#c9f2d8');
    }
  }
  c.restore();
}

/** Osciloscopio con la curva o la tabla de verdad del circuito. */
export function drawScope(c: Brush, outcome: Outcome | null, x: number, y: number, w: number, h: number): void {
  panel(c, x, y, w, h, '#59636f');
  const [left, top, width, height] = [x + 4, y + 4, w - 8, h - 8];
  fill(c, '#0a1a14', left, top, width, height);
  if (outcome?.table) {
    ['A', 'B', 'S', 'C'].forEach((title, i) => text(c, title, left + 6 + i * 20, top + 3, '#8fd8b0'));
    outcome.table.forEach((row, line) => {
      const [a, b, sum, carry] = row as [number, number, number, number];
      const color = a + b === carry * 2 + sum ? '#7dff9b' : '#ff8c7a';
      row.forEach((value, i) => text(c, String(value), left + 6 + i * 20, top + 15 + line * 11, color));
    });
    return;
  }
  for (let i = 1; i < 6; i++) {
    fill(c, '#143528', left + (width * i) / 6, top, 1, height);
    fill(c, '#143528', left, top + (height * i) / 6, width, 1);
  }
  const { curve } = outcome ?? {};
  if (!curve) {
    fill(c, '#2f8a5c', left, top + height / 2, width, 1);
    return;
  }
  const rowOf = (value: number) => top + Math.round((height - 4) * (1 - value)) + 1;
  let previous: number | null = null;
  for (let column = 0; column < width; column++) {
    const row = rowOf(curve.points[Math.round((column / (width - 1)) * (curve.points.length - 1))]!);
    const from = Math.min(row, previous ?? row);
    fill(c, '#7dff9b', left + column, from, 1, Math.abs(row - (previous ?? row)) + 2);
    previous = row;
  }
  const [targetX, targetY] = [left + Math.round(width * curve.target[0]), rowOf(curve.target[1])];
  fill(c, '#ffd866', targetX - 4, targetY, 9, 1);
  fill(c, '#ffd866', targetX, targetY - 4, 1, 9);
}
