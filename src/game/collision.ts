import { overlaps } from '../world/rect.ts';
import type { Rect } from '../world/types.ts';

/** Semiejes de la caja de los pies del personaje. */
export const FEET = { x: 0.2, z: 0.13 };
const MAX_STEP = 0.1;

export interface Point {
  x: number;
  z: number;
}

export const feetAt = (x: number, z: number): Rect => ({
  minX: x - FEET.x,
  maxX: x + FEET.x,
  minZ: z - FEET.z,
  maxZ: z + FEET.z,
});

export function isBlocked(x: number, z: number, colliders: readonly Rect[]): boolean {
  const feet = feetAt(x, z);
  return colliders.some((collider) => overlaps(feet, collider));
}

/** Mueve `point` resolviendo cada eje por separado para deslizarse por los obstáculos. */
export function moveAndSlide(point: Point, dx: number, dz: number, colliders: readonly Rect[]): void {
  const steps = Math.max(1, Math.ceil(Math.max(Math.abs(dx), Math.abs(dz)) / MAX_STEP));
  for (let i = 0; i < steps; i++) {
    point.x += dx / steps;
    for (const c of colliders) {
      if (overlaps(feetAt(point.x, point.z), c)) point.x = dx > 0 ? c.minX - FEET.x : c.maxX + FEET.x;
    }
    point.z += dz / steps;
    for (const c of colliders) {
      if (overlaps(feetAt(point.x, point.z), c)) point.z = dz > 0 ? c.minZ - FEET.z : c.maxZ + FEET.z;
    }
  }
}
