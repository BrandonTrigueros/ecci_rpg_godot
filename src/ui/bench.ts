import { CIRCUITS, type Outcome } from '../game/circuits.ts';
import { money } from '../game/items.ts';
import type { Progress } from '../game/progress.ts';
import { BOARD, drawBoard, drawPart, drawScope, LAYOUTS } from './circuitDrawing.ts';
import { CHAR, fill, LINE, panel, paragraph, text, wrap } from './pixel/art.ts';
import { HEIGHT, PixelStage, WIDTH } from './pixel/stage.ts';
import type { Screen } from './screen.ts';

const METER = { x: 290, y: 4, w: 90, h: 96 };
const METER_COLUMNS = 10;

/** Banco de circuitos: se cambian piezas sobre la placa, se energiza y se mide con las fórmulas reales. */
export function createBench(progress: Progress): Screen {
  const solved = (id: string) => progress.state.circuits.includes(id);
  let circuit = CIRCUITS.find(({ id }) => !solved(id)) ?? CIRCUITS[0]!;
  let values: Record<string, number> = {};
  let outcome: Outcome | null = null;
  let picking: string | null = null;
  let reading = false;
  let message = { text: '', color: '#f3ead2' };
  let time = 0;

  const say = (value: string, color = '#f3ead2') => { message = { text: value, color }; };
  const show = (next: typeof circuit) => {
    circuit = next;
    values = Object.fromEntries(circuit.controls.map(({ key, options }) => [key, options[0]!.value]));
    outcome = null;
    picking = null;
    say('Toca una pieza de la placa para cambiarla y luego energiza.');
  };
  const power = () => {
    if (outcome) {
      outcome = null;
      say('Circuito apagado.');
      return;
    }
    outcome = circuit.evaluate(values);
    const first = outcome.solved && progress.solveCircuit(circuit.id, circuit.reward);
    say(outcome.message + (first ? ` Ganaste ${money(circuit.reward)}.` : ''), outcome.solved ? '#8dffb0' : '#ffb09f');
  };
  show(circuit);

  const drawPicker = (stage: PixelStage) => {
    const { c } = stage;
    const { key, label, options } = circuit.controls.find((control) => control.key === picking)!;
    const slot = LAYOUTS[circuit.drawing].slots.find((candidate) => candidate.key === key)!;
    stage.cover();
    const rows = Math.ceil(options.length / 2);
    const [x, y, w] = [52, 46, 280];
    panel(c, x, y, w, 26 + rows * 27, '#6b4a2f');
    text(c, `Gaveta de ${label}`, x + 8, y + 7, '#ffe6b0');
    stage.button('X', x + w - 20, y + 4, 15, 14, () => { picking = null; }, '#a33b34');
    options.forEach((option, i) => {
      const [left, top] = [x + 6 + (i % 2) * 135, y + 22 + Math.floor(i / 2) * 27];
      const { hover } = stage.hotspot(option.label, left, top, 132, 25, () => {
        values[key] = option.value;
        picking = null;
        outcome = null;
        say(`${label}: ${option.label}. Falta energizar.`);
      });
      panel(c, left, top, 132, 25, values[key] === option.value ? '#a87b3f' : hover ? '#8a633f' : '#4c3422', true);
      drawPart(c, { ...slot, vertical: false, x: left + 30, y: top + 12 }, option.value, option.label);
      if (slot.kind !== 'gate') text(c, option.label, left + 64, top + 9);
    });
  };

  const draw = (stage: PixelStage, dt: number) => {
    const { c } = stage;
    time += dt;
    fill(c, '#7a5233', 0, 0, WIDTH, HEIGHT);
    for (let y = 0; y < HEIGHT; y += 18) {
      fill(c, '#66432a', 0, y, WIDTH, 1);
      for (let x = (y * 7) % 60; x < WIDTH; x += 90) fill(c, '#6e4a2e', x, y + 8, 34, 1);
    }

    CIRCUITS.forEach((candidate, i) => {
      const y = 4 + i * 27;
      const { hover } = stage.hotspot(candidate.title, 4, y, 24, 24, () => show(candidate));
      panel(c, 4, y, 24, 24, candidate === circuit ? '#e0a33f' : hover ? '#46607c' : '#2f4359', candidate === circuit);
      text(c, String(i + 1), 12, y + 8, candidate === circuit ? '#2a1a08' : '#f3ead2');
      if (solved(candidate.id)) fill(c, '#7dff9b', 20, y + 3, 5, 5);
    });
    stage.button('?', 4, 174, 24, 24, () => { reading = true; }, '#3d5f96');

    panel(c, BOARD.x, 2, BOARD.w, 49, '#efe6cc');
    text(c, circuit.title, BOARD.x + 5, 6, '#7a2f1f');
    paragraph(c, circuit.goal, BOARD.x + 5, 16, 30, '#2a2f3a', 4);

    const { slots } = LAYOUTS[circuit.drawing];
    drawBoard(c, circuit, values, outcome, time);
    for (const { key, x, y, vertical } of slots) {
      const [w, tall] = vertical ? [28, 50] : [56, 28];
      const [left, top] = [BOARD.x + x - w / 2, BOARD.y + y - tall / 2];
      const { hover } = stage.hotspot(`Cambiar ${circuit.controls.find((control) => control.key === key)!.label}`, left, top, w, tall, () => { picking = key; });
      if (!hover && (outcome || Math.floor(time * 2) % 2)) continue;
      const color = hover ? '#fff3b8' : '#fff3b880';
      for (const [cx, cy, dx, dy] of [[left, top, 1, 1], [left + w - 1, top, -1, 1], [left, top + tall - 1, 1, -1], [left + w - 1, top + tall - 1, -1, -1]] as const) {
        fill(c, color, dx > 0 ? cx : cx - 4, cy, 5, 1);
        fill(c, color, cx, dy > 0 ? cy : cy - 4, 1, 5);
      }
    }

    panel(c, METER.x, METER.y, METER.w, METER.h, '#d9a92c');
    fill(c, '#26331f', METER.x + 4, METER.y + 4, METER.w - 8, METER.h - 14);
    fill(c, '#a9c48a', METER.x + 5, METER.y + 5, METER.w - 10, METER.h - 16);
    const visible = outcome ?? (progress.count('calculadora') > 0 ? circuit.evaluate(values) : null);
    const lines = visible?.readings.flatMap(({ label, value }) =>
      label.length + value.length < METER_COLUMNS ? [`${label} ${value}`] : [...wrap(label, METER_COLUMNS), value.padStart(METER_COLUMNS)],
    ) ?? ['---'];
    lines.forEach((line, i) => text(c, line, METER.x + 5, METER.y + 8 + i * LINE, '#1b2614'));
    fill(c, '#a33b34', METER.x + 20, METER.y + METER.h - 7, 6, 4);
    fill(c, '#1d2230', METER.x + METER.w - 26, METER.y + METER.h - 7, 6, 4);

    drawScope(c, outcome, METER.x, 104, METER.w, 67);

    panel(c, BOARD.x, 174, BOARD.w, 38, '#141d2a');
    paragraph(c, message.text, BOARD.x + 5, 177, Math.floor((BOARD.w - 8) / CHAR), message.color, 3);

    stage.primary = 'Interruptor';
    const { hover } = stage.hotspot('Interruptor', METER.x, 174, METER.w, 38, power);
    panel(c, METER.x, 174, METER.w, 38, hover ? '#525c69' : '#434c58');
    text(c, 'ON', METER.x + 8, 180, outcome ? '#7dff9b' : '#8a94a1');
    text(c, 'OFF', METER.x + 8, 197, outcome ? '#8a94a1' : '#ff9d8f');
    panel(c, METER.x + 48, 178, 26, 30, '#20262f', true);
    panel(c, METER.x + 51, outcome ? 180 : 193, 20, 13, outcome ? '#3fbf72' : '#c4483d');

    if (picking) drawPicker(stage);
    if (reading) {
      stage.cover();
      panel(c, 52, 40, 280, 120, '#efe6cc');
      text(c, 'Teoría', 62, 48, '#7a2f1f');
      paragraph(c, circuit.theory, 62, 62, 32, '#2a2f3a', 9);
      stage.button('Cerrar', 250, 138, 74, 16, () => { reading = false; });
    }
  };

  const stage = new PixelStage('Banco de circuitos', draw);
  return { title: 'Banco de circuitos', content: stage.root, dispose: () => stage.dispose() };
}
