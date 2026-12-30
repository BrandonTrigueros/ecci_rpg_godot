import { CHARACTER_IDS, CHARACTERS, type CharacterId } from '../game/characters.ts';

export function createCharacterMenu(list: HTMLElement, onSelect: (id: CharacterId) => void) {
  const options = CHARACTER_IDS.map((id) => {
    const portrait = document.createElement('span');
    portrait.className = 'portrait';
    portrait.style.backgroundImage = `url(${CHARACTERS[id].sprite})`;

    const option = document.createElement('button');
    option.type = 'button';
    option.append(portrait, CHARACTERS[id].name);
    option.addEventListener('click', () => onSelect(id));
    return { id, option };
  });
  list.append(...options.map(({ option }) => option));

  list.addEventListener('keydown', (event) => {
    const step = event.code === 'ArrowRight' ? 1 : event.code === 'ArrowLeft' ? -1 : 0;
    if (step === 0) return;
    event.preventDefault();
    const focused = options.findIndex(({ option }) => option === document.activeElement);
    options[(focused + step + options.length) % options.length]!.option.focus();
  });

  return {
    /** Marca el personaje actual y le da el foco. */
    focus(current: CharacterId): void {
      for (const { id, option } of options) {
        option.setAttribute('aria-pressed', String(id === current));
        if (id === current) option.focus();
      }
    },
  };
}
