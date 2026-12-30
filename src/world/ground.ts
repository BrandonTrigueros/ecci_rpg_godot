import type { FloorDef, FloorId, Rect, Room, World } from './types.ts';

/** Celdas con suelo propio: baldosas cambiadas, huecos (null) y ampliaciones fuera de la sala. */
export type Cells = ReadonlyMap<string, { room: string; floor: FloorId | null }>;

interface Ground {
  rooms: readonly Room[];
  cells: Cells;
}

const EPSILON = 0.001;
export const cellKey = (x: number, z: number): string => `${Math.floor(x)},${Math.floor(z)}`;

export function buildCells(def: FloorDef, rooms: ReadonlyMap<string, Room>): Cells {
  const cells = new Map<string, { room: string; floor: FloorId | null }>();
  for (const { id, tiles = {} } of def.rooms) {
    const { minX, minZ } = rooms.get(id)!;
    for (const [floor, list] of Object.entries(tiles)) {
      for (const [x, z] of list) cells.set(cellKey(minX + x, minZ + z), { room: id, floor: floor === 'none' ? null : (floor as FloorId) });
    }
  }
  return cells;
}

const inside = (r: Rect, x: number, z: number) => x >= r.minX && x < r.maxX && z >= r.minZ && z < r.maxZ;

/** Sala a la que pertenece un punto, también en sus ampliaciones. */
export function findRoom({ rooms, cells }: Ground, x: number, z: number): Room | undefined {
  const direct = rooms.find((room) => inside(room, x, z));
  if (direct) return direct;
  const owner = cells.get(cellKey(x, z))?.room;
  return owner === undefined ? undefined : rooms.find(({ id }) => id === owner);
}

export function floorAt(ground: Ground, x: number, z: number): FloorId | null {
  const cell = ground.cells.get(cellKey(x, z));
  return cell ? cell.floor : (ground.rooms.find((room) => inside(room, x, z))?.floor ?? null);
}

/** ¿Hay suelo debajo de todo el rectángulo? */
export function isFloored(world: World, { minX, minZ, maxX, maxZ }: Rect): boolean {
  for (let x = Math.floor(minX + EPSILON); x < maxX - EPSILON; x++) {
    for (let z = Math.floor(minZ + EPSILON); z < maxZ - EPSILON; z++) if (floorAt(world, x + 0.5, z + 0.5) === null) return false;
  }
  return true;
}

/** Salas junto con las celdas añadidas, para calcular los límites del piso. */
export const groundRects = ({ rooms, cells }: Ground): Rect[] => [
  ...rooms,
  ...[...cells.keys()].map((key) => {
    const [x, z] = key.split(',').map(Number) as [number, number];
    return { minX: x, minZ: z, maxX: x + 1, maxZ: z + 1 };
  }),
];
