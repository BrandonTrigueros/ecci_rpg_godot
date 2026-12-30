import { footprint } from '../world/geometry.ts';
import { groundRects, isFloored } from '../world/ground.ts';
import { isStructure, partBoxes } from '../world/placement.ts';
import { contains, overlaps, union } from '../world/rect.ts';
import type { Building, Location, Placement, Rect, World } from '../world/types.ts';
import { FEET } from './collision.ts';

const touches = (a: readonly Rect[], b: readonly Rect[]) => a.some((p) => b.some((q) => overlaps(p, q)));

/** Motivos por los que un mueble no puede estar donde está; vacío si es válido. */
export function conflictsOf(world: World, item: Placement): string[] {
  const conflicts = partConflicts(item);
  if (!isStructure(item.model) && !item.footprint.every((rect) => isFloored(world, rect))) conflicts.push(`${item.id} queda sin suelo debajo`);
  for (const other of world.placements) {
    if (other.id === item.id) continue;
    if (isStructure(item.model) && isStructure(other.model)) {
      const same = item.model === other.model && item.x === other.x && item.z === other.z && (item.rotation - other.rotation) % 180 === 0;
      if (same) conflicts.push(`${item.id} ya está puesto ahí`);
      continue;
    }
    if (touches(item.footprint, other.footprint)) conflicts.push(`${item.id} choca con ${other.id}`);
  }
  for (const { name, route, track } of world.npcs) {
    if (touches(item.footprint, track)) conflicts.push(`${item.id} choca con ${route.length > 1 ? `el recorrido de ${name}` : name}`);
  }
  return conflicts;
}

/** Las piezas movidas deben seguir encima de su mueble y no pisarse entre ellas. */
function partConflicts({ id, model, parts }: Placement): string[] {
  const { base, pieces } = partBoxes(model);
  const placed = Object.entries(pieces).flatMap(([name, [minX, minZ, maxX, maxZ]]) => {
    const { offset = [0, 0], rotation = 0, hidden } = parts[name] ?? {};
    if (hidden) return [];
    const [x, z] = [(minX + maxX) / 2, (minZ + maxZ) / 2];
    const local = [minX - x, minZ - z, maxX - x, maxZ - z] as const;
    return [{ name, moved: name in parts, rects: footprint(local, x + offset[0], z + offset[1], rotation) }];
  });

  return placed
    .filter(({ moved }) => moved)
    .flatMap(({ name, rects }) => {
      const conflicts = placed
        .filter((other) => other.name !== name && touches(rects, other.rects))
        .map((other) => `${id}: ${name} choca con ${other.name}`);
      if (!rects.every((rect) => contains(base, rect))) conflicts.push(`${id}: ${name} se sale del mueble`);
      return conflicts;
    });
}

export const allConflicts = (world: World): string[] => [
  ...world.placements.filter(({ kind }) => kind === 'furniture').flatMap((item) => conflictsOf(world, item)),
  ...world.npcs.filter(({ track }) => !track.every((rect) => isFloored(world, rect))).map(({ name }) => `${name} se queda sin suelo`),
];

/** Puntos por los que el jugador puede aparecer en un piso. */
export const entrances = ({ floors, spawn }: Building, floor: string): Location[] =>
  [spawn, ...[...floors.values()].flatMap(({ portals }) => portals.map(({ to }) => to))].filter(
    (location) => location.floor === floor,
  );

const STEP = 0.1;
const REACH = 0.3;

/** IDs a los que no se puede llegar caminando desde `start`. Las sillas sueltas no cuentan. */
export function unreachable(world: World, start: Location): string[] {
  const ground = groundRects(world);
  const bounds = union(ground);
  const columns = Math.round((bounds.maxX - bounds.minX) / STEP) + 1;
  const rows = Math.round((bounds.maxZ - bounds.minZ) / STEP) + 1;
  const FREE = 0;
  const VISITED = 2;
  const cells = new Uint8Array(columns * rows);

  /** Recorre las celdas dentro de un rectángulo; se detiene si `visit` devuelve true. */
  const scan = ({ minX, minZ, maxX, maxZ }: Rect, visit: (cell: number) => boolean | void): boolean => {
    const clampTo = (value: number, max: number) => Math.min(Math.max(value, 0), max - 1);
    const [x0, x1] = [clampTo(Math.ceil((minX - bounds.minX) / STEP), columns), clampTo(Math.floor((maxX - bounds.minX) / STEP), columns)];
    const [z0, z1] = [clampTo(Math.ceil((minZ - bounds.minZ) / STEP), rows), clampTo(Math.floor((maxZ - bounds.minZ) / STEP), rows)];
    for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) if (visit(z * columns + x)) return true;
    return false;
  };
  const grow = (r: Rect, x: number, z: number): Rect => ({
    minX: r.minX - x, maxX: r.maxX + x, minZ: r.minZ - z, maxZ: r.maxZ + z,
  });

  for (const collider of world.colliders) {
    scan(grow(collider, FEET.x - 0.001, FEET.z - 0.001), (cell) => { cells[cell] = 1; });
  }

  const queue = [Math.round((start.z - bounds.minZ) / STEP) * columns + Math.round((start.x - bounds.minX) / STEP)];
  while (queue.length > 0) {
    const cell = queue.pop()!;
    if (cells[cell] !== FREE) continue;
    cells[cell] = VISITED;
    const column = cell % columns;
    if (column > 0) queue.push(cell - 1);
    if (column < columns - 1) queue.push(cell + 1);
    queue.push(cell - columns, cell + columns);
  }

  const inside = new Uint8Array(cells.length);
  for (const rect of ground) scan(rect, (cell) => { inside[cell] = 1; });
  if (cells.some((state, cell) => state === VISITED && !inside[cell])) return ['el exterior: hay una fuga en los muros'];

  const reaches = (rects: readonly Rect[]) => rects.some((rect) => scan(rect, (cell) => cells[cell] === VISITED));
  const closed = new Set(world.rooms.filter((room) => room.closed).map(({ id }) => id));
  const targets = [
    ...world.rooms.filter(({ id }) => !closed.has(id)).map((room) => ({ id: room.id, rects: [room] })),
    ...world.portals.map(({ id, zones }) => ({ id, rects: zones })),
    ...world.placements
      .filter(({ kind, model, boxes, room }) => kind === 'furniture' && !closed.has(room!) && !isStructure(model) && model !== 'chair_1x1' && boxes.length > 0)
      .map(({ id, boxes }) => ({ id, rects: boxes.map((box) => grow(box, FEET.x + REACH, FEET.z + REACH)) })),
  ];
  return targets.filter(({ rects }) => !reaches(rects)).map(({ id }) => id);
}
