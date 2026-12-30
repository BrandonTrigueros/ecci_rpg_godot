import { PEOPLE, sheetOf } from '../game/characters.ts';
import { union } from './rect.ts';
import type { Npc, NpcDef, Rect, Room } from './types.ts';

const HALF = { x: 0.28, z: 0.18 };

export const bodyAt = (x: number, z: number): Rect => ({ minX: x - HALF.x, maxX: x + HALF.x, minZ: z - HALF.z, maxZ: z + HALF.z });

export function createNpc({ id, person, room: roomId, at, facing, route = [], wander }: NpcDef, room: Room | undefined): Npc {
  if (!room) throw new Error(`Personaje "${id}": habitación inexistente.`);
  if (!(person in PEOPLE)) throw new Error(`Personaje "${id}": no existe "${person}".`);
  const points = [at, ...route].map(([x, z]) => ({ x: room.minX + x, z: room.minZ + z }));
  const start = points[0]!;
  const track = points.map((point, i) => {
    const next = points[(i + 1) % points.length]!;
    if (point.x !== next.x && point.z !== next.z) throw new Error(`Personaje "${id}": cada tramo del recorrido debe ser recto.`);
    return union([bodyAt(point.x, point.z), bodyAt(next.x, next.z)]);
  });
  const area = wander ? { minX: room.minX + wander[0], minZ: room.minZ + wander[1], maxX: room.minX + wander[2], maxZ: room.minZ + wander[3] } : null;
  return {
    id, person, name: PEOPLE[person].name, room: roomId, facing, ...start, wander: area,
    body: bodyAt(start.x, start.z), route: points,
    track: area ? [union([bodyAt(area.minX, area.minZ), bodyAt(area.maxX, area.maxZ)])] : track,
    column: sheetOf(person).idle, talking: false,
  };
}

/** Mueve al personaje sin cambiar su `body` por otro objeto: el jugador guarda la referencia. */
export function moveNpc(npc: Npc, x: number, z: number): void {
  npc.x = x;
  npc.z = z;
  Object.assign(npc.body, bodyAt(x, z));
}
