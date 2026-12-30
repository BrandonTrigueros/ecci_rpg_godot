import {
  CanvasTexture,
  Group,
  MathUtils,
  Mesh,
  MeshBasicMaterial,
  MeshLambertMaterial,
  type Object3D,
  PlaneGeometry,
  SRGBColorSpace,
  type Texture,
} from 'three';
import { footprint, rotate } from '../world/geometry.ts';
import { groundRects } from '../world/ground.ts';
import { isContour, isStructure, partBoxes } from '../world/placement.ts';
import { union } from '../world/rect.ts';
import type { FloorId, Placement, Rect, Room, SignId, SignPlacement, World } from '../world/types.ts';
import { WALKABLES } from '../world/walkable.ts';
import { loadImage, loadModel, loadTexture, once, pixelated } from './assets.ts';
import { createShafts } from './atmosphere.ts';
import { PIXELS_PER_CELL } from './camera.ts';
import type { FloorSurface } from './realism/realism.ts';
import { shadeByRoom } from './roomShade.ts';
import { drawLabel, LABELS } from './signLabel.ts';

const FLOOR_VARIANTS = [1, 2, 3];
const SIGN_HEIGHT = 1.35;
const OUTDOOR_MARGIN = 26;

export interface PlacedObject {
  placement: Pick<Placement, 'boxes' | 'height'>;
  object: Object3D;
  /** Sala con la que se oculta; null si se dibuja siempre. */
  room: string | null;
  /** Recortado o girado para verse desde arriba: a pie lo sustituye el interior. */
  aerial?: boolean;
}

/** Pega lo dibujado sobre la superficie blanca del modelo de una pizarra. */
export function attachDrawing(board: Object3D, map: Texture): void {
  board.getObjectByName('drawing')?.removeFromParent();
  const drawing = new Mesh(new PlaneGeometry(3.8, 0.93), shadeByRoom(new MeshLambertMaterial({ map })));
  drawing.name = 'drawing';
  drawing.position.set(0, 1.095, 0.245);
  drawing.raycast = () => {};
  board.add(drawing);
  drawing.updateMatrixWorld();
}

/** Copia del modelo ya colocada, girada y con sus piezas sueltas en su sitio. */
export async function instantiate({ id, model, x, z, rotation, scale, parts }: Placement): Promise<Object3D> {
  const object = (await loadModel(model)).clone();
  object.name = id;
  object.position.set(x, 0, z);
  object.rotation.y = MathUtils.degToRad(rotation);
  object.scale.set(...scale);

  const { pieces } = partBoxes(model);
  for (const [name, { offset = [0, 0], rotation: turn = 0, hidden = false }] of Object.entries(parts)) {
    const node = object.getObjectByName(name);
    const box = pieces[name];
    if (!node || !box) continue;
    // Gira sobre el centro de la pieza, no sobre el origen del mueble.
    const [centerX, centerZ] = [(box[0] + box[2]) / 2, (box[1] + box[3]) / 2];
    const [dx, dz] = rotate(node.position.x - centerX, node.position.z - centerZ, turn);
    node.position.x = centerX + dx + offset[0];
    node.position.z = centerZ + dz + offset[1];
    node.rotation.y = MathUtils.degToRad(turn);
    node.visible = !hidden;
  }
  return object;
}

export async function buildEnvironment(world: World) {
  const root = new Group();

  const objects: PlacedObject[] = await Promise.all(
    world.placements.map(async (placement) => ({
      // Las escaleras no se atenúan: el personaje camina por encima.
      placement: WALKABLES[placement.model] ? { boxes: [], height: 0 } : placement,
      object: await instantiate(placement),
      room: placement.kind === 'furniture' && !isStructure(placement.model) ? placement.room : null,
      aerial: isContour(placement),
    })),
  );
  const signs = await Promise.all(world.signs.map(createSign));
  const floors = await Promise.all(world.rooms.map((room) => createRoomFloor(world, room)));
  if (world.outdoor) floors.push(await createOutdoor(world, world.outdoor));
  objects.push(...signs, ...createShafts(world));

  root.add(...objects.map(({ object }) => object), ...floors);

  // El entorno no se mueve: evita recalcular miles de matrices por fotograma.
  root.updateMatrixWorld(true);
  root.traverse((object) => {
    object.matrixAutoUpdate = false;
  });

  const dispose = () => {
    for (const { geometry, material } of floors) {
      geometry.dispose();
      material.map?.dispose();
      material.dispose();
    }
    for (const { object } of signs) {
      object.geometry.dispose();
      object.material.dispose();
    }
  };
  return { root, objects, dispose };
}

/** Terreno alrededor del edificio. */
async function createOutdoor(world: World, floor: FloorId) {
  const { minX, minZ, maxX, maxZ } = union(groundRects(world));
  const area = {
    minX: minX - OUTDOOR_MARGIN,
    minZ: minZ - OUTDOOR_MARGIN,
    maxX: maxX + OUTDOOR_MARGIN,
    maxZ: maxZ + OUTDOOR_MARGIN,
  };
  const outdoor = await createFloor('outdoor', area, 0.5, () => floor);
  outdoor.position.y = -0.03;
  return outdoor;
}

/** Suelo de una sala con sus baldosas cambiadas, huecos y ampliaciones. */
function createRoomFloor({ cells, ramps }: World, room: Room) {
  const holes = ramps.flatMap(({ model, x, z, rotation }) => {
    const hole = WALKABLES[model]?.hole;
    return hole ? footprint(hole, x, z, rotation) : [];
  });
  const own = new Map([...cells].filter(([, cell]) => cell.room === room.id).map(([key, { floor }]) => [key, floor]));
  const area = union(groundRects({ rooms: [room], cells: new Map([...cells].filter(([key]) => own.has(key))) }));
  return createFloor(`floor:${room.id}`, area, 1, (x, z) => {
    const changed = own.get(`${x},${z}`);
    if (changed !== undefined) return changed;
    return x >= room.minX && x < room.maxX && z >= room.minZ && z < room.maxZ ? room.floor : null;
  }, holes);
}

const loadTiles = once((floor: FloorId) => Promise.all(FLOOR_VARIANTS.map((n) => loadImage(`/floors/${floor}_${n}.png`))));

/** Compone las baldosas en una sola textura; `detail` reduce su resolución en superficies enormes. */
async function createFloor(
  name: string, area: Rect, detail: number, floorOf: (x: number, z: number) => FloorId | null, holes: readonly Rect[] = [],
): Promise<Mesh<PlaneGeometry, MeshLambertMaterial>> {
  const used = new Set<FloorId>();
  for (let x = area.minX; x < area.maxX; x++) {
    for (let z = area.minZ; z < area.maxZ; z++) {
      const floor = floorOf(x, z);
      if (floor) used.add(floor);
    }
  }
  const tiles = new Map(await Promise.all([...used].map(async (floor) => [floor, await loadTiles(floor)] as const)));
  const width = area.maxX - area.minX;
  const depth = area.maxZ - area.minZ;
  const size = PIXELS_PER_CELL * detail;

  const canvas = document.createElement('canvas');
  canvas.width = width * size;
  canvas.height = depth * size;
  const context = canvas.getContext('2d')!;
  context.imageSmoothingEnabled = false;
  for (let x = 0; x < width; x++) {
    for (let z = 0; z < depth; z++) {
      const floor = floorOf(area.minX + x, area.minZ + z);
      if (floor) context.drawImage(tiles.get(floor)![tileVariant(x, z)]!, x * size, z * size, size, size);
    }
  }
  for (const { minX, minZ, maxX, maxZ } of holes) {
    context.clearRect((minX - area.minX) * size, (minZ - area.minZ) * size, (maxX - minX) * size, (maxZ - minZ) * size);
  }

  const map = pixelated(new CanvasTexture(canvas));
  map.colorSpace = SRGBColorSpace;
  const floor = new Mesh(new PlaneGeometry(width, depth), shadeByRoom(new MeshLambertMaterial({ map, alphaTest: 0.5 })));
  floor.name = name;
  const surface: FloorSurface = { width, depth, ids: Array.from({ length: width * depth }, (_, i) => floorOf(area.minX + (i % width), area.minZ + Math.floor(i / width))) };
  floor.userData.floors = surface;
  floor.rotation.x = -Math.PI / 2;
  floor.position.set(area.minX + width / 2, 0, area.minZ + depth / 2);
  floor.receiveShadow = true;
  return floor;
}

function tileVariant(x: number, z: number): number {
  const hash = Math.imul(x * 73856093 ^ z * 19349663, 0x5bd1e995) >>> 16;
  return hash % 10 < 7 ? 0 : 1 + (hash % 2);
}

const labelTexture = (text: string, color?: string): Texture => {
  const map = pixelated(new CanvasTexture(drawLabel(text, color)));
  map.colorSpace = SRGBColorSpace;
  return map;
};
const loadTextSign = once(async (text: string) => labelTexture(text));
const loadDrawnSign = once(async (id: SignId) => {
  const label = LABELS[id];
  return label ? labelTexture(label.text, label.color) : loadTexture(`/signs/${id}.png`);
});

export const loadSign = ({ sign, text }: Pick<SignPlacement, 'sign' | 'text'>): Promise<Texture> => (sign ? loadDrawnSign(sign) : loadTextSign(text || '...'));

export async function createSign({ id, sign: drawn, text, x, z }: SignPlacement) {
  const map = await loadSign({ sign: drawn, text });
  const { width, height } = map.image as { width: number; height: number };
  const size = [width / PIXELS_PER_CELL, height / PIXELS_PER_CELL] as const;
  const sign = new Mesh(new PlaneGeometry(...size), new MeshBasicMaterial({ map, alphaTest: 0.5 }));
  sign.name = id;
  // Compensa el escorzo vertical de la cámara para que el texto conserve su proporción.
  sign.scale.y = 1.5;
  const minX = x - size[0] / 2;
  sign.position.set(x, SIGN_HEIGHT, z + 0.02);
  const placement = {
    boxes: [{ minX, maxX: minX + size[0], minZ: z, maxZ: z + 0.02 }],
    height: SIGN_HEIGHT + (size[1] * sign.scale.y) / 2,
  };
  return { placement, object: sign, room: null, aerial: true };
}
