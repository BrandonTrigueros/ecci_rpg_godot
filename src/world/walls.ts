import { type Cells, findRoom, floorAt } from './ground.ts';
import { createPlacement, nominalSize, WALL_THICKNESS } from './placement.ts';
import type { Doorway, FloorDef, ModelId, Placement, Rect, Room, Side, SignPlacement } from './types.ts';

const HALF = WALL_THICKNESS / 2;
/** Los modelos de muro sobresalen un poco del grosor físico por el zócalo. */
export const VISUAL_HALF = 0.22;
/** Borde del suelo sin muro: impide caer al vacío. */
const GUARD_HALF = 0.02;
/** El ascensor se aplana y retrasa para que su frente quede al ras del muro y se vea el hueco detrás. */
const LIFT = { scale: [1, 1, 0.3], offset: -0.23 } as const;

type EdgeKind = 'tall' | 'low' | 'side';
const EDGE_MODEL: Record<EdgeKind, ModelId> = { tall: 'wall_1x1', low: 'lowWall_1x1', side: 'sideWall_1x1' };

interface Edge {
  kind: EdgeKind;
  x: number;
  z: number;
  /** Modelo elegido en el editor en lugar del habitual. */
  model?: ModelId;
}

/** IDs de los tramos de muro liso de una celda, horizontales y verticales. */
export const hKey = (x: number, z: number) => `h:${x},${z}`;
export const vKey = (x: number, z: number) => `v:${x},${z}`;
const wallRect = (x: number, z: number, halfX: number, halfZ: number): Rect => ({
  minX: x - halfX,
  maxX: x + halfX,
  minZ: z - halfZ,
  maxZ: z + halfZ,
});

/** Salas a las que pertenece un tramo y en qué lado de cada una está; primero la que lo tiene al norte. */
export function sidesOf(rooms: readonly Room[], key: string): { room: Room; side: Side; at: number }[] {
  const [x, z] = key.slice(2).split(',').map(Number) as [number, number];
  const owners = rooms.flatMap((room): { room: Room; side: Side; at: number }[] => {
    if (key.startsWith('h:')) {
      if (x < room.minX || x >= room.maxX) return [];
      if (z === room.minZ) return [{ room, side: 'north', at: x - room.minX }];
      return z === room.maxZ ? [{ room, side: 'south', at: x - room.minX }] : [];
    }
    if (z < room.minZ || z >= room.maxZ) return [];
    if (x === room.minX) return [{ room, side: 'west', at: z - room.minZ }];
    return x === room.maxX ? [{ room, side: 'east', at: z - room.minZ }] : [];
  });
  return owners.sort((a, b) => Number(b.side === 'north') - Number(a.side === 'north'));
}

export function defaultWall([owner]: readonly { side: Side }[]): ModelId {
  if (owner?.side === 'north') return EDGE_MODEL.tall;
  return owner?.side === 'south' ? EDGE_MODEL.low : EDGE_MODEL.side;
}

function edgeKey({ minX, minZ, maxX, maxZ }: Room, side: Side, at: number): string {
  if (side === 'north' || side === 'south') return hKey(minX + at, side === 'north' ? minZ : maxZ);
  return vKey(side === 'west' ? minX : maxX, minZ + at);
}

export function buildWalls(def: FloorDef, rooms: Map<string, Room>, cells: Cells) {
  // Cada tramo de una celda existe una sola vez aunque lo compartan dos habitaciones.
  const edges = new Map<string, Edge>();
  for (const room of rooms.values()) {
    for (let x = room.minX; x < room.maxX; x++) {
      edges.set(hKey(x, room.minZ), { kind: 'tall', x, z: room.minZ });
      if (!edges.has(hKey(x, room.maxZ))) edges.set(hKey(x, room.maxZ), { kind: 'low', x, z: room.maxZ });
    }
    for (let z = room.minZ; z < room.maxZ; z++) {
      for (const x of [room.minX, room.maxX]) edges.set(vKey(x, z), { kind: 'side', x, z });
    }
  }

  const placements: Placement[] = [];
  const doorways: Doorway[] = [];
  const signs: SignPlacement[] = [];
  /** Tramos del contorno sin muro. */
  const open = new Map<string, Edge>();

  const removeEdge = (key: string, owner: string) => {
    if (!edges.delete(key) && !open.delete(key)) throw new Error(`${owner}: el tramo de muro ${key} no existe o ya está ocupado.`);
  };

  for (const c of def.connections) {
    const from = rooms.get(c.from)!;
    const horizontal = c.side === 'north' || c.side === 'south';
    const line = { north: from.minZ, south: from.maxZ, west: from.minX, east: from.maxX }[c.side];
    const start = (horizontal ? from.minX : from.minZ) + c.at;
    for (let i = 0; i < c.width; i++) {
      removeEdge(horizontal ? hKey(start + i, line) : vKey(line, start + i), `Conexión "${c.id}"`);
    }

    const middle = start + c.width / 2;
    const x = horizontal ? middle : line;
    const z = horizontal ? line : middle;
    const [halfX, halfZ] = horizontal ? [c.width / 2, 0] : [0, c.width / 2];
    doorways.push({ id: c.id, rooms: [c.from, c.to], closable: c.door !== undefined, ...wallRect(x, z, halfX, halfZ) });
    if (c.door === 'lift_3x3') {
      const boxes = [wallRect(x, z, c.width / 2, HALF)];
      placements.push(createPlacement({ id: c.id, kind: 'door', model: c.door, x, z: z + LIFT.offset, scale: LIFT.scale, boxes }));
    } else if (c.door) {
      placements.push(createPlacement({ id: c.id, kind: 'door', model: c.door, x, z, rotation: horizontal ? 0 : 90 }));
    }
  }

  for (const { id, open: outdoors } of def.rooms) {
    if (!outdoors) continue;
    const { minX, minZ, maxX, maxZ } = rooms.get(id)!;
    for (const [key, edge] of edges) {
      const side = edge.kind === 'side';
      const inX = edge.x >= minX && (side ? edge.x <= maxX : edge.x < maxX);
      const inZ = edge.z >= minZ && (side ? edge.z < maxZ : edge.z <= maxZ);
      if (!inX || !inZ || (side ? edge.x !== minX && edge.x !== maxX : edge.z !== minZ && edge.z !== maxZ)) continue;
      edges.delete(key);
      open.set(key, edge);
    }
  }

  for (const { id, size, walls } of def.rooms) {
    for (const { side, at, model } of walls ?? []) {
      const key = edgeKey(rooms.get(id)!, side, at);
      const edge = edges.get(key);
      // Puede sobrar si la sala se encogió o si una puerta ocupa ese tramo.
      if (!edge || at >= size[side === 'north' || side === 'south' ? 0 : 1]) continue;
      if (model === null) {
        edges.delete(key);
        open.set(key, edge);
        continue;
      }
      edge.model = model;
      if (edge.kind !== 'side') edge.kind = model === EDGE_MODEL.low ? 'low' : 'tall';
    }
  }

  // Después de las aperturas y antes de las ventanas, que sí cuentan como muro.
  const posts = buildPosts(edges);

  for (const roomDef of def.rooms) {
    const room = rooms.get(roomDef.id)!;
    for (const { id, sign = null, text = null, at } of roomDef.signs ?? []) {
      signs.push({ id: `${room.id}/sign/${id}`, room: room.id, sign, text, x: room.minX + at[0], z: room.minZ + at[1] });
    }
    for (const { model, at } of roomDef.northWall ?? []) {
      const [width] = nominalSize(model);
      if (at < 0 || room.minX + at + width > room.maxX) throw new Error(`${room.id}/${model}: no cabe en la pared.`);
      for (let i = 0; i < width; i++) removeEdge(hKey(room.minX + at + i, room.minZ), `${room.id}/${model}`);
      const x = room.minX + at + width / 2;
      placements.push(createPlacement({ id: `${room.id}/${model}@${at}`, kind: 'wall', model, room: room.id, x, z: room.minZ }));
    }
  }

  for (const [id, { kind, x, z, model = EDGE_MODEL[kind] }] of edges) {
    const [cx, cz] = kind === 'side' ? [x, z + 0.5] : [x + 0.5, z];
    const rotation = (kind === 'side') === (model === EDGE_MODEL.side) ? 0 : 90;
    placements.push(createPlacement({ id, kind: 'wall', model, x: cx, z: cz, rotation }));
  }

  const ground = { rooms: [...rooms.values()], cells };
  const borders = new Map(open);
  for (const key of cells.keys()) {
    const [x, z] = key.split(',').map(Number) as [number, number];
    for (const row of [z, z + 1]) borders.set(hKey(x, row), { kind: 'tall', x, z: row });
    for (const column of [x, x + 1]) borders.set(vKey(column, z), { kind: 'side', x: column, z });
  }
  const guards: Rect[] = [];
  for (const [key, { kind, x, z }] of borders) {
    if (edges.has(key)) continue;
    const side = kind === 'side';
    const [first, second] = side ? [[x - 0.5, z + 0.5], [x + 0.5, z + 0.5]] as const : [[x + 0.5, z - 0.5], [x + 0.5, z + 0.5]] as const;
    const floored = [first, second].filter((point) => floorAt(ground, ...point) !== null).length;
    const [cx, cz] = side ? [x, z + 0.5] : [x + 0.5, z];
    if (floored === 1) guards.push(side ? wallRect(cx, cz, GUARD_HALF, 0.5) : wallRect(cx, cz, 0.5, GUARD_HALF));
    if (floored !== 2 || !open.has(key)) continue;
    const [a, b] = [findRoom(ground, ...first)!.id, findRoom(ground, ...second)!.id];
    if (a !== b) doorways.push({ id: `gap:${key}`, rooms: [a, b], closable: false, ...(side ? wallRect(cx, cz, 0, 0.5) : wallRect(cx, cz, 0.5, 0)) });
  }

  return { placements: [...placements, ...posts], doorways, signs, guards };
}

/** Rellena la muesca donde un muro lateral se une a uno horizontal que termina ahí. */
function buildPosts(edges: Map<string, Edge>): Placement[] {
  const corners = new Set<string>();
  for (const { kind, x, z } of edges.values()) {
    if (kind === 'side') corners.add(`${x},${z}`).add(`${x},${z + 1}`);
  }

  const posts: Placement[] = [];
  for (const corner of corners) {
    const [x, z] = corner.split(',').map(Number) as [number, number];
    const west = edges.get(hKey(x - 1, z));
    const east = edges.get(hKey(x, z));
    const edge = west ?? east;
    if (!edge || (west && east)) continue;
    if (edge.kind === 'low' && edges.has(vKey(x, z))) continue;

    const post = { id: `post:${corner}`, kind: 'wall', boxes: [wallRect(x, z, HALF, HALF)] } as const;
    const outward = east ? -1 : 1;
    posts.push(
      edge.kind === 'tall'
        ? createPlacement({ ...post, model: 'wall_1x1', x: x + (outward * VISUAL_HALF) / 2, z, scale: [VISUAL_HALF, 1, 1] })
        : createPlacement({ ...post, model: 'sideWall_1x1', x, z: z + 0.115, scale: [1, 1, 0.23] }),
    );
  }
  return posts;
}
