import {
  BackSide, BoxGeometry, type BufferGeometry, CanvasTexture, DoubleSide, Group, InstancedMesh, type Material, Matrix4, Mesh, MeshBasicMaterial, MeshLambertMaterial,
  Path, PlaneGeometry, RepeatWrapping, Shape, ShapeGeometry, SRGBColorSpace, type Texture, Vector3, Quaternion,
} from 'three';
import { cellKey } from '../world/ground.ts';
import { isContour, isWall, nominalSize } from '../world/placement.ts';
import type { Placement, Rect, Room, SignPlacement, World } from '../world/types.ts';
import { WALKABLES } from '../world/walkable.ts';
import { loadModel, pixelated } from './assets.ts';
import { PIXELS_PER_CELL } from './camera.ts';
import { loadSign } from './environment.ts';

export const CEILING_HEIGHT = 2.5;
const WALL_HEIGHT = 1.95;
const WALL_DEPTH = 0.44;
const SIGN_HEIGHT = 1.45;
/** Separación entre el eje del muro y lo que cuelga de él. */
const MOUNT = 0.25;
const SHAFT_HEIGHT = 2.6;
const CEILING_TILES = 4;

const contains = (r: Rect, x: number, z: number) => x >= r.minX && x <= r.maxX && z >= r.minZ && z <= r.maxZ;
const isVertical = ({ id }: Placement) => id.startsWith('v:');

/** Lo que falta para recorrer un piso a pie: muros completos, dinteles, techo y letreros en la pared. */
export async function createInterior(world: World) {
  const group = new Group();
  group.visible = false;
  const rooms = world.rooms.filter(({ open }) => !open);
  const walls = world.placements.filter((item) => item.kind === 'wall' && !item.id.startsWith('post:') && isWall(item.model) && (isContour(item) || item.height > 1.9));

  if (rooms.length > 0) {
    group.add(await createWalls(walls), createLintels(world, walls), createCeiling(world, rooms), ...createShafts(world), ...createExits(world, rooms));
  }
  const signs = await Promise.all(world.signs.map((sign) => mountSign(sign, world.rooms.find(({ id }) => id === sign.room)!)));
  for (const sign of signs) group.add(sign);

  group.updateMatrixWorld(true);
  group.traverse((object) => {
    object.matrixAutoUpdate = false;
    object.raycast = () => {};
  });
  const dispose = () => group.traverse((object) => {
    if (!(object instanceof Mesh)) return;
    if (!object.userData.shared) (object.geometry as BufferGeometry).dispose();
    (object.material as Material).dispose();
    if (object instanceof InstancedMesh) object.dispose();
  });
  return { group, dispose };
}

const transform = (x: number, y: number, z: number, [sx, sy, sz]: readonly [number, number, number], turned = false) =>
  new Matrix4().compose(new Vector3(x, y, z), new Quaternion().setFromAxisAngle(new Vector3(0, 1, 0), turned ? Math.PI / 2 : 0), new Vector3(sx, sy, sz));

function instanced(geometry: BufferGeometry, material: Material, matrices: readonly Matrix4[]): InstancedMesh {
  const mesh = new InstancedMesh(geometry, material, matrices.length);
  matrices.forEach((matrix, i) => mesh.setMatrixAt(i, matrix));
  mesh.receiveShadow = true;
  return mesh;
}

async function createWalls(walls: readonly Placement[]): Promise<InstancedMesh> {
  let source: Mesh | undefined;
  (await loadModel('wall_1x1')).traverse((child) => { if (child instanceof Mesh) source ??= child; });
  const matrices = walls.filter(isContour).map((wall) => transform(wall.x, 0, wall.z, [1, 1, 1], isVertical(wall)));

  // En las esquinas dos muros solo se tocan por el eje: un pilar tapa la muesca.
  const corners = new Map<string, { x: number; z: number; across: number; along: number }>();
  for (const wall of walls) {
    const half = nominalSize(wall.model)[0] / 2;
    for (const side of [-half, half]) {
      const [x, z] = isVertical(wall) ? [wall.x, wall.z + side] : [wall.x + side, wall.z];
      const corner = corners.get(`${x},${z}`) ?? { x, z, across: 0, along: 0 };
      corner[isVertical(wall) ? 'along' : 'across']++;
      corners.set(`${x},${z}`, corner);
    }
  }
  for (const { x, z, across, along } of corners.values()) {
    if (across === 1 && along === 1) matrices.push(transform(x, 0, z, [WALL_DEPTH + 0.02, 1, 1.02]));
  }
  // La copia pierde el oscurecido por salas, que a pie no se usa.
  const mesh = instanced(source!.geometry, (source!.material as Material).clone(), matrices);
  mesh.userData.shared = true;
  return mesh;
}

/** Franja entre el borde del muro, la puerta o la salida y el techo. */
function createLintels(world: World, walls: readonly Placement[]): InstancedMesh {
  const doors = new Map(world.placements.filter(({ kind }) => kind === 'door').map((door) => [door.id, door]));
  const band = (x: number, z: number, length: number, from: number, vertical: boolean) =>
    transform(x, (from + CEILING_HEIGHT) / 2, z, [length, CEILING_HEIGHT - from, WALL_DEPTH - 0.08], vertical);
  const matrices = walls.map((wall) => band(wall.x, wall.z, nominalSize(wall.model)[0], WALL_HEIGHT - 0.02, isVertical(wall)));
  for (const { id, minX, maxX, minZ, maxZ } of world.doorways) {
    const door = doors.get(id);
    if (!door) continue;
    const vertical = minX === maxX;
    matrices.push(band((minX + maxX) / 2, (minZ + maxZ) / 2, vertical ? maxZ - minZ : maxX - minX, door.height - 0.05, vertical));
  }
  for (const { x, z, width, vertical } of exitsOf(world, world.rooms)) matrices.push(band(x, z, width, WALL_HEIGHT - 0.02, vertical));
  return instanced(new BoxGeometry(1, 1, 1), new MeshLambertMaterial({ color: 0x9fb0a6 }), matrices);
}

function createCeiling(world: World, rooms: readonly Room[]): Mesh {
  const shafts = shaftsOf(world);
  const rectangle = <T extends Path>(path: T, { minX, minZ, maxX, maxZ }: Rect): T =>
    path.moveTo(minX, minZ).lineTo(maxX, minZ).lineTo(maxX, maxZ).lineTo(minX, maxZ).closePath() as T;
  const shapes = rooms.map((room) => {
    const shape = rectangle(new Shape(), room);
    shape.holes.push(...shafts.filter(({ minX, minZ }) => contains(room, minX, minZ)).map((shaft) => rectangle(new Path(), shaft)));
    return shape;
  });
  for (const [key, { floor }] of world.cells) {
    const [x, z] = key.split(',').map(Number) as [number, number];
    if (floor === null || world.rooms.some((room) => contains(room, x + 0.5, z + 0.5)) || cellKey(x, z) !== key) continue;
    shapes.push(rectangle(new Shape(), { minX: x, minZ: z, maxX: x + 1, maxZ: z + 1 }));
  }
  const map = paint(128, 128, (c) => {
    c.fillStyle = '#c9c8bd';
    c.fillRect(0, 0, 128, 128);
    for (let i = 0; i < 700; i++) {
      c.fillStyle = i % 2 ? '#bdbcb0' : '#d3d2c8';
      c.fillRect(Math.floor(Math.random() * 128), Math.floor(Math.random() * 128), 1, 1);
    }
    c.fillStyle = '#8d9089';
    for (let i = 0; i < 128; i += 32) {
      c.fillRect(i, 0, 1, 128);
      c.fillRect(0, i, 128, 1);
    }
    c.fillStyle = '#7b807c';
    c.fillRect(34, 50, 60, 28);
    c.fillStyle = '#fffbe9';
    c.fillRect(36, 52, 56, 10);
    c.fillRect(36, 66, 56, 10);
  });
  map.wrapS = map.wrapT = RepeatWrapping;
  // Las coordenadas de la forma están en celdas: el dibujo coincide entre salas vecinas.
  map.repeat.set(1 / CEILING_TILES, 1 / CEILING_TILES);
  const ceiling = new Mesh(new ShapeGeometry(shapes).rotateX(Math.PI / 2), new MeshBasicMaterial({ map, side: DoubleSide }));
  ceiling.position.y = CEILING_HEIGHT;
  return ceiling;
}

/** Huecos del techo por donde suben las escaleras. */
const shaftsOf = ({ ramps }: World): Rect[] =>
  ramps.filter(({ model }) => WALKABLES[model]!.rise[1] > 0.5).flatMap(({ footprint }) => footprint);

const createShafts = (world: World): Mesh[] => shaftsOf(world).map(({ minX, minZ, maxX, maxZ }) => {
  const shaft = new Mesh(new BoxGeometry(maxX - minX, SHAFT_HEIGHT, maxZ - minZ), new MeshLambertMaterial({ color: 0xb4bdb4, side: BackSide }));
  shaft.position.set((minX + maxX) / 2, CEILING_HEIGHT + SHAFT_HEIGHT / 2, (minZ + maxZ) / 2);
  return shaft;
});

interface Exit { x: number; z: number; width: number; vertical: boolean; turn: number }

/** Salidas a la calle: portales pegados al borde de una sala. */
function exitsOf(world: World, rooms: readonly Room[]): Exit[] {
  return world.portals.flatMap(({ zones }) => zones).flatMap(({ minX, minZ, maxX, maxZ }): Exit[] => {
    const [x, z] = [(minX + maxX) / 2, (minZ + maxZ) / 2];
    const room = rooms.find((candidate) => !candidate.open && contains(candidate, x, z));
    if (!room) return [];
    const near = (a: number, b: number) => Math.abs(a - b) < 0.05;
    if (near(maxZ, room.maxZ)) return [{ x, z: room.maxZ, width: maxX - minX, vertical: false, turn: Math.PI }];
    if (near(minZ, room.minZ)) return [{ x, z: room.minZ, width: maxX - minX, vertical: false, turn: 0 }];
    if (near(maxX, room.maxX)) return [{ x: room.maxX, z, width: maxZ - minZ, vertical: true, turn: -Math.PI / 2 }];
    return near(minX, room.minX) ? [{ x: room.minX, z, width: maxZ - minZ, vertical: true, turn: Math.PI / 2 }] : [];
  });
}

/** Claridad de la calle al fondo de cada salida. */
function createExits(world: World, rooms: readonly Room[]): Mesh[] {
  return exitsOf(world, rooms).map(({ x, z, width, turn }) => {
    const map = paint(1, 32, (c) => {
      const light = c.createLinearGradient(0, 0, 0, 32);
      light.addColorStop(0, '#cfe6f2');
      light.addColorStop(0.62, '#f4f3e0');
      light.addColorStop(0.7, '#b9c79a');
      light.addColorStop(1, '#a9a898');
      c.fillStyle = light;
      c.fillRect(0, 0, 1, 32);
    });
    const exit = new Mesh(new PlaneGeometry(width, WALL_HEIGHT), new MeshBasicMaterial({ map, fog: false }));
    exit.position.set(x - Math.sin(turn) * 0.15, WALL_HEIGHT / 2, z - Math.cos(turn) * 0.15);
    exit.rotation.y = turn;
    return exit;
  });
}

/** Cuelga el letrero de la pared más cercana de su sala, mirando hacia dentro. */
async function mountSign(sign: SignPlacement, room: Room): Promise<Mesh> {
  const map = await loadSign(sign);
  const { width, height } = map.image as { width: number; height: number };
  const half = width / PIXELS_PER_CELL / 2;
  const mesh = new Mesh(new PlaneGeometry(half * 2, height / PIXELS_PER_CELL), new MeshBasicMaterial({ map, alphaTest: 0.5 }));
  const { x, z } = sign;
  const walls = [
    { distance: Math.abs(z - room.minZ), x, z: room.minZ + MOUNT, turn: 0 },
    { distance: Math.abs(z - room.maxZ), x, z: room.maxZ - MOUNT, turn: Math.PI },
    { distance: Math.abs(x - half - room.minX), x: room.minX + MOUNT, z: z + half, turn: Math.PI / 2 },
    { distance: Math.abs(x + half - room.maxX), x: room.maxX - MOUNT, z: z + half, turn: -Math.PI / 2 },
  ];
  const wall = walls.reduce((best, other) => (other.distance < best.distance ? other : best));
  mesh.position.set(wall.x, SIGN_HEIGHT, wall.z);
  mesh.rotation.y = wall.turn;
  return mesh;
}

export function paint(width: number, height: number, draw: (context: CanvasRenderingContext2D) => void): Texture {
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  draw(canvas.getContext('2d')!);
  const map = pixelated(new CanvasTexture(canvas));
  map.colorSpace = SRGBColorSpace;
  return map;
}
