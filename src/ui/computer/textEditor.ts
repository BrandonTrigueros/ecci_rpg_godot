import { compareOutput } from '../../game/grading.ts';
import type { Progress } from '../../game/progress.ts';
import { DEFAULT_FILES, TASKS } from '../../game/tasks.ts';
import { button, h } from '../dom.ts';
import { runC } from './runC.ts';

export const readFile = (progress: Progress, path: string): string => progress.state.files[path] ?? DEFAULT_FILES[path] ?? '';

/** Editor de texto; con archivos .c también compila, y prueba los que son tareas. */
export function createEditor(progress: Progress, path: string, openPage: (url: string) => void): HTMLElement {
  const task = TASKS.find(({ file }) => file === path);
  const gutter = h('pre', { className: 'gutter', ariaHidden: 'true' });
  const text = h('textarea', { value: readFile(progress, path), spellcheck: false, ariaLabel: path, wrap: 'off' });

  const numberLines = () => {
    gutter.textContent = text.value.split('\n').map((_, i) => i + 1).join('\n');
  };
  const save = () => {
    numberLines();
    progress.update((state) => { state.files[path] = text.value; });
  };
  text.addEventListener('input', save);
  text.addEventListener('scroll', () => { gutter.scrollTop = text.scrollTop; });
  text.addEventListener('keydown', (event) => {
    if (event.key === 's' && (event.ctrlKey || event.metaKey)) event.preventDefault();
    if (event.key !== 'Tab' || event.shiftKey) return;
    event.preventDefault();
    text.setRangeText('  ', text.selectionStart, text.selectionEnd, 'end');
    save();
  });
  numberLines();

  const body = h('div', { className: 'editor-text' }, gutter, text);
  if (!path.endsWith('.c')) return h('div', { className: 'editor' }, body, h('footer', {}, 'Se guarda solo al escribir.'));

  const input = h('input', { type: 'text', placeholder: 'Entrada para scanf, por ejemplo: 3 8', value: task?.tests[0]?.input.replace(/\n/g, ' ') ?? '' });
  const output = h('pre', { className: 'output' }, 'La salida del programa aparece aquí.');
  const show = (message: string, state: 'normal' | 'good' | 'bad' = 'normal') => {
    output.textContent = message;
    output.dataset.state = state;
  };

  const run = button('Ejecutar', async () => {
    toolbar.inert = true;
    show('Compilando...');
    const [result] = await runC(text.value, [input.value]);
    show(`${result!.output}${result!.error ? `\n${result!.error}` : '\n[El programa terminó]'}`.trimStart(), result!.error ? 'bad' : 'normal');
    toolbar.inert = false;
  });
  const toolbar = h('div', { className: 'editor-tools' }, run, input);

  if (task) {
    toolbar.append(
      button('Probar', async () => {
        toolbar.inert = true;
        show('Probando los ejemplos...');
        const results = await runC(text.value, task.tests.map((test) => test.input));
        toolbar.inert = false;
        for (const [i, { input: given, output: expected }] of task.tests.entries()) {
          const result = results[i]!;
          if (!result.error && compareOutput(result.output, expected, given) !== 'wrong') continue;
          const received = result.error ?? (result.output || '(nada)');
          show(`Ejemplo ${i + 1} de ${task.tests.length}\nEntrada:\n${given || '(ninguna)'}\nSe esperaba:\n${expected}\nSe obtuvo:\n${received}`, 'bad');
          return;
        }
        show('Cumple con los ejemplos. Imprímela y entrégasela a la profesora en el Laboratorio 101.', 'good');
      }, 'primary'),
      button('Teoría', () => openPage(task.theory)),
    );
  }
  return h('div', { className: 'editor' }, body, toolbar, output);
}
