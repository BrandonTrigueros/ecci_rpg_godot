import { PEOPLE, type PersonId } from '../game/characters.ts';
import { button, h } from './dom.ts';
import { element } from './element.ts';
import { Portrait } from './portrait.ts';

const CHARACTERS_PER_SECOND = 42;

/** Evita que la tecla que cierra el diálogo active también el menú o vuelva a abrirlo. */
function consume(event: KeyboardEvent): void {
  event.preventDefault();
  event.stopImmediatePropagation();
}

/** Conversación con la cara del personaje en grande. */
export class Dialogue {
  private readonly root = element('dialogue');
  private advance: (() => void) | null = null;
  private choosing = false;

  constructor() {
    window.addEventListener('keydown', (event) => {
      if (!this.isOpen()) return;
      if (this.choosing) {
        this.moveChoice(event);
        return;
      }
      if (!['KeyE', 'Enter', 'Space', 'Escape'].includes(event.code)) return;
      consume(event);
      if (!event.repeat) this.advance?.();
    });
    this.root.addEventListener('click', () => {
      if (!this.choosing) this.advance?.();
    });
  }

  isOpen(): boolean {
    return !this.root.hidden;
  }

  /** Muestra cada línea y luego las opciones; devuelve el índice elegido, o -1 si no había. */
  async talk(person: PersonId, lines: readonly string[], choices: readonly string[] = []): Promise<number> {
    const portrait = new Portrait(person);
    const text = h('p');
    const options = h('div', { className: 'choices' });
    const hint = h('small', {}, 'E: continuar');
    this.root.replaceChildren(
      h('div', { className: 'dialogue-face' }, portrait.canvas),
      h('div', { className: 'dialogue-box' }, h('strong', {}, PEOPLE[person].name), text, options, hint),
    );
    this.root.hidden = false;

    for (const [i, line] of lines.entries()) {
      await this.type(line, text, portrait);
      if (choices.length === 0 || i < lines.length - 1) await new Promise<void>((resolve) => { this.advance = resolve; });
    }

    let chosen = -1;
    if (choices.length > 0) {
      this.choosing = true;
      hint.textContent = '↑ ↓ y E: elegir';
      chosen = await new Promise<number>((resolve) => {
        options.append(...choices.map((choice, i) => button(choice, () => resolve(i))));
        (options.firstElementChild as HTMLElement).focus();
      });
      this.choosing = false;
    }
    this.advance = null;
    this.root.hidden = true;
    this.root.replaceChildren();
    return chosen;
  }

  /** Escribe letra por letra; avanzar durante la escritura la completa. */
  private type(line: string, target: HTMLElement, portrait: Portrait): Promise<void> {
    portrait.setTalking(true);
    const start = performance.now();
    return new Promise((resolve) => {
      let skipped = false;
      this.advance = () => { skipped = true; };
      const step = () => {
        const count = skipped ? line.length : Math.floor(((performance.now() - start) / 1000) * CHARACTERS_PER_SECOND);
        target.textContent = line.slice(0, count);
        if (count < line.length) {
          requestAnimationFrame(step);
          return;
        }
        portrait.setTalking(false);
        resolve();
      };
      step();
    });
  }

  private moveChoice(event: KeyboardEvent): void {
    const buttons = [...this.root.querySelectorAll<HTMLButtonElement>('.choices button')];
    const focused = buttons.indexOf(document.activeElement as HTMLButtonElement);
    const step = { ArrowDown: 1, KeyS: 1, ArrowUp: -1, KeyW: -1 }[event.code];
    if (step) {
      consume(event);
      buttons[(focused + step + buttons.length) % buttons.length]?.focus();
    } else if (event.code === 'KeyE' && !event.repeat) {
      consume(event);
      buttons[Math.max(focused, 0)]?.click();
    } else if (event.code === 'Escape') {
      consume(event);
      buttons.at(-1)?.click();
    }
  }
}
