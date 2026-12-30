import type { Facing, ModelId, Npc, Placement, Rect, World } from '../world/types.ts';
import type { Point } from './collision.ts';
import type { Player } from './player.ts';

export type Action =
  | 'computer' | 'printer' | 'circuits' | 'mirror' | 'board' | 'shop' | 'drinks' | 'coffee' | 'water'
  | 'books' | 'server' | 'locker' | 'tissues' | 'sofa' | 'toilet' | 'robot' | 'lift' | 'notes' | 'bag'
  | 'arcade' | 'pingpong' | 'foosball' | 'puff' | 'lost' | 'dishes' | 'brew' | 'microwave' | 'study' | 'table' | 'works'
  | 'bus' | 'lucy' | 'subway' | 'chou';

const ACTIONS: Partial<Record<ModelId, { action: Action; label: string }>> = {
  pc_1x1: { action: 'computer', label: 'Usar la computadora' },
  workstation_2x1: { action: 'computer', label: 'Usar la computadora' },
  teacher_2x1: { action: 'computer', label: 'Usar la laptop' },
  printer_1x1: { action: 'printer', label: 'Imprimir' },
  bench_3x1: { action: 'circuits', label: 'Armar un circuito' },
  sink_1x1: { action: 'mirror', label: 'Verse al espejo' },
  wall_board_4x1: { action: 'board', label: 'Escribir en la pizarra' },
  counter_5x1: { action: 'shop', label: 'Hablar con la vendedora' },
  shop_5x2: { action: 'shop', label: 'Hablar con la vendedora' },
  soda_1x2: { action: 'drinks', label: 'Elegir una bebida' },
  coffee_1x2: { action: 'coffee', label: 'Preparar un café' },
  cooler_1x1: { action: 'water', label: 'Servirse agua' },
  bookcase_2x2: { action: 'books', label: 'Revisar los libros' },
  server_1x2: { action: 'server', label: 'Mirar el servidor' },
  rack_1x1: { action: 'server', label: 'Mirar el rack' },
  lockers_1x1: { action: 'locker', label: 'Abrir el locker' },
  tissue_2x1: { action: 'tissues', label: 'Tomar un pañuelo' },
  sofa_3x1: { action: 'sofa', label: 'Descansar' },
  wc_1x1: { action: 'toilet', label: 'Usar el baño' },
  robot_1x1: { action: 'robot', label: 'Saludar al robot' },
  lift_3x3: { action: 'lift', label: 'Llamar al ascensor' },
  desk_1x1: { action: 'notes', label: 'Leer los apuntes' },
  bag_1x1: { action: 'bag', label: 'Mirar el bulto' },
  retroTv_2x1: { action: 'arcade', label: 'Jugar en la consola' },
  pingpong_4x2: { action: 'pingpong', label: 'Jugar ping pong' },
  foosball_3x2: { action: 'foosball', label: 'Jugar futbolín' },
  puff1_1x1: { action: 'puff', label: 'Tirarse en el puff' },
  puff2_1x1: { action: 'puff', label: 'Tirarse en el puff' },
  puff3_1x1: { action: 'puff', label: 'Tirarse en el puff' },
  lostShelf_2x1: { action: 'lost', label: 'Ver los objetos perdidos' },
  kitchenSink_2x1: { action: 'dishes', label: 'Usar la pila' },
  coffeemaker_1x1: { action: 'brew', label: 'Servirse café' },
  microwave_1x1: { action: 'microwave', label: 'Usar el microondas' },
  studyTable_4x2: { action: 'study', label: 'Estudiar un rato' },
  diningTable1_2x2: { action: 'table', label: 'Mirar la mesa' },
  diningTable2_2x2: { action: 'table', label: 'Mirar la mesa' },
  barrier_3x1: { action: 'works', label: 'Mirar la obra' },
  busStop_5x2: { action: 'bus', label: 'Esperar el bus interno' },
  counterLucy_5x1: { action: 'lucy', label: 'Pedir comida' },
  counterSubway_5x1: { action: 'subway', label: 'Pedir un sub' },
  counterChou_5x1: { action: 'chou', label: 'Pedir comida' },
};

export type Interaction =
  | { kind: 'npc'; label: string; npc: Npc }
  | { kind: 'object'; label: string; action: Action; placement: Placement };

const REACH = 1.15;
const DIRECTION: Record<Facing, readonly [x: number, z: number]> = { up: [0, -1], down: [0, 1], left: [-1, 0], right: [1, 0] };

/** Lo más cercano con lo que se puede interactuar, con preferencia por lo que se tiene de frente. */
export function nearbyInteraction(world: World, player: Player, look?: Point): Interaction | null {
  let best: Interaction | null = null;
  let bestScore = Infinity;
  const [facingX, facingZ] = look ? [look.x, look.z] : DIRECTION[player.facing];

  const consider = (rects: readonly Rect[], reach: number, create: () => Interaction) => {
    for (const { minX, maxX, minZ, maxZ } of rects) {
      const dx = Math.min(Math.max(player.x, minX), maxX) - player.x;
      const dz = Math.min(Math.max(player.z, minZ), maxZ) - player.z;
      const distance = Math.hypot(dx, dz);
      const ahead = distance === 0 ? 1 : (dx * facingX + dz * facingZ) / distance;
      if (distance > reach || ahead < 0.2) continue;
      const score = distance - ahead * 0.6;
      if (score >= bestScore) continue;
      bestScore = score;
      best = create();
    }
  };

  for (const npc of world.npcs) {
    if (npc.person === player.character) continue;
    consider([npc.body], REACH, () => ({ kind: 'npc', label: `Hablar con ${npc.name}`, npc }));
  }
  for (const placement of world.placements) {
    const entry = ACTIONS[placement.model];
    if (entry) consider(placement.footprint, REACH, () => ({ kind: 'object', ...entry, placement }));
  }
  return best;
}

/** Identifica una pizarra por su sala y su orden, para que moverla no borre lo escrito. */
export function boardKey(world: World, { id, room }: Placement): string {
  const boards = world.placements.filter((other) => other.model === 'wall_board_4x1' && other.room === room);
  return `${room}:${boards.findIndex((board) => board.id === id)}`;
}
