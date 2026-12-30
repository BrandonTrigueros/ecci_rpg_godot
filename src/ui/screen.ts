import { element } from './element.ts';

export interface Screen {
  title: string;
  content: HTMLElement;
  dispose?: () => void;
}

const FADE_MS = 260;
const wait = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

/** Pantallas completas (computadora, impresora...): el juego se apaga a negro y aparece la otra. */
export class ScreenHost {
  private readonly root = element('screen');
  private current: Screen | null = null;
  private busy = false;

  constructor() {
    window.addEventListener('keydown', (event) => {
      if (event.code !== 'Escape' || !this.current) return;
      event.preventDefault();
      void this.close();
    });
  }

  isOpen(): boolean {
    return this.current !== null || this.busy;
  }

  async open(create: () => Screen): Promise<void> {
    if (this.isOpen()) return;
    this.busy = true;
    this.root.hidden = false;
    // Fuerza un fotograma en transparente para que la transición se vea.
    void this.root.offsetWidth;
    this.root.classList.add('dark');
    await wait(FADE_MS);

    const screen = create();
    const header = document.createElement('header');
    const title = document.createElement('h2');
    title.textContent = screen.title;
    const exit = document.createElement('button');
    exit.type = 'button';
    exit.textContent = 'Salir (Esc)';
    exit.addEventListener('click', () => void this.close());
    header.append(title, exit);
    this.root.replaceChildren(header, screen.content);
    this.root.classList.add('lit');
    this.current = screen;
    this.busy = false;
  }

  async close(): Promise<void> {
    if (!this.current || this.busy) return;
    this.busy = true;
    this.root.classList.remove('lit');
    await wait(FADE_MS);
    this.current.dispose?.();
    this.root.replaceChildren();
    this.current = null;
    this.root.classList.remove('dark');
    await wait(FADE_MS);
    this.root.hidden = true;
    this.busy = false;
  }
}
