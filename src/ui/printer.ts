import type { Progress } from '../game/progress.ts';
import { DEFAULT_FILES } from '../game/tasks.ts';
import { readFile } from './computer/textEditor.ts';
import { type Brush, centered, fill, panel, paragraph, text } from './pixel/art.ts';
import { HEIGHT, PixelStage, WIDTH } from './pixel/stage.ts';
import type { Screen } from './screen.ts';

const PRESSURE_SECONDS = 6;
const JAM_QUALITY = 35;
/** Zona verde del rodillo, de 0 a 1. */
const ZONE = { min: 0.45, max: 0.7 };
const PAPER = { w: 70, h: 88 };
const PRINT_ROWS = 25;
const FILES_PER_PAGE = 11;
const MACHINE_X = 220;

type Phase =
  | { name: 'idle' }
  | { name: 'align'; time: number }
  | { name: 'press'; skew: number; time: number; level: number; speed: number; good: number; history: boolean[] };

const swing = (time: number) => Math.sin(time * 2.6);

/** Minijuego: centrar la hoja y mantener la presión del rodillo mientras se imprime. */
export function createPrinter(progress: Progress): Screen {
  const files = [...new Set([...Object.keys(DEFAULT_FILES), ...Object.keys(progress.state.files)])].sort((a, b) => b.localeCompare(a));
  let file = files[0]!;
  let page = 0;
  let phase: Phase = { name: 'idle' };
  let paper: { skew: number; rows: boolean[]; quality: number } | null = null;
  let message = 'Elige un documento de la lista y pulsa IMPRIMIR.';

  const start = () => {
    if (progress.state.sheets === 0) {
      message = 'No hay hojas. Se compran en la tienda del segundo piso.';
      return;
    }
    progress.update((state) => { state.sheets--; });
    paper = null;
    phase = { name: 'align', time: 0 };
    message = 'Haz clic o pulsa Espacio cuando la hoja quede dentro del marco verde.';
  };
  const drop = () => {
    if (phase.name !== 'align') return;
    phase = { name: 'press', skew: swing(phase.time), time: 0, level: 0.5, speed: 0, good: 0, history: [] };
    message = 'Mantén pulsado para subir la presión y suelta para bajarla. ¡Zona verde!';
  };
  const finish = ({ skew, good, history }: Extract<Phase, { name: 'press' }>) => {
    const quality = Math.round(100 * (0.35 * (1 - Math.abs(skew)) + 0.65 * (good / PRESSURE_SECONDS)));
    phase = { name: 'idle' };
    paper = { skew, rows: history, quality };
    const left = `Quedan ${progress.state.sheets} hojas.`;
    if (quality < JAM_QUALITY) {
      message = `Calidad ${quality} %: la hoja se atascó. ${left}`;
      return;
    }
    progress.update((state) => { state.prints.push({ file, quality, code: readFile(progress, file) }); });
    message = `Impresa con ${quality} % de calidad. ${left}`;
  };

  const advance = (dt: number, holding: boolean) => {
    if (phase.name === 'align') phase.time += dt;
    if (phase.name !== 'press') return;
    phase.time += dt;
    phase.speed += ((holding ? 1.7 : -1.7) + Math.sin(phase.time * 3.1) * 0.5) * dt;
    phase.level += phase.speed * dt;
    if (phase.level < 0 || phase.level > 1) {
      phase.level = Math.min(Math.max(phase.level, 0), 1);
      phase.speed = 0;
    }
    const good = phase.level >= ZONE.min && phase.level <= ZONE.max;
    if (good) phase.good += dt;
    if (phase.history.length < (phase.time / PRESSURE_SECONDS) * PRINT_ROWS) phase.history.push(good);
    if (phase.time >= PRESSURE_SECONDS) finish(phase);
  };

  /** Hoja con el código en miniatura: cada letra es un píxel. */
  const drawSheet = (c: Brush, x: number, y: number, rows: readonly boolean[], skew: number, visible = PAPER.h) => {
    fill(c, '#0d1119', x - 1, y, PAPER.w + 2, visible);
    fill(c, '#f6f1e2', x, y, PAPER.w, visible - 1);
    const lines = readFile(progress, file).split('\n');
    rows.forEach((good, i) => {
      const top = 5 + i * 3;
      if (top > visible - 4) return;
      [...(lines[i] ?? '').slice(0, 58)].forEach((char, column) => {
        const slant = Math.round((column / 58) * skew * 4);
        if (char !== ' ') fill(c, good ? '#2a3140' : '#b9bcb8', x + 6 + column, y + top + slant, 1, good ? 2 : 1);
      });
    });
  };

  const drawFiles = (stage: PixelStage) => {
    const { c } = stage;
    panel(c, 4, 6, 118, 152, '#8a5f3a');
    fill(c, '#f3ead2', 9, 16, 108, 137);
    panel(c, 42, 2, 42, 12, '#a9b4c2');
    const pages = Math.ceil(files.length / FILES_PER_PAGE);
    files.slice(page * FILES_PER_PAGE, (page + 1) * FILES_PER_PAGE).forEach((path, i) => {
      const y = 20 + i * 11;
      const { hover } = stage.hotspot(path, 10, y - 2, 106, 11, () => {
        if (phase.name !== 'idle') return;
        file = path;
        paper = null;
      });
      if (path === file || hover) fill(c, path === file ? '#2f5d8c' : '#d9cba6', 10, y - 2, 106, 11);
      text(c, path.slice(path.indexOf('/') + 1, path.indexOf('/') + 14), 12, y, path === file ? '#ffffff' : '#2a2f3a');
    });
    if (pages > 1) stage.button(`Más ${page + 1}/${pages}`, 26, 140, 72, 13, () => { page = (page + 1) % pages; }, '#6b7686');
  };

  const drawMachine = (stage: PixelStage) => {
    const { c } = stage;
    const left = MACHINE_X - 80;
    // Bandeja de entrada con la hoja que se balancea.
    fill(c, '#0d1119', left + 24, 52, 112, 14);
    fill(c, '#39424e', left + 25, 53, 110, 12);
    if (phase.name === 'align') {
      const offset = swing(phase.time) * 62;
      drawSheet(c, MACHINE_X - PAPER.w / 2 + offset, 8, [], 0, 54);
      const color = Math.abs(offset) < 6 ? '#7dff9b' : '#4fbf8b';
      for (const x of [MACHINE_X - PAPER.w / 2 - 3, MACHINE_X + PAPER.w / 2 + 1]) fill(c, color, x, 6, 2, 56);
      fill(c, color, MACHINE_X - PAPER.w / 2 - 3, 6, PAPER.w + 6, 2);
    }

    panel(c, left, 62, 160, 62, '#c9d0d6');
    fill(c, '#e4e9ec', left + 2, 64, 156, 5);
    fill(c, '#9aa4ae', left + 2, 112, 156, 10);
    panel(c, left + 8, 72, 84, 24, '#26331f', true);
    text(c, phase.name === 'press' ? 'IMPRIME' : phase.name === 'align' ? 'CENTRA' : 'LISTA', left + 12, 75, '#b7e08a');
    text(c, `HOJAS ${progress.state.sheets}`, left + 12, 85, '#b7e08a');
    const busy = phase.name !== 'idle';
    fill(c, busy ? '#ffb35c' : '#6fe08f', left + 98, 74, 5, 5);
    if (busy) {
      panel(c, left + 84, 100, 72, 12, '#7b8590', true);
    } else {
      stage.primary = 'IMPRIMIR';
      stage.button('IMPRIMIR', left + 84, 98, 72, 15, start, '#2f7d5d');
    }

    // La hoja sale por delante mientras se imprime.
    fill(c, '#0d1119', left + 34, 116, 92, 6);
    if (phase.name === 'press') {
      const shake = Math.round(Math.sin(phase.time * 40) * 0.6);
      drawSheet(c, MACHINE_X - PAPER.w / 2 + shake, 119, phase.history, phase.skew, Math.max((phase.time / PRESSURE_SECONDS) * 55, 3));
    } else if (paper) {
      drawSheet(c, MACHINE_X - PAPER.w / 2, 119, paper.rows, paper.skew, 55);
      const stamp = paper.quality >= 80 ? '#2f8a4f' : paper.quality >= JAM_QUALITY ? '#c07a1e' : '#c0392b';
      panel(c, MACHINE_X + 14, 132, 44, 16, '#f6f1e2');
      centered(c, `${paper.quality}%`, MACHINE_X + 36, 136, stamp);
    }
  };

  const drawGauge = (c: Brush) => {
    panel(c, 330, 20, 40, 132, '#59636f');
    fill(c, '#0c131b', 338, 28, 14, 112);
    const rowOf = (level: number) => 140 - level * 112;
    fill(c, '#a33b34', 338, 28, 14, rowOf(ZONE.max) - 28);
    fill(c, '#3f9e6d', 338, rowOf(ZONE.max), 14, rowOf(ZONE.min) - rowOf(ZONE.max));
    fill(c, '#3f5f8c', 338, rowOf(ZONE.min), 14, 140 - rowOf(ZONE.min));
    for (let i = 0; i <= 8; i++) fill(c, '#c7ccd2', 354, 28 + i * 14, i % 4 ? 3 : 6, 1);
    const needle = rowOf(phase.name === 'press' ? phase.level : 0);
    fill(c, '#0d1119', 335, needle - 2, 22, 5);
    fill(c, '#ffd866', 336, needle - 1, 20, 3);
  };

  const draw = (stage: PixelStage, dt: number) => {
    const { c } = stage;
    fill(c, '#54708a', 0, 0, WIDTH, HEIGHT);
    for (let x = 0; x < WIDTH; x += 32) fill(c, '#4c6780', x, 0, 1, 150);
    fill(c, '#3a2b22', 0, 148, WIDTH, HEIGHT - 148);
    fill(c, '#8a6242', 0, 150, WIDTH, HEIGHT - 150);
    fill(c, '#a37a55', 0, 150, WIDTH, 3);

    drawFiles(stage);
    drawMachine(stage);
    drawGauge(c);
    panel(c, 4, 178, WIDTH - 8, 34, '#141d2a');
    paragraph(c, message, 10, 183, 45, '#f3ead2', 2);

    let holding = false;
    if (phase.name !== 'idle') {
      // Durante la partida toda la pantalla es un solo botón.
      stage.primary = 'Rodillo';
      ({ held: holding } = stage.hotspot('Rodillo', 0, 0, WIDTH, HEIGHT, drop));
    }
    advance(dt, holding);
  };

  const stage = new PixelStage('Impresora', draw);
  return { title: 'Impresora', content: stage.root, dispose: () => stage.dispose() };
}
