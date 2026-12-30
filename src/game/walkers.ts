import { bodyAt, moveNpc } from '../world/npc.ts';
import { overlaps } from '../world/rect.ts';
import type { Facing, Npc, Rect, World } from '../world/types.ts';
import { sheetOf } from './characters.ts';
import { feetAt, type Point } from './collision.ts';

const SPEED = 1.5;
const PERSONAL_SPACE = 0.06;
/** Si el jugador le corta el paso más de este tiempo, da la vuelta. */
const PATIENCE_SECONDS = 1.5;

interface Walk {
  target: number;
  step: 1 | -1;
  travelled: number;
  blocked: number;
}

const walks = new WeakMap<Npc, Walk>();

export const towards = (dx: number, dz: number): Facing =>
  Math.abs(dx) > Math.abs(dz) ? (dx > 0 ? 'right' : 'left') : dz > 0 ? 'down' : 'up';

/** Hace avanzar por su recorrido a quienes tienen uno; quien está conversando se detiene. */
export function updateWalkers(world: World, player: Point, dt: number): void {
  for (const npc of world.npcs) {
    if (npc.wander) stroll(npc, npc.wander, player, dt);
    else if (npc.route.length > 1) advance(npc, player, dt);
  }
}

interface Stroll {
  target: Point;
  rest: number;
  travelled: number;
}
const strolls = new WeakMap<Npc, Stroll>();
const MAX_REST = 3;

/** Pasea en tramos rectos hacia puntos al azar, con pausas. */
function stroll(npc: Npc, area: Rect, player: Point, dt: number): void {
  const { idle, walk: cycle } = sheetOf(npc.person);
  const state = strolls.get(npc) ?? { target: { x: npc.x, z: npc.z }, rest: Math.random() * MAX_REST, travelled: 0 };
  strolls.set(npc, state);
  state.rest -= dt;
  if (npc.talking || state.rest > 0) {
    npc.column = idle;
    return;
  }
  const [dx, dz] = [state.target.x - npc.x, state.target.z - npc.z];
  const distance = Math.hypot(dx, dz);
  if (distance < 0.001) {
    const sideways = Math.random() < 0.7;
    state.target = sideways
      ? { x: area.minX + Math.random() * (area.maxX - area.minX), z: npc.z }
      : { x: npc.x, z: area.minZ + Math.random() * (area.maxZ - area.minZ) };
    if (Math.random() < 0.3) state.rest = Math.random() * MAX_REST;
    return;
  }
  const move = Math.min(SPEED * dt, distance);
  const [x, z] = [npc.x + (dx / distance) * move, npc.z + (dz / distance) * move];
  npc.facing = towards(dx, dz);
  const { minX, maxX, minZ, maxZ } = bodyAt(x, z);
  const space = { minX: minX - PERSONAL_SPACE, maxX: maxX + PERSONAL_SPACE, minZ: minZ - PERSONAL_SPACE, maxZ: maxZ + PERSONAL_SPACE };
  if ((player.x - npc.x) * dx + (player.z - npc.z) * dz > 0 && overlaps(space, feetAt(player.x, player.z))) {
    npc.column = idle;
    state.rest = 0.8;
    state.target = { x: npc.x, z: npc.z };
    return;
  }
  state.travelled += move;
  moveNpc(npc, x, z);
  npc.column = cycle[Math.floor((state.travelled * cycle.length) / 2) % cycle.length]!;
}

function advance(npc: Npc, player: Point, dt: number): void {
  const { idle, walk: cycle } = sheetOf(npc.person);
  const walk = walks.get(npc) ?? { target: 1, step: 1, travelled: 0, blocked: 0 };
  walks.set(npc, walk);
  if (npc.talking) {
    npc.column = idle;
    return;
  }

  const count = npc.route.length;
  const target = npc.route[walk.target]!;
  const [dx, dz] = [target.x - npc.x, target.z - npc.z];
  const distance = Math.hypot(dx, dz);
  if (distance < 0.001) {
    walk.target = (walk.target + walk.step + count) % count;
    return;
  }

  const move = Math.min(SPEED * dt, distance);
  const [x, z] = [npc.x + (dx / distance) * move, npc.z + (dz / distance) * move];
  const { minX, maxX, minZ, maxZ } = bodyAt(x, z);
  const space = { minX: minX - PERSONAL_SPACE, maxX: maxX + PERSONAL_SPACE, minZ: minZ - PERSONAL_SPACE, maxZ: maxZ + PERSONAL_SPACE };
  const approaching = (player.x - npc.x) * dx + (player.z - npc.z) * dz > 0;
  npc.facing = towards(dx, dz);
  if (approaching && overlaps(space, feetAt(player.x, player.z))) {
    npc.column = idle;
    walk.blocked += dt;
    if (walk.blocked < PATIENCE_SECONDS) return;
    walk.blocked = 0;
    walk.step = walk.step === 1 ? -1 : 1;
    walk.target = (walk.target + walk.step + count) % count;
    return;
  }

  walk.blocked = 0;
  walk.travelled += move;
  moveNpc(npc, x, z);
  // Un ciclo completo son dos pasos: unas dos celdas.
  npc.column = cycle[Math.floor((walk.travelled * cycle.length) / 2) % cycle.length]!;
}
