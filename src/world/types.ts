import type { PersonId } from '../game/characters.ts';
import type { Cells } from './ground.ts';
import type { MODELS } from './models.generated.ts';

export type ModelId = keyof typeof MODELS;
export type WallFeatureId = Extract<ModelId, `wall_${string}_${string}`>;
export type FloorId = 'asphalt' | 'ballast' | 'bathroom' | 'classroom' | 'grass' | 'hall' | 'lab' | 'plaza' | 'sidewalk' | 'study' | 'wood';
export type SignId =
  | '101' | '102' | '103' | '104' | '105' | '106' | '107' | 'aula' | 'baths' | 'down' | 'exit'
  | 'library' | 'locks' | 'men' | 'shop' | 'study' | 'tears' | 'up' | 'women';
export type Side = 'north' | 'south' | 'east' | 'west';
export type Facing = 'down' | 'left' | 'right' | 'up';
export type Vec2 = readonly [x: number, z: number];

/** Ajuste de una pieza suelta de un mueble (la laptop de un escritorio), relativo a él. */
export interface PartDef {
  offset?: Vec2;
  rotation?: number;
  hidden?: boolean;
}

/** `at` es el centro de la base, en celdas desde la esquina noroeste de la habitación; `rotation`, en grados. */
export interface FurnitureDef {
  id: string;
  model: ModelId;
  at: Vec2;
  rotation?: number;
  parts?: Record<string, PartDef>;
}

/** Sustituye módulos de la pared norte desde la celda `at` (el ancho sale del modelo). */
export interface WallFeatureDef {
  model: WallFeatureId;
  at: number;
}

/** Cambia un tramo del contorno de la sala; `at` cuenta celdas desde su esquina noroeste y null lo quita. */
export interface WallDef {
  side: Side;
  at: number;
  model: ModelId | null;
}

/** Letrero dibujado (`sign`) o con texto propio (`text`); `at` es su centro. */
export interface SignDef {
  id: string;
  sign?: SignId;
  text?: string;
  at: Vec2;
}

export interface RoomDef {
  id: string;
  name: string;
  size: Vec2;
  floor: FloorId;
  /** Se ve siempre; las demás quedan en sombra hasta acercarse a su puerta. */
  visible?: boolean;
  /** Está a la vista pero no se puede entrar. */
  closed?: boolean;
  /** Al aire libre: su contorno no tiene muros. */
  open?: boolean;
  northWall?: WallFeatureDef[];
  walls?: WallDef[];
  /** Celdas con otro suelo, sin suelo (`none`) o añadidas fuera de la sala. */
  tiles?: Partial<Record<FloorId | 'none', Vec2[]>>;
  signs?: SignDef[];
  furniture: FurnitureDef[];
}

/** Pega `to` al lado `side` de `from` y abre el muro compartido. */
export interface ConnectionDef {
  id: string;
  from: string;
  side: Side;
  /** Primera celda de la apertura, medida en la pared de `from`. */
  at: number;
  to: string;
  /** La misma celda, medida en la pared de `to`. */
  toAt: number;
  width: number;
  door?: ModelId;
}

export interface LocationDef {
  floor: string;
  room: string;
  at: Vec2;
  facing: Facing;
}

/** Lleva a otro portal al llegar al final de una escalera o al cruzar una puerta. */
export type PortalDef = {
  id: string;
  room: string;
  to: { floor: string; portal: string };
} & (
  | { /** ID de un mueble de `room`. */ stairs: string }
  | { stairs?: undefined; /** Esquinas de la zona que se cruza, desde la sala. */ zone: readonly [minX: number, minZ: number, maxX: number, maxZ: number]; arrive: Vec2; facing: Facing }
);

export interface NpcDef {
  id: string;
  person: PersonId;
  room: string;
  at: Vec2;
  facing: Facing;
  /** Puntos por los que camina sin parar, volviendo siempre a `at`. */
  route?: Vec2[];
  /** Zona de la sala por la que pasea al azar: [minX, minZ, maxX, maxZ]. */
  wander?: readonly [minX: number, minZ: number, maxX: number, maxZ: number];
}

/** Todo en coordenadas del piso. */
export interface TrafficDef {
  routes: Vec2[][];
  /** Pasos peatonales donde los carros ceden: [minX, minZ, maxX, maxZ]. */
  crossings: (readonly [number, number, number, number])[];
  /** Carros por ruta. */
  cars: number;
}

export interface FloorDef {
  name: string;
  /** Terreno que rodea el edificio; sin él se ve el vacío. */
  outdoor?: FloorId;
  rooms: RoomDef[];
  connections: ConnectionDef[];
  portals: PortalDef[];
  npcs?: NpcDef[];
  /** Límites invisibles, en coordenadas del piso: [minX, minZ, maxX, maxZ]. */
  blocks?: (readonly [number, number, number, number])[];
  traffic?: TrafficDef;
}

export interface BuildingDef {
  floors: Record<string, FloorDef>;
  spawn: LocationDef;
}

export interface Rect {
  minX: number;
  minZ: number;
  maxX: number;
  maxZ: number;
}

/** Instancia colocada en el mundo: la usan tanto el render como las colisiones. */
export interface Placement {
  id: string;
  kind: 'wall' | 'door' | 'furniture';
  model: ModelId;
  /** Habitación a la que pertenece; null en los muros compartidos. */
  room: string | null;
  x: number;
  z: number;
  rotation: number;
  scale: readonly [x: number, y: number, z: number];
  height: number;
  parts: Readonly<Record<string, PartDef>>;
  /** Superficie ocupada: nada más puede colocarse ahí. */
  footprint: readonly Rect[];
  /** Lo que bloquea al jugador; en una escalera, solo las barandas. */
  boxes: readonly Rect[];
}

export interface Room extends Rect {
  id: string;
  name: string;
  floor: FloorId;
  visible: boolean;
  closed: boolean;
  /** Al aire libre, sin muros ni techo. */
  open: boolean;
}

/** Apertura entre dos habitaciones; el rectángulo no tiene grosor. */
export interface Doorway extends Rect {
  id: string;
  rooms: readonly [string, string];
  /** Tiene puerta; sin ella las dos salas son un mismo espacio. */
  closable: boolean;
}

export interface Location {
  floor: string;
  x: number;
  z: number;
  facing: Facing;
}

export interface Portal {
  id: string;
  zones: readonly Rect[];
  to: Location;
}

export interface Npc {
  id: string;
  person: PersonId;
  name: string;
  room: string;
  x: number;
  z: number;
  facing: Facing;
  body: Rect;
  route: readonly { x: number; z: number }[];
  wander: Rect | null;
  /** Superficie por la que pasa: ningún mueble puede ocuparla. */
  track: readonly Rect[];
  /** Columna de la hoja que se muestra. */
  column: number;
  talking: boolean;
}

export interface SignPlacement {
  id: string;
  room: string;
  sign: SignId | null;
  text: string | null;
  x: number;
  z: number;
}

/** Un piso ya compilado. */
export interface World {
  name: string;
  outdoor: FloorId | null;
  rooms: readonly Room[];
  cells: Cells;
  placements: readonly Placement[];
  doorways: readonly Doorway[];
  signs: readonly SignPlacement[];
  colliders: readonly Rect[];
  ramps: readonly Placement[];
  portals: readonly Portal[];
  npcs: readonly Npc[];
  traffic: { routes: readonly { x: number; z: number }[][]; crossings: readonly Rect[]; cars: number } | null;
}

export interface Building {
  floors: ReadonlyMap<string, World>;
  spawn: Location;
}
