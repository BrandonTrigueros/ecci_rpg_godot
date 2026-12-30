import type { Point } from './collision.ts';

const KEYS: Record<string, Point> = {
  KeyW: { x: 0, z: -1 },
  ArrowUp: { x: 0, z: -1 },
  KeyS: { x: 0, z: 1 },
  ArrowDown: { x: 0, z: 1 },
  KeyA: { x: -1, z: 0 },
  ArrowLeft: { x: -1, z: 0 },
  KeyD: { x: 1, z: 0 },
  ArrowRight: { x: 1, z: 0 },
};

export interface Axes extends Point {
  /** Giro de la vista con las flechas, solo en primera persona. */
  turn: number;
}

/** Devuelve una función que lee los ejes de movimiento (-1, 0 o 1). */
export function createInput(): (firstPerson: boolean) => Axes {
  const pressed = new Set<string>();
  window.addEventListener('keydown', (event) => {
    if (!(event.code in KEYS) || event.ctrlKey || event.metaKey || event.altKey) return;
    if (event.target instanceof Element && event.target.closest('input, select, textarea')) return;
    event.preventDefault();
    pressed.add(event.code);
  });
  window.addEventListener('keyup', (event) => pressed.delete(event.code));
  window.addEventListener('blur', () => pressed.clear());

  return (firstPerson) => {
    const axes = { x: 0, z: 0, turn: 0 };
    for (const code of pressed) {
      axes[firstPerson && code.startsWith('Arrow') ? 'turn' : 'x'] += KEYS[code]!.x;
      axes.z += KEYS[code]!.z;
    }
    return { x: Math.sign(axes.x), z: Math.sign(axes.z), turn: Math.sign(axes.turn) };
  };
}
