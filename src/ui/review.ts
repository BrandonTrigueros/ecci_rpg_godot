import { PASSING_GRADE, type Review } from '../game/grading.ts';
import { money } from '../game/items.ts';
import type { Task } from '../game/tasks.ts';
import { centered, fill, panel, paragraph, text } from './pixel/art.ts';
import { HEIGHT, PixelStage, WIDTH } from './pixel/stage.ts';
import { Portrait } from './portrait.ts';
import type { Screen } from './screen.ts';

const COMMENT_SECONDS = 3;
const MARKS = {
  right: { rows: ['......g', '.....gg', 'g...gg.', 'gg.gg..', '.ggg...', '..g....'], color: '#2f8a4f' },
  format: { rows: ['.......', '.gg..g.', 'g..gg..', '.......', '.......', '.......'], color: '#c07a1e' },
  wrong: { rows: ['g....g', '.g..g.', '..gg..', '..gg..', '.g..g.', 'g....g'], color: '#c0392b' },
};

const oneLine = (value: string) => value.trim().replace(/\s*\n\s*/g, ' / ') || '(ninguna)';

/** Hoja corregida por la profesora, con cada caso, lo que buscaba en el código y la nota. */
export function createReview(task: Task, review: Review, payment: number): Screen {
  const portrait = new Portrait('profesora');
  portrait.setTalking(true);
  let selected = Math.max(review.cases.findIndex(({ verdict }) => verdict === 'wrong'), 0);
  let time = 0;

  const mark = (stage: PixelStage, verdict: keyof typeof MARKS, x: number, y: number) => {
    const { rows, color } = MARKS[verdict];
    rows.forEach((row, dy) => [...row].forEach((pixel, dx) => { if (pixel === 'g') fill(stage.c, color, x + dx, y + dy, 1, 1); }));
  };

  const draw = (stage: PixelStage, dt: number) => {
    const { c } = stage;
    if (time < COMMENT_SECONDS && time + dt >= COMMENT_SECONDS) portrait.setTalking(false);
    time += dt;
    fill(c, '#7a5233', 0, 0, WIDTH, HEIGHT);
    for (let y = 0; y < HEIGHT; y += 18) fill(c, '#66432a', 0, y, WIDTH, 1);

    fill(c, '#4a301d', 9, 7, 236, 206);
    panel(c, 6, 4, 236, 206, '#f6f1e2');
    text(c, task.title, 14, 10, '#23437a');
    fill(c, '#e6a9a0', 12, 20, 224, 1);
    review.cases.forEach(({ input, verdict }, i) => {
      const y = 24 + i * 11;
      const { hover } = stage.hotspot(`Caso ${i + 1}`, 12, y - 1, 224, 11, () => { selected = i; });
      if (i === selected || hover) fill(c, i === selected ? '#dfe6c8' : '#ece6d0', 12, y - 1, 224, 11);
      mark(stage, verdict, 16, y + 1);
      text(c, `Caso ${i + 1}: ${oneLine(input)}`.slice(0, 25), 30, y, '#2a2f3a');
    });

    const shown = review.cases[selected]!;
    let y = 28 + review.cases.length * 11;
    text(c, `Esperaba: ${oneLine(shown.expected)}`.slice(0, 27), 14, y, '#2f8a4f');
    text(c, `Imprimió: ${oneLine(shown.received)}`.slice(0, 27), 14, y + 10, shown.verdict === 'wrong' ? '#c0392b' : '#2a2f3a');
    y += 24;
    fill(c, '#e6a9a0', 12, y - 3, 224, 1);
    for (const { label, met } of review.skills) {
      mark(stage, met ? 'right' : 'wrong', 16, y + 1);
      y = paragraph(c, label, 30, y, 25, '#2a2f3a', 2) + 1;
    }

    panel(c, 250, 4, 68, 68, '#3d5871');
    c.drawImage(portrait.canvas, 252, 6, 64, 64);
    const passed = review.grade >= PASSING_GRADE;
    const color = passed ? '#8dffb0' : '#ff9d8f';
    panel(c, 322, 4, 58, 68, '#141d2a');
    centered(c, 'NOTA', 351, 12, '#c3cedb');
    c.save();
    c.translate(351, 28);
    c.scale(2, 2);
    centered(c, String(review.grade), 0, 0, color);
    c.restore();
    centered(c, passed ? 'Aprobó' : 'Repite', 351, 56, color);

    panel(c, 250, 76, 130, 38, '#1d2b3c');
    text(c, `Salida   ${review.output}/60`, 256, 80);
    text(c, `Código   ${review.implementation}/30`, 256, 91);
    text(c, `Papel    ${review.presentation}/10`, 256, 102);

    panel(c, 250, 118, 130, 92, '#141d2a');
    const visible = review.comment.slice(0, Math.floor(time * 45));
    paragraph(c, visible, 255, 123, 15, '#f3ead2', payment > 0 ? 7 : 8);
    if (payment > 0) text(c, `Beca +${money(payment)}`, 255, 198, '#ffdf9a');
  };

  const stage = new PixelStage('Revisión de la profesora', draw);
  return {
    title: 'Tarea revisada',
    content: stage.root,
    dispose: () => {
      stage.dispose();
      portrait.setTalking(false);
    },
  };
}
