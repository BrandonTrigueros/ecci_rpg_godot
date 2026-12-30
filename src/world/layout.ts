import { overlaps } from './rect.ts';
import type { ConnectionDef, FloorDef, Room, RoomDef } from './types.ts';

/** Calcula la posición de cada habitación siguiendo las conexiones desde la primera. */
export function layoutRooms(def: FloorDef): Map<string, Room> {
  const defs = new Map(def.rooms.map((room) => [room.id, room]));
  if (defs.size !== def.rooms.length) throw new Error('Hay habitaciones con el mismo ID.');

  const first = def.rooms[0];
  if (!first) throw new Error('El mundo no tiene habitaciones.');
  const placed = new Map<string, Room>([[first.id, place(first, 0, 0)]]);

  for (let pending = [...def.connections]; pending.length > 0; ) {
    const blocked = pending.filter((connection) => !connect(connection, defs, placed));
    if (blocked.length === pending.length) {
      throw new Error(`Conexiones aisladas del resto: ${blocked.map((c) => c.id).join(', ')}`);
    }
    pending = blocked;
  }

  const missing = def.rooms.filter((room) => !placed.has(room.id));
  if (missing.length > 0) throw new Error(`Habitaciones sin conexión: ${missing.map((r) => r.id).join(', ')}`);

  const rooms = [...placed.values()];
  rooms.forEach((room, i) => {
    const clash = rooms.slice(i + 1).find((other) => overlaps(room, other));
    if (clash) throw new Error(`Las habitaciones "${room.id}" y "${clash.id}" se superponen.`);
  });
  return placed;
}

function place(def: RoomDef, x: number, z: number): Room {
  const { id, name, floor, size, visible = false, closed = false, open = false } = def;
  if (!size.every((side) => Number.isInteger(side) && side >= 2)) {
    throw new Error(`"${id}": el tamaño debe ser entero y de al menos 2 celdas.`);
  }
  return { id, name, floor, visible, closed, open, minX: x, minZ: z, maxX: x + size[0], maxZ: z + size[1] };
}

function connect(c: ConnectionDef, defs: Map<string, RoomDef>, placed: Map<string, Room>): boolean {
  const fromDef = defs.get(c.from);
  const toDef = defs.get(c.to);
  if (!fromDef || !toDef) throw new Error(`Conexión "${c.id}": habitación inexistente.`);

  const axis = c.side === 'north' || c.side === 'south' ? 0 : 1;
  const fits = (start: number, length: number) =>
    Number.isInteger(start) && start >= 0 && start + c.width <= length;
  if (!fits(c.at, fromDef.size[axis]) || !fits(c.toAt, toDef.size[axis])) {
    throw new Error(`Conexión "${c.id}": la apertura no cabe en el muro.`);
  }

  const from = placed.get(c.from);
  const to = placed.get(c.to);
  const slide = c.at - c.toAt;

  if (from) {
    const [w, d] = toDef.size;
    const [x, z] = {
      north: [from.minX + slide, from.minZ - d],
      south: [from.minX + slide, from.maxZ],
      east: [from.maxX, from.minZ + slide],
      west: [from.minX - w, from.minZ + slide],
    }[c.side] as [number, number];
    if (to && (to.minX !== x || to.minZ !== z)) {
      throw new Error(`Conexión "${c.id}": contradice la posición de "${c.to}".`);
    }
    if (!to) placed.set(c.to, place(toDef, x, z));
    return true;
  }
  if (to) {
    const [w, d] = fromDef.size;
    const [x, z] = {
      north: [to.minX - slide, to.maxZ],
      south: [to.minX - slide, to.minZ - d],
      east: [to.minX - w, to.minZ - slide],
      west: [to.maxX, to.minZ - slide],
    }[c.side] as [number, number];
    placed.set(c.from, place(fromDef, x, z));
    return true;
  }
  return false;
}
