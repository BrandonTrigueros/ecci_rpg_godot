import type { CharacterId } from '../game/characters.ts';
import type { CameraMode, Graphics } from '../game/settings.ts';
import { createCharacterMenu } from './characterMenu.ts';
import { element } from './element.ts';

const SAME_PRESS_MS = 200;

interface Options {
  currentCharacter: () => CharacterId;
  startGame: (id: CharacterId) => void;
  resetGame: () => void;
  cameraMode: () => CameraMode;
  setCameraMode: (mode: CameraMode) => void;
  graphics: () => Graphics;
  /** Termina cuando las texturas están listas. */
  setGraphics: (graphics: Graphics) => Promise<void>;
  canOpen: () => boolean;
}

export function createOptionsMenu({ currentCharacter, startGame, resetGame, cameraMode, setCameraMode, graphics, setGraphics, canOpen }: Options) {
  const dialog = element('options-menu') as HTMLDialogElement;
  const main = element('options-main');
  const characters = element('options-characters');
  const newGame = element('options-new-game');
  const camera = element('change-camera');
  const look = element('change-graphics') as HTMLButtonElement;
  let opener = element('change-character');

  const characterMenu = createCharacterMenu(element('character-list'), (id) => {
    dialog.close();
    startGame(id);
  });

  const showMain = () => {
    main.hidden = false;
    characters.hidden = true;
    newGame.hidden = true;
    camera.textContent = `Cámara: ${cameraMode() === 'first' ? 'primera persona' : 'desde arriba'}`;
    if (!look.disabled) look.textContent = `Gráficos: ${graphics() === 'real' ? 'realistas' : 'clásicos'}`;
  };
  const goBack = () => {
    showMain();
    opener.focus();
  };
  const show = (section: HTMLElement, from: HTMLElement) => {
    opener = from;
    main.hidden = true;
    section.hidden = false;
  };

  element('change-character').addEventListener('click', () => {
    show(characters, element('change-character'));
    characterMenu.focus(currentCharacter());
  });
  camera.addEventListener('click', () => {
    dialog.close();
    setCameraMode(cameraMode() === 'first' ? 'top' : 'first');
  });
  look.addEventListener('click', async () => {
    look.disabled = true;
    look.textContent = 'Cargando gráficos...';
    try {
      await setGraphics(graphics() === 'real' ? 'classic' : 'real');
      dialog.close();
    } catch (error) {
      console.error(error);
      look.textContent = 'No se pudieron cargar. Reintentar';
    } finally {
      look.disabled = false;
    }
  });
  element('new-game').addEventListener('click', () => {
    show(newGame, element('new-game'));
    element('new-game-cancel').focus();
  });
  element('new-game-cancel').addEventListener('click', goBack);
  element('new-game-confirm').addEventListener('click', () => {
    dialog.close();
    resetGame();
  });

  let openedAt = -Infinity;
  const open = () => {
    if (dialog.open || !canOpen()) return;
    openedAt = performance.now();
    showMain();
    dialog.showModal();
  };

  window.addEventListener('keydown', (event) => {
    if (event.code !== 'Escape' || (!dialog.open && !canOpen())) return;
    // Evita que el cierre nativo de <dialog> actúe sobre la misma pulsación.
    event.preventDefault();
    // Soltar el ratón con Esc ya abre el menú: esa misma pulsación no debe cerrarlo.
    if (event.repeat || performance.now() - openedAt < SAME_PRESS_MS) return;
    if (!dialog.open) open();
    else if (main.hidden) goBack();
    else dialog.close();
  });

  return { isOpen: () => dialog.open, open };
}
