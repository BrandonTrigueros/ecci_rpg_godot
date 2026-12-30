/** Gira la vista con el ratón: capturado, o arrastrando si el navegador no permite capturarlo. */
const RADIANS_PER_PIXEL = 0.0024;

export function createMouseLook(canvas: HTMLElement, turn: (right: number, down: number) => void, onRelease: () => void) {
  let active = false;
  const locked = () => document.pointerLockElement === canvas;
  const lock = () => void Promise.resolve(canvas.requestPointerLock()).catch(() => {});

  canvas.addEventListener('click', () => {
    if (active && !locked()) lock();
  });
  document.addEventListener('mousemove', (event) => {
    if (active && (locked() || event.buttons & 1)) turn(event.movementX * RADIANS_PER_PIXEL, event.movementY * RADIANS_PER_PIXEL);
  });
  // Con el ratón capturado, el navegador se queda con Esc y solo avisa de que lo soltó.
  document.addEventListener('pointerlockchange', () => {
    if (active && !locked() && document.hasFocus()) onRelease();
  });

  return {
    /** Se puede llamar en cada fotograma: solo actúa cuando cambia. */
    setActive(next: boolean): void {
      if (next === active) return;
      active = next;
      if (active) lock();
      else if (locked()) document.exitPointerLock();
    },
  };
}
