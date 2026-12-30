import type { Rect } from './types.ts';

export type Box = readonly [minX: number, minZ: number, maxX: number, maxZ: number];

const BAND_DEPTH = 0.1;

/** Gira un punto del plano XZ con el mismo sentido que `rotation.y` de Three.js. */
export function rotate(x: number, z: number, degrees: number): [x: number, z: number] {
  const angle = (degrees * Math.PI) / 180;
  const [cos, sin] = [Math.cos(angle), Math.sin(angle)];
  return [x * cos + z * sin, z * cos - x * sin];
}

/** Rectángulos que cubren una caja girada; en ángulos libres se aproxima con franjas finas. */
export function footprint([minX, minZ, maxX, maxZ]: Box, x: number, z: number, rotation: number): Rect[] {
  const corners = [[minX, minZ], [maxX, minZ], [maxX, maxZ], [minX, maxZ]].map(([a, b]) => {
    const [dx, dz] = rotate(a!, b!, rotation);
    return { x: x + dx, z: z + dz };
  });
  const xs = corners.map((c) => c.x);
  const zs = corners.map((c) => c.z);
  const bounds = { minX: Math.min(...xs), maxX: Math.max(...xs), minZ: Math.min(...zs), maxZ: Math.max(...zs) };
  if (rotation % 90 === 0) return [bounds];

  const count = Math.ceil((bounds.maxZ - bounds.minZ) / BAND_DEPTH);
  const depth = (bounds.maxZ - bounds.minZ) / count;
  return Array.from({ length: count }, (_, i) => {
    const [near, far] = [bounds.minZ + i * depth, bounds.minZ + (i + 1) * depth];
    const reach = corners.filter((c) => c.z >= near && c.z <= far).map((c) => c.x);
    corners.forEach((a, k) => {
      const b = corners[(k + 1) % 4]!;
      for (const level of [near, far]) {
        if ((a.z - level) * (b.z - level) < 0) reach.push(a.x + ((level - a.z) / (b.z - a.z)) * (b.x - a.x));
      }
    });
    return { minX: Math.min(...reach), maxX: Math.max(...reach), minZ: near, maxZ: far };
  });
}
