import type { Progress } from '../../game/progress.ts';
import { DEFAULT_FILES, TASKS } from '../../game/tasks.ts';
import type { Screen } from '../screen.ts';
import { button, h } from '../dom.ts';
import { createBrowser } from './browser.ts';
import { Desktop, shortcut } from './desktop.ts';
import { createEditor } from './textEditor.ts';

const VALID_NAME = /^[\w-]{1,24}\.(txt|c)$/;
const FOLDERS = ['tareas', 'documentos'] as const;
type Folder = (typeof FOLDERS)[number];

export function createComputer(progress: Progress, exit: () => void): Screen {
  let browser: ReturnType<typeof createBrowser> | null = null;
  const openBrowser = (url?: string) => {
    desktop.open('navegador', 'Navegador ECCI', 'globe', () => (browser = createBrowser(progress)).root);
    if (url) browser?.visit(url);
  };
  const openFile = (path: string) =>
    desktop.open(path, path.slice(path.indexOf('/') + 1), path.endsWith('.c') ? 'code' : 'text', () => createEditor(progress, path, openBrowser));

  const createExplorer = (): HTMLElement => {
    const root = h('div', { className: 'explorer' });
    const show = (folder: Folder | null, notice = '') => {
      const address = h('div', { className: 'explorer-bar' },
        ...(folder ? [button('Atrás', () => show(null))] : []),
        h('span', {}, `C:\\ECCI${folder ? `\\${folder}` : ''}`));
      const items = h('div', { className: 'explorer-items' });
      if (!folder) {
        items.append(...FOLDERS.map((name) => shortcut({ label: name, icon: 'folder', open: () => show(name) })));
        root.replaceChildren(address, items);
        return;
      }

      const paths = [...new Set([...Object.keys(DEFAULT_FILES), ...Object.keys(progress.state.files)])].sort();
      for (const path of paths.filter((candidate) => candidate.startsWith(`${folder}/`))) {
        const task = TASKS.find(({ file }) => file === path);
        const grade = task && progress.state.grades[task.id];
        const status = grade !== undefined ? `nota ${grade}` : task && progress.state.tasks.includes(task.id) ? 'aprobada' : '';
        const entry = shortcut({ label: path.slice(folder.length + 1), icon: path.endsWith('.c') ? 'code' : 'text', open: () => openFile(path) }, status);
        items.append(entry);
        if (path in DEFAULT_FILES) continue;
        items.append(button('Borrar', () => {
          progress.update((state) => { delete state.files[path]; });
          show(folder);
        }));
      }
      root.replaceChildren(address, items);
      if (folder === 'documentos') root.append(createForm(notice, show));
    };
    show(null);
    return root;
  };

  const createForm = (notice: string, show: (folder: Folder, notice?: string) => void): HTMLElement => {
    const name = h('input', { type: 'text', placeholder: 'nuevo.txt o nuevo.c', maxLength: 26, ariaLabel: 'Nombre del archivo nuevo' });
    const create = () => {
      const path = `documentos/${name.value.trim()}`;
      const taken = path in progress.state.files || path in DEFAULT_FILES;
      if (taken || !VALID_NAME.test(name.value.trim())) {
        show('documentos', taken ? 'Ya existe.' : 'Usa letras, números o guiones y termina en .txt o .c');
        return;
      }
      progress.update((state) => { state.files[path] = path.endsWith('.c') ? '#include <stdio.h>\n\nint main() {\n\n  return 0;\n}\n' : ''; });
      show('documentos');
      openFile(path);
    };
    name.addEventListener('keydown', (event) => { if (event.key === 'Enter') create(); });
    return h('div', { className: 'explorer-new' }, name, button('Crear', create), h('small', {}, notice));
  };

  const desktop = new Desktop(
    [
      { label: 'Mis archivos', icon: 'computer', open: () => desktop.open('explorador', 'Mis archivos', 'folder', createExplorer) },
      { label: 'Navegador', icon: 'globe', open: () => openBrowser() },
      { label: 'Notas', icon: 'text', open: () => openFile('documentos/notas.txt') },
    ],
    exit,
  );
  return { title: 'Computadora', content: desktop.root, dispose: () => desktop.dispose() };
}
