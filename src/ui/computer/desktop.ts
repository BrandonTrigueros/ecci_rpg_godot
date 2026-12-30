import { button, h } from '../dom.ts';
import { icon, type IconId, pointerCursor, wallpaper } from './xpArt.ts';

/** Tamaño mínimo del escritorio antes de ampliarlo. */
const LOGICAL = { width: 620, height: 390 };

export interface Shortcut {
  label: string;
  icon: IconId;
  open: () => void;
}

interface OpenWindow {
  frame: HTMLElement;
  task: HTMLButtonElement;
}

/** Icono que se selecciona con un clic y se abre con dos, o con Enter. */
export function shortcut({ label, icon: id, open }: Shortcut, detail?: string): HTMLButtonElement {
  const entry = h('button', { type: 'button', className: 'xp-shortcut' }, icon(id), h('span', {}, label));
  if (detail) entry.append(h('small', {}, detail));
  entry.addEventListener('click', (event) => { if (event.detail === 0) open(); });
  entry.addEventListener('dblclick', open);
  return entry;
}

/** Escritorio pixelado con ventanas, barra de tareas y menú Inicio. */
export class Desktop {
  readonly root = h('div', { className: 'monitor' });
  private readonly surface = h('div', { className: 'desktop' });
  private readonly tasks = h('div', { className: 'xp-tasks' });
  private readonly clock = h('span', { className: 'xp-clock' });
  private readonly windows = new Map<string, OpenWindow>();
  private readonly timer: number;
  private readonly observer: ResizeObserver;
  private scale = 1;
  private top = 1;

  constructor(shortcuts: readonly Shortcut[], shutDown: () => void) {
    this.surface.style.backgroundImage = `url(${wallpaper()})`;
    const menu = h('nav', { className: 'xp-menu', hidden: true },
      h('strong', {}, 'Estudiante ECCI'),
      ...shortcuts.map(({ label, icon: id, open }) => h('button', { type: 'button', onclick: open }, icon(id), label)),
      button('Apagar', shutDown, 'xp-off'),
    );
    const start = h('button', { type: 'button', className: 'xp-start' }, 'Inicio');
    start.addEventListener('click', (event) => {
      event.stopPropagation();
      menu.hidden = !menu.hidden;
    });
    this.surface.addEventListener('click', () => { menu.hidden = true; });
    this.surface.append(
      h('div', { className: 'xp-icons' }, ...shortcuts.map((item) => shortcut(item))),
      menu,
      h('footer', { className: 'xp-bar' }, start, this.tasks, this.clock),
    );
    this.root.append(this.surface);

    const tick = () => { this.clock.textContent = new Date().toLocaleTimeString('es-CR', { hour: '2-digit', minute: '2-digit' }); };
    tick();
    this.timer = window.setInterval(tick, 5000);
    this.observer = new ResizeObserver(() => this.fit());
    this.observer.observe(this.root);
  }

  /** Abre una ventana o trae al frente la que ya tenía ese ID. */
  open(id: string, title: string, iconId: IconId, create: () => HTMLElement): void {
    const existing = this.windows.get(id);
    if (existing) {
      this.raise(existing);
      return;
    }
    const minimize = h('button', { type: 'button', textContent: '_', ariaLabel: `Minimizar ${title}` });
    const close = h('button', { type: 'button', textContent: '×', className: 'xp-close', ariaLabel: `Cerrar ${title}` });
    const bar = h('div', { className: 'window-bar' }, icon(iconId), h('span', {}, title), minimize, close);
    const frame = h('section', { className: 'window' }, bar, create());
    const task = h('button', { type: 'button', title }, icon(iconId), h('span', {}, title));
    const entry = { frame, task };
    const step = (this.windows.size % 5) * 18;
    frame.style.left = `${96 + step}px`;
    frame.style.top = `${8 + step}px`;
    frame.addEventListener('pointerdown', () => this.raise(entry));
    minimize.addEventListener('click', () => { frame.hidden = true; });
    close.addEventListener('click', () => {
      frame.remove();
      task.remove();
      this.windows.delete(id);
    });
    task.addEventListener('click', () => this.raise(entry));
    this.enableDrag(frame, bar);
    this.windows.set(id, entry);
    this.surface.append(frame);
    this.tasks.append(task);
    this.raise(entry);
  }

  dispose(): void {
    clearInterval(this.timer);
    this.observer.disconnect();
  }

  private fit(): void {
    const { clientWidth, clientHeight } = this.root;
    this.scale = Math.max(1, Math.floor(Math.min(clientWidth / LOGICAL.width, clientHeight / LOGICAL.height) * 2) / 2);
    this.surface.style.width = `${clientWidth / this.scale}px`;
    this.surface.style.height = `${clientHeight / this.scale}px`;
    this.surface.style.transform = `scale(${this.scale})`;
    this.surface.style.cursor = pointerCursor(Math.max(1, Math.round(this.scale)));
  }

  private raise({ frame, task }: OpenWindow): void {
    frame.hidden = false;
    frame.style.zIndex = String(++this.top);
    for (const other of this.windows.values()) other.task.setAttribute('aria-pressed', String(other.task === task));
  }

  private enableDrag(frame: HTMLElement, bar: HTMLElement): void {
    bar.addEventListener('pointerdown', (event) => {
      if ((event.target as Element).closest('button')) return;
      bar.setPointerCapture(event.pointerId);
      const [grabX, grabY] = [event.clientX / this.scale - frame.offsetLeft, event.clientY / this.scale - frame.offsetTop];
      const move = ({ clientX, clientY }: PointerEvent) => {
        const { clientWidth, clientHeight } = this.surface;
        frame.style.left = `${Math.min(Math.max(clientX / this.scale - grabX, 60 - frame.offsetWidth), clientWidth - 60)}px`;
        frame.style.top = `${Math.min(Math.max(clientY / this.scale - grabY, 0), clientHeight - 60)}px`;
      };
      bar.addEventListener('pointermove', move);
      bar.addEventListener('lostpointercapture', () => bar.removeEventListener('pointermove', move), { once: true });
    });
  }
}
