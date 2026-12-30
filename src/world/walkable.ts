import { type Box, rotate } from './geometry.ts';
import type { ModelId, Placement } from './types.ts';

/** Modelo sobre el que se camina. Medidas locales, sin girar. */
interface Walkable {
  area: Box;
  /** Altura del suelo en el borde -Z y en el borde +Z de `area`. */
  rise: readonly [number, number];
  rails: readonly Box[];
  /** Tramo final, donde se cambia de piso. */
  end: Box;
  /** Punto de llegada al venir del otro piso. */
  foot: readonly [x: number, z: number];
  /** Abertura que deja en el suelo. */
  hole?: Box;
}

export const WALKABLES: Partial<Record<ModelId, Walkable>> = {
  stairs_3x5: {
    area: [-1.34, -2.5, 1.34, 2.5],
    rise: [0.08, 1.58],
    rails: [[-1.5, -2.52, -1.34, 2.5], [1.34, -2.52, 1.5, 2.5], [-1.34, 2.4, 1.34, 2.5]],
    end: [-1.34, 1.9, 1.34, 2.4],
    foot: [0, -3.1],
  },
  landing_3x2: {
    area: [-1.34, -1.02, 1.34, 1],
    rise: [0.14, 0.14],
    rails: [[-1.5, -1.02, -1.34, 1], [1.34, -1.02, 1.5, 1], [-1.34, -1.02, 1.34, -0.95]],
    end: [-1.34, -0.95, 1.34, -0.45],
    foot: [0, 1.7],
  },
  stairsDown_3x4: {
    area: [-1.34, -2, 1.34, 2],
    rise: [0, -2.13],
    rails: [[-1.5, -2, -1.34, 2], [1.34, -2, 1.5, 2], [-1.34, 1.84, 1.34, 2]],
    end: [-1.34, 0.4, 1.34, 1.84],
    foot: [0, -2.6],
    hole: [-1.42, -1.95, 1.42, 1.92],
  },
};

/** Altura del suelo en un punto: 0 salvo encima de una escalera. */
export function heightAt(ramps: readonly Placement[], x: number, z: number): number {
  for (const ramp of ramps) {
    const { area, rise } = WALKABLES[ramp.model]!;
    const [localX, localZ] = rotate(x - ramp.x, z - ramp.z, -ramp.rotation);
    if (localX < area[0] || localX > area[2] || localZ < area[1] || localZ > area[3]) continue;
    return rise[0] + ((localZ - area[1]) / (area[3] - area[1])) * (rise[1] - rise[0]);
  }
  return 0;
}
