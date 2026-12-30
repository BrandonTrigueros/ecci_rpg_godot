import { findRoom, floorAt } from '../world/ground.ts';
import { nominalSize } from '../world/placement.ts';
import type { FloorDef, FloorId, FurnitureDef, ModelId, Placement, Rect, Room, RoomDef, World } from '../world/types.ts';
import { defaultWall, hKey, sidesOf, vKey } from '../world/walls.ts';

/** Muros de una celda que pueden ocupar un tramo del contorno de una sala. */
const PLAIN = new Set<ModelId>(['wall_1x1', 'lowWall_1x1', 'sideWall_1x1']);
export const isPlainWall = (model: ModelId): boolean => PLAIN.has(model);

/** Distancia máxima entre una sala y el suelo que se le añade. */
const REACH = 40;

export interface Piece {
  model: ModelId;
  x: number;
  z: number;
  rotation: number;
}

const round = (value: number) => Math.round(value * 1000) / 1000;
export const roomDef = (floor: FloorDef, id: string): RoomDef => floor.rooms.find((room) => room.id === id)!;

export function freeId(items: readonly { id: string }[], base: string): string {
  const taken = new Set(items.map(({ id }) => id));
  if (!taken.has(base)) return base;
  const stem = base.replace(/-\d+$/, '');
  let n = 1;
  while (taken.has(`${stem}-${n}`)) n++;
  return `${stem}-${n}`;
}

const distanceTo = (r: Rect, x: number, z: number) =>
  Math.hypot(Math.max(r.minX - x, 0, x - r.maxX), Math.max(r.minZ - z, 0, z - r.maxZ));

export const nearestRoom = (world: World, x: number, z: number): Room =>
  findRoom(world, x, z) ?? world.rooms.reduce((best, room) => (distanceTo(room, x, z) < distanceTo(best, x, z) ? room : best));

/** ¿El muro corre de oeste a este? Null si está en diagonal. */
export function isHorizontal(model: ModelId, rotation: number): boolean | null {
  if (rotation % 90 !== 0) return null;
  return (rotation % 180 === 0) !== (model === 'sideWall_1x1');
}

/** Tramo de la cuadrícula que ocupa un muro liso, o null si no está alineado. */
export function edgeOf({ model, x, z, rotation }: Piece): string | null {
  const horizontal = isPlainWall(model) ? isHorizontal(model, rotation) : null;
  if (horizontal === null) return null;
  const [along, across] = horizontal ? [x - 0.5, z] : [z - 0.5, x];
  if (!Number.isInteger(round(along)) || !Number.isInteger(round(across))) return null;
  return horizontal ? hKey(round(along), round(across)) : vKey(round(across), round(along));
}

/** `null` quita el tramo y `undefined` le devuelve su muro original. */
export function setWall(floor: FloorDef, world: World, key: string, model: ModelId | null | undefined): void {
  const owners = sidesOf(world.rooms, key);
  const next = model === defaultWall(owners) ? undefined : model;
  owners.forEach(({ room, side, at }, i) => {
    const target = roomDef(floor, room.id);
    const walls = (target.walls ?? []).filter((wall) => wall.side !== side || wall.at !== at);
    if (i === 0 && next !== undefined) walls.push({ side, at, model: next });
    if (walls.length > 0) target.walls = walls;
    else delete target.walls;
  });
}

/** El tramo ya lo usa una puerta del plano o una ventana. */
const within = (r: Rect, x: number, z: number) => x >= r.minX - 0.01 && x <= r.maxX + 0.01 && z >= r.minZ - 0.01 && z <= r.maxZ + 0.01;
const hasFeature = (world: World, x: number, z: number): boolean =>
  world.placements.some(({ kind, room, footprint }) => kind === 'wall' && room !== null && footprint.some((rect) => within(rect, x, z)));
const isCovered = (world: World, x: number, z: number): boolean =>
  hasFeature(world, x, z) || world.doorways.some((door) => !door.id.startsWith('gap:') && within(door, x, z));

/** Levanta una hilera de muros lisos; donde ya había otro, lo cambia. */
export function addWalls(floor: FloorDef, world: World, pieces: readonly Piece[]): void {
  for (const piece of pieces) {
    if (hasFeature(world, piece.x, piece.z)) throw new Error('Ahí hay una ventana o pizarra: quítala primero.');
    const key = edgeOf(piece);
    for (const item of world.placements) {
      if (key && item.kind === 'furniture' && edgeOf(item) === key) removePlacement(floor, world, item, false);
    }
    addPiece(floor, world, piece, nearestRoom(world, piece.x, piece.z).id);
  }
}

/** Coloca una pieza donde corresponda: en el contorno de la sala o suelta. Devuelve su ID. */
export function addPiece(floor: FloorDef, world: World, piece: Piece, roomId: string): string {
  const { model, x, z, rotation } = piece;
  const key = edgeOf(piece);
  if (key && sidesOf(world.rooms, key).length > 0 && !isCovered(world, x, z)) {
    setWall(floor, world, key, model);
    return key;
  }
  const room = world.rooms.find(({ id }) => id === roomId)!;
  const target = roomDef(floor, roomId);
  const item: FurnitureDef = {
    id: freeId(target.furniture, model.replace(/_\d+x\d+$/, '')), model, at: [round(x - room.minX), round(z - room.minZ)],
  };
  if (rotation) item.rotation = rotation;
  target.furniture.push(item);
  return `${roomId}/${item.id}`;
}

/** Quita del mapa un muro, ventana, puerta o mueble; `openGap` deja abierto el tramo que ocupaba. */
export function removePlacement(floor: FloorDef, world: World, { id, kind, model, x, z }: Placement, openGap: boolean): void {
  if (kind === 'door') {
    delete floor.connections.find((connection) => connection.id === id)!.door;
    return;
  }
  if (kind === 'wall' && isPlainWall(model)) {
    setWall(floor, world, id, null);
    return;
  }
  for (const room of floor.rooms) {
    room.furniture = room.furniture.filter((item) => `${room.id}/${item.id}` !== id);
    const feature = room.northWall?.find((candidate) => `${room.id}/${candidate.model}@${candidate.at}` === id);
    if (!feature) continue;
    room.northWall = room.northWall!.filter((candidate) => candidate !== feature);
    const [width] = nominalSize(model);
    for (let i = 0; openGap && i < width; i++) setWall(floor, world, hKey(x - width / 2 + i, z), null);
  }
}

/** Abre el hueco de una puerta de dos celdas y la coloca. */
export function addDoor(floor: FloorDef, world: World, piece: Piece, roomId: string): string {
  const { x, z, rotation, model } = piece;
  const opening = world.doorways.find((door) =>
    !door.id.startsWith('gap:') && (door.minX + door.maxX) / 2 === x && (door.minZ + door.maxZ) / 2 === z);
  const connection = floor.connections.find(({ id }) => id === opening?.id);
  if (connection && !connection.door && connection.width === 2) {
    connection.door = model;
    return connection.id;
  }

  const horizontal = rotation % 180 === 0;
  for (const shift of [-0.5, 0.5]) {
    const middle = horizontal ? { x: x + shift, z } : { x, z: z + shift };
    if (isCovered(world, middle.x, middle.z)) throw new Error('Ahí ya hay una ventana, pizarra o puerta: quítala primero.');
    const key = edgeOf({ model: horizontal ? 'wall_1x1' : 'sideWall_1x1', ...middle, rotation: 0 })!;
    setWall(floor, world, key, sidesOf(world.rooms, key).length > 0 ? null : undefined);
    const loose = world.placements.filter((item) => item.kind === 'furniture' && edgeOf(item) === key);
    for (const item of loose) removePlacement(floor, world, item, false);
  }
  return addPiece(floor, world, piece, roomId);
}

/** Pinta suelo en un área; `null` lo quita. Con `fence` rodea de muros lo que quede fuera de las salas. */
export function paintFloor(floor: FloorDef, world: World, area: Rect, paint: FloorId | null, fence: boolean): void {
  const owner = nearestRoom(world, (area.minX + area.maxX) / 2, (area.minZ + area.maxZ) / 2);
  const added: [number, number][] = [];
  for (let x = area.minX; x < area.maxX; x++) {
    for (let z = area.minZ; z < area.maxZ; z++) {
      const room = findRoom(world, x + 0.5, z + 0.5) ?? owner;
      if (distanceTo(room, x, z) > REACH) throw new Error('Demasiado lejos del edificio.');
      const local = [x - room.minX, z - room.minZ] as const;
      const isInside = local[0] >= 0 && local[1] >= 0 && x < room.maxX && z < room.maxZ;
      const target = roomDef(floor, room.id);
      const tiles = Object.fromEntries(
        Object.entries(target.tiles ?? {})
          .map(([name, cells]) => [name, cells.filter(([a, b]) => a !== local[0] || b !== local[1])] as const)
          .filter(([, cells]) => cells.length > 0),
      ) as NonNullable<RoomDef['tiles']>;
      const isDefault = isInside ? paint === target.floor : paint === null;
      if (!isDefault) (tiles[paint ?? 'none'] ??= []).push(local);
      if (Object.keys(tiles).length > 0) target.tiles = tiles;
      else delete target.tiles;
      if (!isInside && paint !== null) added.push([x, z]);
    }
  }
  if (!fence) return;

  const isAdded = new Set(added.map(([x, z]) => `${x},${z}`));
  const isVoid = (x: number, z: number) => !isAdded.has(`${x},${z}`) && floorAt(world, x + 0.5, z + 0.5) === null;
  const place = (model: ModelId, x: number, z: number) => {
    const piece = { model, x, z, rotation: 0 };
    if (!world.placements.some((item) => edgeOf(item) === edgeOf(piece))) addPiece(floor, world, piece, owner.id);
  };
  for (const [x, z] of added) {
    if (isVoid(x, z - 1)) place('wall_1x1', x + 0.5, z);
    if (isVoid(x, z + 1)) place('lowWall_1x1', x + 0.5, z + 1);
    if (isVoid(x - 1, z)) place('sideWall_1x1', x, z + 0.5);
    if (isVoid(x + 1, z)) place('sideWall_1x1', x + 1, z + 0.5);
  }
}

/** Quita una sala con todo lo que depende de ella. */
export function removeRoom(floor: FloorDef, id: string): void {
  if (floor.portals.some(({ room }) => room === id)) throw new Error('Tiene la escalera que une los pisos: no se puede quitar.');
  floor.rooms = floor.rooms.filter((room) => room.id !== id);
  floor.connections = floor.connections.filter(({ from, to }) => from !== id && to !== id);
  if (floor.npcs) floor.npcs = floor.npcs.filter(({ room }) => room !== id);
}
