import {
  BoxGeometry, type BufferGeometry, CanvasTexture, CircleGeometry, Color, ConeGeometry, CylinderGeometry, DoubleSide, Euler, Float32BufferAttribute, Group, IcosahedronGeometry,
  InstancedMesh, type Material, Matrix4, Mesh, MeshStandardMaterial, type Object3D, PlaneGeometry, Quaternion, SRGBColorSpace, TorusGeometry, Vector3,
} from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { floorAt, groundRects } from '../../world/ground.ts';
import { isContour } from '../../world/placement.ts';
import { union } from '../../world/rect.ts';
import type { FloorId, Rect, World } from '../../world/types.ts';
import { sidesOf } from '../../world/walls.ts';
import type { Materials } from './materials.ts';

type Triple = readonly [number, number, number];
const matrix = ([x, y, z]: Triple, [rx, ry, rz]: Triple = [0, 0, 0], [sx, sy, sz]: Triple = [1, 1, 1]) =>
  new Matrix4().compose(new Vector3(x, y, z), new Quaternion().setFromEuler(new Euler(rx, ry, rz)), new Vector3(sx, sy, sz));

/** Pieza de un color, ya colocada dentro de su objeto. */
function piece(geometry: BufferGeometry, color: string, at: Triple = [0, 0, 0], turn?: Triple, scale?: Triple): BufferGeometry {
  const part = (geometry.index ? geometry.toNonIndexed() : geometry).applyMatrix4(matrix(at, turn, scale));
  const { r, g, b } = new Color(color);
  part.setAttribute('color', new Float32BufferAttribute(Array.from({ length: part.getAttribute('position').count }, () => [r, g, b]).flat(), 3));
  return part;
}
const box = (color: string, size: Triple, at: Triple, turn?: Triple) => piece(new BoxGeometry(...size), color, at, turn);
const tube = (color: string, top: number, bottom: number, height: number, at: Triple, turn?: Triple) => piece(new CylinderGeometry(top, bottom, height, 10), color, at, turn);
const lump = (color: string, radius: number, at: Triple, scale?: Triple) => piece(new IcosahedronGeometry(radius, 1), color, at, undefined, scale);

function blades(count: number, height: number, colors: readonly string[]): BufferGeometry[] {
  return Array.from({ length: count }, (_, i) => {
    const angle = i * 2.4;
    const reach = 0.03 + (i % 3) * 0.035;
    return piece(new ConeGeometry(0.014, height * (0.7 + (i % 4) * 0.15), 3).translate(0, height * 0.4, 0), colors[i % colors.length]!,
      [Math.cos(angle) * reach, 0, Math.sin(angle) * reach], [Math.sin(angle) * 0.35, angle, -Math.cos(angle) * 0.35]);
  });
}

/** Objetos sueltos; `flat` va pegado al suelo y `wall`, arrimado a una pared. */
const THINGS = {
  sheet: () => [box('#efece2', [0.2, 0.004, 0.28], [0, 0.006, 0]), box('#e4e0d2', [0.2, 0.004, 0.28], [0.07, 0.01, 0.05], [0, 0.5, 0])],
  crumple: () => [lump('#e9e5d8', 0.055, [0, 0.05, 0], [1, 0.85, 1.1])],
  pencil: () => [tube('#d9a53a', 0.008, 0.008, 0.18, [0, 0.01, 0], [0, 0, Math.PI / 2]), tube('#2b2622', 0.001, 0.008, 0.025, [0.1, 0.01, 0], [0, 0, -Math.PI / 2])],
  cup: () => [tube('#f1ead8', 0.045, 0.034, 0.12, [0, 0.06, 0]), tube('#8a4a2a', 0.044, 0.041, 0.05, [0, 0.065, 0]), tube('#2c1a10', 0.04, 0.04, 0.004, [0, 0.119, 0])],
  bottle: () => [tube('#9fc6cf', 0.035, 0.035, 0.17, [0, 0.085, 0]), tube('#3f7fae', 0.036, 0.036, 0.05, [0, 0.1, 0]), tube('#dfe6e6', 0.014, 0.03, 0.05, [0, 0.19, 0])],
  can: () => [tube('#b8332c', 0.032, 0.032, 0.11, [0, 0.034, 0], [0, 0.4, Math.PI / 2])],
  books: () => [box('#7c2f2a', [0.24, 0.045, 0.17], [0, 0.023, 0]), box('#2f4d6e', [0.22, 0.04, 0.16], [0.01, 0.066, 0], [0, 0.3, 0]), box('#b98b3c', [0.2, 0.035, 0.15], [0, 0.103, 0.01], [0, -0.2, 0])],
  backpack: () => [box('#37475c', [0.3, 0.36, 0.17], [0, 0.19, 0], [-0.12, 0, 0]), box('#2b3848', [0.23, 0.17, 0.06], [0, 0.13, 0.11], [-0.12, 0, 0]), piece(new TorusGeometry(0.045, 0.01, 5, 10), '#1f2732', [0, 0.39, -0.02])],
  carton: () => [box('#a97f50', [0.38, 0.28, 0.3], [0, 0.14, 0]), box('#c9a878', [0.06, 0.004, 0.3], [0, 0.283, 0]), box('#96703f', [0.26, 0.2, 0.24], [0.03, 0.38, 0], [0, 0.35, 0])],
  cables: () => [0, 1, 2].map((i) => piece(new TorusGeometry(0.11 + i * 0.022, 0.008, 5, 22), ['#1c1f24', '#2d4f86', '#1c1f24'][i]!, [i * 0.012, 0.012 + i * 0.012, 0], [Math.PI / 2, 0, 0])),
  umbrella: () => [piece(new ConeGeometry(0.05, 0.62, 8), '#26334a', [0, 0.36, 0], [Math.PI, 0, 0.12]), tube('#6b4a2e', 0.01, 0.01, 0.2, [-0.05, 0.74, 0], [0, 0, 0.12])],
  leaf: () => [box('#8a5a26', [0.075, 0.004, 0.045], [0, 0.008, 0], [0.1, 0, 0.15]), box('#a7742f', [0.06, 0.004, 0.04], [0.11, 0.008, 0.07], [0, 0.9, 0.1]), box('#6f7a31', [0.065, 0.004, 0.04], [-0.06, 0.008, 0.12], [0.1, 2, 0])],
  pebble: () => [lump('#8b8780', 0.05, [0, 0.025, 0], [1.2, 0.7, 1]), lump('#a19c92', 0.032, [0.09, 0.016, 0.04], [1, 0.7, 1.2]), lump('#77736c', 0.026, [-0.05, 0.012, 0.08])],
  pigeon: () => [
    lump('#7d8590', 0.075, [0, 0.12, 0], [1.5, 0.95, 0.9]), lump('#55606e', 0.042, [0.1, 0.21, 0]), piece(new ConeGeometry(0.014, 0.04, 5), '#d8b27a', [0.15, 0.21, 0], [0, 0, -Math.PI / 2]),
    box('#4a525c', [0.12, 0.02, 0.07], [-0.14, 0.12, 0], [0, 0, 0.25]), box('#c4614a', [0.012, 0.07, 0.012], [0.01, 0.035, 0.025]), box('#c4614a', [0.012, 0.07, 0.012], [0.01, 0.035, -0.025]),
  ],
  tuft: () => blades(9, 0.24, ['#4f7a33', '#5f8c3c', '#41692b', '#75994a']),
  weed: () => blades(6, 0.15, ['#6d8a3f', '#557a35']),
  flower: () => [...blades(5, 0.2, ['#4f7a33', '#5f8c3c']), lump('#e9c24a', 0.022, [0.05, 0.21, 0.02]), lump('#f0ece0', 0.024, [-0.05, 0.18, 0.05]), lump('#c86a9a', 0.022, [0, 0.24, -0.06])],
  bush: () => [lump('#3f6a30', 0.3, [0, 0.22, 0], [1.1, 0.85, 1]), lump('#4d7c3a', 0.22, [0.24, 0.2, 0.08]), lump('#37602b', 0.24, [-0.2, 0.18, 0.12]), lump('#5a8a43', 0.16, [0.05, 0.42, 0])],
  manhole: () => [piece(new CircleGeometry(0.34, 24), '#4b4d50', [0, 0.012, 0], [-Math.PI / 2, 0, 0]), piece(new TorusGeometry(0.34, 0.02, 4, 24), '#6a6c6f', [0, 0.01, 0], [Math.PI / 2, 0, 0]),
    ...[-0.18, -0.06, 0.06, 0.18].map((z) => box('#35373a', [0.4, 0.006, 0.03], [0, 0.014, z]))],
  stain: () => [piece(new CircleGeometry(0.4, 18), '#26282b', [0, 0.009, 0], [-Math.PI / 2, 0, 0], [1.3, 1, 0.8]), piece(new CircleGeometry(0.16, 12), '#2b2d30', [0.55, 0.009, 0.2], [-Math.PI / 2, 0, 0])],
} satisfies Record<string, () => BufferGeometry[]>;
type Thing = keyof typeof THINGS;
const SWAYING: readonly Thing[] = ['tuft', 'weed', 'flower'];
const LEAFY: readonly Thing[] = [...SWAYING, 'bush', 'leaf'];

/** Qué puede aparecer en cada suelo, con su probabilidad por celda. */
const LOOSE: Record<FloorId, readonly (readonly [Thing, number])[]> = {
  hall: [['sheet', 0.018], ['crumple', 0.02], ['pencil', 0.012], ['leaf', 0.014], ['bottle', 0.006]],
  classroom: [['sheet', 0.05], ['crumple', 0.05], ['pencil', 0.045], ['bottle', 0.012]],
  lab: [['cables', 0.03], ['crumple', 0.025], ['pencil', 0.03], ['sheet', 0.03], ['can', 0.01]],
  study: [['sheet', 0.03], ['pencil', 0.03], ['cup', 0.012], ['crumple', 0.02]],
  wood: [['sheet', 0.03], ['crumple', 0.02]],
  bathroom: [['crumple', 0.03]],
  plaza: [['leaf', 0.14], ['pebble', 0.05], ['weed', 0.09], ['pigeon', 0.012]],
  sidewalk: [['leaf', 0.1], ['weed', 0.07], ['pebble', 0.04], ['pigeon', 0.022], ['can', 0.012], ['crumple', 0.016], ['cup', 0.008]],
  asphalt: [['stain', 0.018], ['manhole', 0.008], ['leaf', 0.03], ['pebble', 0.025]],
  ballast: [['pebble', 0.35], ['weed', 0.22], ['can', 0.015]],
  grass: [['tuft', 0.9], ['tuft', 0.75], ['tuft', 0.5], ['flower', 0.16], ['pebble', 0.04], ['leaf', 0.08]],
};
/** Arrimado a las paredes, por celda de muro. */
const ALONG_WALLS: Partial<Record<FloorId, readonly (readonly [Thing, number])[]>> = {
  hall: [['backpack', 0.09], ['carton', 0.05], ['books', 0.07], ['umbrella', 0.04], ['cup', 0.05], ['bottle', 0.04]],
  classroom: [['backpack', 0.2], ['books', 0.14], ['umbrella', 0.07], ['carton', 0.05]],
  lab: [['carton', 0.15], ['cables', 0.18], ['backpack', 0.12], ['books', 0.08], ['bottle', 0.05]],
  study: [['books', 0.2], ['backpack', 0.14], ['carton', 0.07], ['cup', 0.05]],
};

/** Terreno alrededor de las salas que se llena de vegetación. */
const WILD_MARGIN = 15;
/** Desde arriba, un árbol al sur taparía la zona por la que se camina. */
const SOUTH_CLEARANCE = 5;
const POSTER_CHANCE = 0.3;
const POSTERS = 12;

/** Azar repetible: el mismo piso siempre queda igual. */
function randomFrom(text: string): () => number {
  let state = [...text].reduce((hash, char) => Math.imul(hash ^ char.charCodeAt(0), 16777619), 2166136261) >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = Math.imul(state ^ (state >>> 15), state | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const grow = ({ minX, minZ, maxX, maxZ }: Rect, by: number): Rect => ({ minX: minX - by, minZ: minZ - by, maxX: maxX + by, maxZ: maxZ + by });
const holds = ({ minX, minZ, maxX, maxZ }: Rect, x: number, z: number) => x > minX && x < maxX && z > minZ && z < maxZ;

const ZONE = 16;
function byZone(matrices: readonly Matrix4[]): Iterable<Matrix4[]> {
  const zones = new Map<string, Matrix4[]>();
  for (const at of matrices) {
    const key = `${Math.floor(at.elements[12]! / ZONE)},${Math.floor(at.elements[14]! / ZONE)}`;
    const zone = zones.get(key);
    if (zone) zone.push(at);
    else zones.set(key, [at]);
  }
  return zones.values();
}

export type ClutterKit = ReturnType<typeof createClutterKit>;

/** Geometrías y materiales comunes a todos los pisos. */
export function createClutterKit({ patch }: Materials, tree: Object3D) {
  const things = new Map((Object.keys(THINGS) as Thing[]).map((id) => {
    const geometry = mergeGeometries(THINGS[id]())!;
    const material = patch(new MeshStandardMaterial({ vertexColors: true, side: DoubleSide }), LEAFY.includes(id) ? 'foliage' : id === 'backpack' ? 'soft' : 'furniture', undefined, SWAYING.includes(id));
    return [id, { geometry, material }] as const;
  }));
  tree.updateMatrixWorld(true);
  const trunks: { geometry: BufferGeometry; material: Material }[] = [];
  tree.traverse((child) => {
    if (!(child instanceof Mesh)) return;
    const { map, side, alphaTest, vertexColors } = child.material as MeshStandardMaterial;
    trunks.push({ geometry: (child.geometry as BufferGeometry).clone().applyMatrix4(child.matrixWorld), material: patch(new MeshStandardMaterial({ map, side, alphaTest, vertexColors }), 'foliage') });
  });
  return { things, trunks, posters: createPosters() };
}

/** Lámina con carteles inventados; cada uno usa su recorte. */
function createPosters(): { geometries: BufferGeometry[]; material: MeshStandardMaterial } {
  const canvas = document.createElement('canvas');
  canvas.width = 192 * POSTERS;
  canvas.height = 256;
  const c = canvas.getContext('2d')!;
  const titles = ['TUTORÍAS', 'FERIA TEC', 'SE BUSCA GATO', 'CLUB DE C', 'CONCIERTO', 'VOTÁ', 'TORNEO', 'BECAS', 'HACKATHON', 'CINE FORO', 'ALQUILO CUARTO', 'YOGA'];
  const inks = ['#b5433a', '#2f5f8a', '#e0b045', '#3d7a5a', '#6a4a86', '#d9773c'];
  titles.forEach((title, i) => {
    c.save();
    c.translate(i * 192, 0);
    c.beginPath();
    c.rect(0, 0, 192, 256);
    c.clip();
    c.fillStyle = i % 3 === 1 ? inks[i % 6]! : '#ece6d6';
    c.fillRect(0, 0, 192, 256);
    c.fillStyle = inks[(i + 2) % 6]!;
    if (i % 2) {
      c.beginPath();
      c.arc(96, 128, 52, 0, Math.PI * 2);
      c.fill();
    } else c.fillRect(24, 72, 144, 104);
    c.fillStyle = i % 3 === 1 ? '#f5efe0' : '#26282c';
    c.textAlign = 'center';
    c.font = `700 ${title.length > 10 ? 19 : 27}px Arial, sans-serif`;
    c.fillText(title, 96, 46);
    for (let line = 0; line < 4; line++) c.fillRect(28, 194 + line * 13, 136 - ((line * 37 + i * 13) % 60), 5);
    c.restore();
  });
  const map = new CanvasTexture(canvas);
  map.colorSpace = SRGBColorSpace;
  map.anisotropy = 8;
  const geometries = titles.map((_, i) => {
    const sheet = new PlaneGeometry(0.42, 0.56);
    const uv = sheet.getAttribute('uv');
    for (let k = 0; k < uv.count; k++) uv.setX(k, (i + uv.getX(k)) / POSTERS);
    return sheet;
  });
  return { geometries, material: new MeshStandardMaterial({ map, roughness: 0.7 }) };
}

/** Reparte por un piso objetos sin colisión, evitando muebles, puertas y el paso de la gente. */
export function createClutter(id: string, world: World, { things, trunks, posters }: ClutterKit) {
  const random = randomFrom(id);
  const spots = new Map<Thing, Matrix4[]>();
  const trees: Matrix4[] = [];
  const blocked = [
    ...world.placements.flatMap(({ footprint }) => footprint).map((rect) => grow(rect, 0.12)),
    ...world.doorways.map((door) => grow(door, 0.7)),
    ...world.portals.flatMap(({ zones }) => zones).map((zone) => grow(zone, 0.5)),
    ...world.npcs.filter(({ wander }) => !wander).flatMap(({ track }) => track),
    ...world.rooms.filter(({ closed }) => closed),
  ];
  const buckets = new Map<string, Rect[]>();
  for (const rect of blocked) {
    for (let x = Math.floor(rect.minX); x <= Math.floor(rect.maxX); x++) {
      for (let z = Math.floor(rect.minZ); z <= Math.floor(rect.maxZ); z++) {
        const key = `${x},${z}`;
        const bucket = buckets.get(key);
        if (bucket) bucket.push(rect);
        else buckets.set(key, [rect]);
      }
    }
  }
  const isFree = (x: number, z: number) => !buckets.get(`${Math.floor(x)},${Math.floor(z)}`)?.some((rect) => holds(rect, x, z));
  const put = (thing: Thing, x: number, z: number, angle = random() * Math.PI * 2, y = 0) => {
    const scale = LEAFY.includes(thing) || thing === 'pebble' ? 0.75 + random() * 0.7 : 0.95 + random() * 0.15;
    const list = spots.get(thing) ?? [];
    list.push(matrix([x, y, z], [0, angle, 0], [scale, scale, scale]));
    spots.set(thing, list);
  };
  const scatter = (options: readonly (readonly [Thing, number])[], cellX: number, cellZ: number, y = 0) => {
    for (const [thing, chance] of options) {
      if (random() > chance) continue;
      const [x, z] = [cellX + random(), cellZ + random()];
      if (isFree(x, z)) put(thing, x, z, undefined, y);
    }
  };

  const rects = groundRects(world);
  const inside = union(rects);
  const wild = world.outdoor === 'grass' ? grow(inside, WILD_MARGIN) : inside;
  for (let x = Math.floor(wild.minX); x < wild.maxX; x++) {
    for (let z = Math.floor(wild.minZ); z < wild.maxZ; z++) {
      const floor = floorAt(world, x + 0.5, z + 0.5);
      if (floor) {
        scatter(LOOSE[floor], x, z);
        continue;
      }
      if (world.outdoor !== 'grass' || world.rooms.some((room) => holds(room, x + 0.5, z + 0.5))) continue;
      scatter(LOOSE.grass, x, z, -0.03);
      const [tx, tz] = [x + random(), z + random()];
      const roll = random();
      // Ni pegado a los muros ni sobre la carretera que sigue fuera del mapa.
      const onRoad = world.traffic?.routes.some((route) => route.slice(1).some((point, i) => holds(grow(union([{ minX: point.x, maxX: point.x, minZ: point.z, maxZ: point.z },
        { minX: route[i]!.x, maxX: route[i]!.x, minZ: route[i]!.z, maxZ: route[i]!.z }]), 3.2), tx, tz)));
      if (onRoad || rects.some((rect) => holds(grow(rect, 1.3), tx, tz))) continue;
      const hidesPath = rects.some(({ minX, maxX, maxZ }) => tx > minX - 1.5 && tx < maxX + 1.5 && tz > maxZ && tz < maxZ + SOUTH_CLEARANCE);
      if (roll < 0.05 && !hidesPath) {
        const scale = 0.85 + random() * 0.75;
        trees.push(matrix([tx, -0.03, tz], [0, random() * Math.PI * 2, 0], [scale, scale * (0.9 + random() * 0.35), scale]));
      } else if (roll < 0.11) put('bush', tx, tz, undefined, -0.03);
    }
  }

  // Paredes: cosas apoyadas en el suelo y carteles pegados.
  const high = new Map<BufferGeometry, Matrix4[]>();
  const low = new Map<BufferGeometry, Matrix4[]>();
  for (const wall of world.placements) {
    if (!isContour(wall) || !/^[hv]:/.test(wall.id)) continue;
    for (const { room, side } of sidesOf(world.rooms, wall.id)) {
      if (room.open || room.closed) continue;
      const [nx, nz] = ({ north: [0, 1], south: [0, -1], west: [1, 0], east: [-1, 0] } as const)[side];
      const along = random() - 0.5;
      const [x, z] = [wall.x + nx * 0.42 + Math.abs(nz) * along, wall.z + nz * 0.42 + Math.abs(nx) * along];
      const turn = Math.atan2(nx, nz);
      for (const [thing, chance] of ALONG_WALLS[room.floor] ?? []) {
        if (random() > chance) continue;
        if (isFreeByWall(x, z)) put(thing, x, z, turn + (random() - 0.5) * 0.5);
        break;
      }
      if (random() > POSTER_CHANCE || world.signs.some((sign) => Math.hypot(sign.x - wall.x, sign.z - wall.z) < 1.8)) continue;
      const pinned = matrix([wall.x + nx * 0.235, 1.12 + random() * 0.16, wall.z + nz * 0.235], [0, turn, (random() - 0.5) * 0.07]);
      // Desde arriba, solo el muro del norte llega a esa altura.
      const group = side === 'north' && wall.model === 'wall_1x1' ? high : low;
      const geometry = posters.geometries[Math.floor(random() * POSTERS)]!;
      group.set(geometry, [...(group.get(geometry) ?? []), pinned]);
    }
  }
  function isFreeByWall(x: number, z: number): boolean {
    return !world.placements.some(({ kind, footprint }) => kind !== 'wall' && footprint.some((rect) => holds(grow(rect, 0.3), x, z)))
      && !world.doorways.some((door) => holds(grow(door, 0.9), x, z)) && !world.portals.some(({ zones }) => zones.some((zone) => holds(grow(zone, 0.6), x, z)));
  }

  const [group, onFootOnly] = [new Group(), new Group()];
  const place = (parent: Group, geometry: BufferGeometry, material: Material, matrices: readonly Matrix4[], casts: boolean) => {
    if (matrices.length === 0) return;
    const mesh = new InstancedMesh(geometry, material, matrices.length);
    matrices.forEach((at, i) => mesh.setMatrixAt(i, at));
    mesh.castShadow = casts;
    mesh.receiveShadow = true;
    mesh.raycast = () => {};
    mesh.matrixAutoUpdate = false;
    parent.add(mesh);
  };
  for (const [thing, matrices] of spots) {
    const { geometry, material } = things.get(thing)!;
    // Por zonas, para no dibujar lo que queda fuera de cámara.
    for (const zone of byZone(matrices)) place(group, geometry, material, zone, !SWAYING.includes(thing) && !/stain|manhole|sheet|leaf/.test(thing));
  }
  for (const zone of byZone(trees)) {
    for (const { geometry, material } of trunks) place(group, geometry, material, zone, true);
  }
  for (const [geometry, matrices] of high) place(group, geometry, posters.material, matrices, false);
  for (const [geometry, matrices] of low) place(onFootOnly, geometry, posters.material, matrices, false);
  group.add(onFootOnly);
  const count = [...spots.values(), trees, ...high.values(), ...low.values()].reduce((sum, list) => sum + list.length, 0);
  return {
    group, onFootOnly, count,
    dispose: () => group.traverse((object) => {
      if (object instanceof InstancedMesh) object.dispose();
    }),
  };
}
