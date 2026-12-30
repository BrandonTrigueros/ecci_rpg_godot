import { footprint, rotate } from './geometry.ts';
import { buildCells } from './ground.ts';
import { layoutRooms } from './layout.ts';
import { createNpc } from './npc.ts';
import { createPlacement } from './placement.ts';
import type {
  Building, BuildingDef, FloorDef, FurnitureDef, Location, Placement, PortalDef, Room, World,
} from './types.ts';
import { WALKABLES } from './walkable.ts';
import { buildWalls } from './walls.ts';

const toRect = ([minX, minZ, maxX, maxZ]: readonly [number, number, number, number]) => ({ minX, minZ, maxX, maxZ });

function trafficFrom({ traffic }: FloorDef): World['traffic'] {
  if (!traffic) return null;
  const { routes, crossings, cars } = traffic;
  return { routes: routes.map((route) => route.map(([x, z]) => ({ x, z }))), crossings: crossings.map(toRect), cars };
}

/** Convierte los mapas de src/maps en el edificio que consumen lógica y render. */
export function compileBuilding(def: BuildingDef): Building {
  const drafts = new Map(
    Object.entries(def.floors).map(([id, floor]) => {
      const rooms = layoutRooms(floor);
      return [id, { rooms, ...buildFloor(floor, rooms) }] as const;
    }),
  );

  const findStairs = (floor: string, portal: PortalDef) => {
    const stairs = drafts.get(floor)?.placements.find(({ id }) => id === `${portal.room}/${portal.stairs}`);
    const walkable = stairs && WALKABLES[stairs.model];
    if (!walkable) throw new Error(`Una escalera del piso "${floor}" conecta con otro piso y no se puede quitar.`);
    return { stairs, walkable };
  };
  const roomOf = (floor: string, { id, room }: PortalDef): Room => {
    const found = drafts.get(floor)?.rooms.get(room);
    if (!found) throw new Error(`La puerta "${id}" usa una habitación inexistente: "${room}".`);
    return found;
  };
  const arrival = ({ floor, portal }: PortalDef['to']): Location => {
    const target = def.floors[floor]?.portals.find(({ id }) => id === portal);
    if (!target) throw new Error(`No existe la llegada "${portal}" en "${floor}".`);
    if (target.stairs === undefined) {
      const { minX, minZ } = roomOf(floor, target);
      return { floor, x: minX + target.arrive[0], z: minZ + target.arrive[1], facing: target.facing };
    }
    const { stairs, walkable } = findStairs(floor, target);
    const [dx, dz] = rotate(...walkable.foot, stairs.rotation);
    const facing = Math.abs(dx) > Math.abs(dz) ? (dx > 0 ? 'right' : 'left') : dz > 0 ? 'down' : 'up';
    return { floor, x: stairs.x + dx, z: stairs.z + dz, facing };
  };

  const floors = [...drafts].map(([id, { rooms, cells, placements, doorways, signs, guards }]): [string, World] => [
    id,
    {
      name: def.floors[id]!.name,
      outdoor: def.floors[id]!.outdoor ?? null,
      rooms: [...rooms.values()],
      cells,
      placements,
      doorways,
      signs,
      colliders: [...placements.flatMap(({ boxes }) => boxes), ...guards, ...(def.floors[id]!.blocks ?? []).map(toRect)],
      traffic: trafficFrom(def.floors[id]!),
      ramps: placements.filter(({ model }) => WALKABLES[model]),
      portals: def.floors[id]!.portals.map((portal) => {
        if (portal.stairs === undefined) {
          const { minX: x, minZ: z } = roomOf(id, portal);
          const [minX, minZ, maxX, maxZ] = portal.zone;
          return { id: portal.id, zones: [{ minX: x + minX, minZ: z + minZ, maxX: x + maxX, maxZ: z + maxZ }], to: arrival(portal.to) };
        }
        const { stairs, walkable } = findStairs(id, portal);
        const zones = footprint(walkable.end, stairs.x, stairs.z, stairs.rotation);
        return { id: portal.id, zones, to: arrival(portal.to) };
      }),
      npcs: (def.floors[id]!.npcs ?? []).map((npc) => createNpc(npc, rooms.get(npc.room))),
    },
  ]);

  const { floor, room: roomId, at, facing } = def.spawn;
  const room = drafts.get(floor)?.rooms.get(roomId);
  if (!room) throw new Error(`El inicio usa una habitación inexistente: "${roomId}".`);
  return { floors: new Map(floors), spawn: { floor, x: room.minX + at[0], z: room.minZ + at[1], facing } };
}

export function placeFurniture(room: Room, { id, model, at, rotation, parts }: FurnitureDef): Placement {
  return createPlacement({
    id: `${room.id}/${id}`, kind: 'furniture', model, room: room.id, x: room.minX + at[0], z: room.minZ + at[1], rotation, parts,
  });
}

function buildFloor(def: FloorDef, rooms: Map<string, Room>) {
  const cells = buildCells(def, rooms);
  const { placements, doorways, signs, guards } = buildWalls(def, rooms, cells);
  for (const { id, furniture } of def.rooms) {
    placements.push(...furniture.map((item) => placeFurniture(rooms.get(id)!, item)));
  }
  return { cells, placements, doorways, signs, guards };
}
