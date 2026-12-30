// Construye las maquetas propias (assets/models/*.glb) y sus miniaturas (assets/props/*.png) a partir de cajas.
import { writeFileSync } from 'node:fs';
import { crc32, deflateSync } from 'node:zlib';

const DENSITY = 20;
const ATLAS_WIDTH = 256;
export const ART = {
  k: '#1b2029', w: '#f3ecd8', r: '#d0453a', o: '#e8963c', y: '#ffd866', g: '#4fb06a', c: '#5cc6dc', b: '#2f5fae', n: '#1c2c4a', s: '#a9b4c2', d: '#5d6672', p: '#8a4fa8',
};

const rgb = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
const grain = (x, y, seed) => {
  let s = Math.imul(x + 7, 374761393) + Math.imul(y + 3, 668265263) + Math.imul(seed, 1442695041);
  s = Math.imul(s ^ (s >>> 13), 1274126177);
  return ((s ^ (s >>> 16)) >>> 0) / 4294967296;
};
const STYLES = {
  plain: (x, y, seed) => 0.97 + 0.06 * grain(x >> 1, y >> 1, seed),
  wood: (x, y, seed) => ((y + Math.round(Math.sin(x / 5 + seed) * 1.2)) % 5 === 0 ? 0.84 : 0.94 + 0.12 * grain(x >> 3, y, seed)),
  cloth: (x, y, seed) => 0.92 + ((x + y) % 2) * 0.06 + 0.06 * grain(x >> 2, y >> 2, seed),
  metal: (x, y, seed) => ((x + (y >> 1)) % 16 < 2 ? 1.12 : 0.94 + 0.07 * grain(x >> 2, y, seed)),
};

// --- PNG ---

export function png(width, height, pixels) {
  const chunk = (type, data) => {
    const body = Buffer.concat([Buffer.from(type), data]);
    const [length, crc] = [Buffer.alloc(4), Buffer.alloc(4)];
    length.writeUInt32BE(data.length);
    crc.writeUInt32BE(crc32(body));
    return Buffer.concat([length, body, crc]);
  };
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0);
  header.writeUInt32BE(height, 4);
  header.set([8, 6, 0, 0, 0], 8);
  const rows = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y++) rows.set(pixels.subarray(y * width * 4, (y + 1) * width * 4), y * (width * 4 + 1) + 1);
  return Buffer.concat([Buffer.from('89504e470d0a1a0a', 'hex'), chunk('IHDR', header), chunk('IDAT', deflateSync(rows)), chunk('IEND', Buffer.alloc(0))]);
}

// --- Caras y textura ---

function facesOf({ min: [x0, y0, z0], max: [x1, y1, z1] }) {
  const [w, h, d] = [x1 - x0, y1 - y0, z1 - z0];
  return [
    { side: 'top', normal: [0, 1, 0], origin: [x0, y1, z0], u: [w, 0, 0], v: [0, 0, d], size: [w, d] },
    { side: 'front', normal: [0, 0, 1], origin: [x0, y1, z1], u: [w, 0, 0], v: [0, -h, 0], size: [w, h] },
    { side: 'back', normal: [0, 0, -1], origin: [x1, y1, z0], u: [-w, 0, 0], v: [0, -h, 0], size: [w, h] },
    { side: 'left', normal: [-1, 0, 0], origin: [x0, y1, z0], u: [0, 0, d], v: [0, -h, 0], size: [d, h] },
    { side: 'right', normal: [1, 0, 0], origin: [x1, y1, z1], u: [0, 0, -d], v: [0, -h, 0], size: [d, h] },
  ];
}

function paintFace({ color, style = 'plain', art = {} }, side, width, height, seed) {
  const base = rgb(color);
  const rows = art[side];
  const pixels = [];
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const letter = rows?.[Math.floor((y * rows.length) / height)]?.[Math.floor((x * rows[0].length) / width)];
      const painted = letter && ART[letter];
      let light = painted ? 1 : STYLES[style](x, y, seed);
      if (!painted && height > 2 && y === 0) light *= 1.14;
      if (!painted && height > 2 && y === height - 1) light *= 0.78;
      if (!painted && width > 3 && (x === 0 || x === width - 1)) light *= 0.9;
      pixels.push((painted ? rgb(painted) : base).map((value) => Math.min(255, Math.round(value * light))));
    }
  }
  return pixels;
}

function layout(boxes) {
  const tiles = new Map();
  let [x, y, row] = [0, 0, 0];
  for (const box of boxes) {
    box.faces = facesOf(box).filter(({ side }) => !box.hide?.includes(side)).map((face) => {
      const [width, height] = face.size.map((side) => Math.max(1, Math.min(ATLAS_WIDTH, Math.round(side * DENSITY))));
      const key = JSON.stringify([box.color, box.style, box.art?.[face.side], width, height]);
      if (!tiles.has(key)) {
        if (x + width > ATLAS_WIDTH) [x, y, row] = [0, y + row, 0];
        tiles.set(key, { x, y, width, height, pixels: paintFace(box, face.side, width, height, tiles.size) });
        x += width;
        row = Math.max(row, height);
      }
      return { ...face, tile: tiles.get(key) };
    });
  }
  let height = 32;
  while (height < y + row) height *= 2;
  const pixels = new Uint8Array(ATLAS_WIDTH * height * 4);
  for (const tile of tiles.values()) {
    tile.pixels.forEach((color, i) => pixels.set([...color, 255], ((tile.y + Math.floor(i / tile.width)) * ATLAS_WIDTH + tile.x + (i % tile.width)) * 4));
  }
  return { width: ATLAS_WIDTH, height, pixels };
}

// --- GLB ---

function glb(name, boxes, atlas) {
  const chunks = [];
  const bufferViews = [];
  const accessors = [];
  let offset = 0;
  const view = (data) => {
    const padded = Buffer.concat([data, Buffer.alloc((4 - (data.length % 4)) % 4)]);
    bufferViews.push({ buffer: 0, byteOffset: offset, byteLength: data.length });
    chunks.push(padded);
    offset += padded.length;
    return bufferViews.length - 1;
  };
  const accessor = (array, componentType, type, count, bounds = {}) => {
    accessors.push({ bufferView: view(Buffer.from(array.buffer)), componentType, type, count, ...bounds });
    return accessors.length - 1;
  };
  const primitive = (faces, material) => {
    const [positions, normals, uvs, indices] = [[], [], [], []];
    for (const { origin, u, v, normal, tile } of faces) {
      const first = positions.length / 3;
      for (const [a, b] of [[0, 0], [0, 1], [1, 1], [1, 0]]) {
        positions.push(...origin.map((value, i) => value + u[i] * a + v[i] * b));
        normals.push(...normal);
        // Un margen mínimo evita leer el texel de la cara vecina.
        uvs.push((tile.x + 0.02 + a * (tile.width - 0.04)) / atlas.width, (tile.y + 0.02 + b * (tile.height - 0.04)) / atlas.height);
      }
      indices.push(first, first + 1, first + 2, first, first + 2, first + 3);
    }
    const axis = (pick, i) => pick(...positions.filter((_, k) => k % 3 === i).map(Math.fround));
    const count = positions.length / 3;
    return {
      attributes: {
        POSITION: accessor(new Float32Array(positions), 5126, 'VEC3', count, { min: [0, 1, 2].map((i) => axis(Math.min, i)), max: [0, 1, 2].map((i) => axis(Math.max, i)) }),
        NORMAL: accessor(new Float32Array(normals), 5126, 'VEC3', count),
        TEXCOORD_0: accessor(new Float32Array(uvs), 5126, 'VEC2', count),
      },
      indices: accessor(new Uint16Array(indices), 5123, 'SCALAR', indices.length),
      material,
    };
  };

  const parts = [...new Set(boxes.map(({ part }) => part))];
  const meshes = parts.map((part) => {
    const own = boxes.filter((box) => box.part === part);
    const solid = own.filter(({ glow }) => !glow).flatMap(({ faces }) => faces);
    const bright = own.filter(({ glow }) => glow).flatMap(({ faces }) => faces);
    return { primitives: [...(solid.length ? [primitive(solid, 0)] : []), ...(bright.length ? [primitive(bright, 1)] : [])] };
  });
  const image = view(png(atlas.width, atlas.height, atlas.pixels));
  const surface = { pbrMetallicRoughness: { metallicFactor: 0, roughnessFactor: 0.95, baseColorTexture: { index: 0 } }, doubleSided: true };
  const json = {
    asset: { version: '2.0', generator: 'build-models.mjs' },
    extensionsUsed: ['KHR_materials_unlit'],
    scene: 0,
    scenes: [{ nodes: [0] }],
    nodes: [
      { name: name.replace(/_\d+x\d+$/, ''), children: parts.map((_, i) => 1 + i * 2) },
      ...parts.flatMap((part, i) => [{ name: part, children: [2 + i * 2] }, { name: `solid_${part}`, mesh: i }]),
    ],
    meshes, accessors, bufferViews,
    materials: [surface, { ...surface, extensions: { KHR_materials_unlit: {} } }],
    textures: [{ sampler: 0, source: 0 }],
    samplers: [{ magFilter: 9728, minFilter: 9728, wrapS: 33071, wrapT: 33071 }],
    images: [{ mimeType: 'image/png', bufferView: image }],
    buffers: [{ byteLength: offset }],
  };
  const text = Buffer.from(JSON.stringify(json));
  const body = Buffer.concat([text, Buffer.alloc((4 - (text.length % 4)) % 4, 0x20)]);
  const header = Buffer.alloc(20);
  [0x46546c67, 2, 28 + body.length + offset, body.length, 0x4e4f534a].forEach((value, i) => header.writeUInt32LE(value, i * 4));
  const binary = Buffer.alloc(8);
  binary.writeUInt32LE(offset, 0);
  binary.writeUInt32LE(0x004e4942, 4);
  return Buffer.concat([header, body, binary, ...chunks]);
}

/** Miniatura con el mismo ángulo que la cámara del juego. */
function thumbnail(boxes) {
  const [cos, sin] = [13.229 / 20, 15 / 20];
  const project = ([x, y, z]) => ({ x: x * 32, y: (z * sin - y * cos) * 32, depth: y * sin + z * cos });
  const corners = boxes.flatMap(({ min, max }) => [min, max, [min[0], max[1], min[2]], [max[0], min[1], max[2]]]).map(project);
  const left = Math.floor(Math.min(...corners.map((p) => p.x))) - 2;
  const top = Math.floor(Math.min(...corners.map((p) => p.y))) - 2;
  const width = Math.ceil(Math.max(...corners.map((p) => p.x))) - left + 3;
  const height = Math.ceil(Math.max(...corners.map((p) => p.y))) - top + 3;
  const pixels = new Uint8Array(width * height * 4);
  const depths = new Float32Array(width * height).fill(-Infinity);
  for (const { faces } of boxes) {
    for (const { side, origin, u, v, size, tile } of faces) {
      if (side !== 'top' && side !== 'front') continue;
      const [stepsU, stepsV] = size.map((length) => Math.max(2, Math.ceil(length * 64)));
      for (let i = 0; i < stepsU; i++) {
        for (let j = 0; j < stepsV; j++) {
          const [a, b] = [(i + 0.5) / stepsU, (j + 0.5) / stepsV];
          const point = project(origin.map((value, k) => value + u[k] * a + v[k] * b));
          const at = (Math.floor(point.y) - top) * width + Math.floor(point.x) - left;
          if (point.depth <= depths[at]) continue;
          depths[at] = point.depth;
          const color = tile.pixels[Math.floor(b * tile.height) * tile.width + Math.floor(a * tile.width)];
          pixels.set([...color.map((value) => Math.round(value * (side === 'top' ? 1 : 0.85))), 255], at * 4);
        }
      }
    }
  }
  return png(width, height, pixels);
}

export function define(name, build) {
  const boxes = [];
  build((color, [x0, y0, z0], [x1, y1, z1], options = {}) => boxes.push({ color, min: [x0, y0, z0], max: [x1, y1, z1], part: 'body0', ...options }));
  const atlas = layout(boxes);
  writeFileSync(new URL(`../assets/models/${name}.glb`, import.meta.url), glb(name, boxes, atlas));
  writeFileSync(new URL(`../assets/props/${name}.png`, import.meta.url), thumbnail(boxes));
  console.log(name, `${boxes.length} cajas`);
}

// --- Maquetas ---

const legs = (add, color, x, z, height, thick = 0.1) => {
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) add(color, [sx * x - thick / 2, 0, sz * z - thick / 2], [sx * x + thick / 2, height, sz * z + thick / 2], { style: 'wood' });
};

define('studyTable_4x2', (add) => {
  legs(add, '#6b4326', 1.8, 0.7, 0.6, 0.14);
  add('#7d5030', [-1.8, 0.48, -0.74], [1.8, 0.6, 0.74], { style: 'wood' });
  add('#b57a45', [-1.95, 0.6, -0.86], [1.95, 0.69, 0.86], { style: 'wood' });
  for (const [part, x] of [['lampWest', -1.05], ['lampEast', 1.05]]) {
    add('#c9a227', [x - 0.12, 0.69, -0.08], [x + 0.12, 0.73, 0.08], { part, style: 'metal' });
    add('#c9a227', [x - 0.025, 0.73, -0.025], [x + 0.025, 1.02, 0.025], { part, style: 'metal' });
    add('#ffe9a8', [x - 0.22, 0.99, -0.09], [x + 0.22, 1.02, 0.09], { part, glow: true });
    add('#2f8a5c', [x - 0.27, 1.02, -0.13], [x + 0.27, 1.14, 0.13], { part });
  }
  const books = { part: 'books', art: { front: ['wwwwwwwwk'] } };
  add('#a83a34', [-0.2, 0.69, -0.14], [0.2, 0.75, 0.16], books);
  add('#2f5fae', [-0.16, 0.75, -0.12], [0.18, 0.81, 0.15], books);
  add('#d9a03c', [-0.19, 0.81, -0.1], [0.12, 0.86, 0.14], books);
});

[['puff1', '#c9433b'], ['puff2', '#2f7fb5'], ['puff3', '#d99a2b']].forEach(([name, color]) => define(`${name}_1x1`, (add) => {
  const ring = (radius, y0, y1) => {
    add(color, [-radius, y0, -radius * 0.68], [radius, y1, radius * 0.68], { style: 'cloth' });
    add(color, [-radius * 0.68, y0, -radius], [radius * 0.68, y1, radius], { style: 'cloth' });
  };
  ring(0.37, 0, 0.08);
  ring(0.44, 0.08, 0.3);
  ring(0.36, 0.3, 0.4);
  ring(0.2, 0.4, 0.45);
}));

define('retroTv_2x1', (add) => {
  add('#6b4326', [-0.95, 0.06, -0.42], [0.95, 0.46, 0.36], { style: 'wood' });
  add('#2a1c12', [-0.88, 0.12, 0.36], [-0.04, 0.4, 0.37]);
  add('#2a1c12', [0.04, 0.12, 0.36], [0.88, 0.4, 0.37]);
  for (const x of [-0.8, 0.8]) add('#2a1c12', [x - 0.06, 0, -0.3], [x + 0.06, 0.06, 0.28]);
  add('#8a5a34', [-0.8, 0.46, -0.4], [0.38, 1.26, 0.16], { style: 'wood' });
  add('#3a3f47', [-0.76, 0.5, 0.16], [0.34, 1.22, 0.2]);
  add('#1d4a44', [-0.7, 0.57, 0.2], [0.08, 1.15, 0.22], {
    glow: true,
    art: { front: ['nnnnnnnnnnnnnn', 'nrrnyynggncccn', 'nnnnnnnnnnnnnn', 'nyyncccnrrnggn', 'nnnnnnnnnnnnnn', 'nnnnnnnwnnnnnn', 'nnnnnnnnnnnnnn', 'nnnnnnnnnnnnnn', 'nnnnwwwwwnnnnn', 'nnnnnnnnnnnnnn'] },
  });
  add('#c9b98c', [0.15, 0.95, 0.2], [0.29, 1.09, 0.25]);
  add('#c9b98c', [0.15, 0.76, 0.2], [0.29, 0.9, 0.25]);
  for (let i = 0; i < 4; i++) add('#15181d', [0.13, 0.56 + i * 0.045, 0.2], [0.31, 0.58 + i * 0.045, 0.21]);
  for (const side of [-1, 1]) {
    for (let i = 0; i < 5; i++) add('#c7ccd2', [-0.21 + side * (0.05 + i * 0.07) - 0.02, 1.26 + i * 0.08, -0.12], [-0.21 + side * (0.05 + i * 0.07) + 0.02, 1.35 + i * 0.08, -0.08]);
  }
  add('#d6d2c4', [0.46, 0.46, -0.16], [0.88, 0.56, 0.2], { part: 'console', art: { front: ['ssssssssss', 'skkkssrsrs', 'ssssssssss'] } });
  add('#7b7f88', [0.54, 0.56, -0.12], [0.8, 0.6, 0.06], { part: 'console' });
  add('#4a4f58', [0.6, 0.6, -0.08], [0.74, 0.7, -0.02], { part: 'console' });
});

define('foosball_3x2', (add) => {
  legs(add, '#4a2f1c', 1.15, 0.55, 0.46, 0.18);
  add('#7a4a2a', [-1.35, 0.44, -0.72], [1.35, 0.8, 0.72], { style: 'wood' });
  add('#2f8f4e', [-1.22, 0.8, -0.6], [1.22, 0.81, 0.6], {
    art: { top: ['..............w..............', '..............w..............', 'www..........www..........www', '..w.........w.w.w.........w..', '..w.........w.w.w.........w..', 'www..........www..........www', '..............w..............', '..............w..............'] },
  });
  for (const z of [-0.66, 0.66]) add('#94602f', [-1.35, 0.8, z - 0.06], [1.35, 0.94, z + 0.06], { style: 'wood' });
  for (const x of [-1.285, 1.285]) add('#94602f', [x - 0.065, 0.8, -0.6], [x + 0.065, 0.94, 0.6], { style: 'wood' });
  [[-1, 1, '#c9433b'], [-0.6, 2, '#2f6fc4'], [-0.2, 3, '#c9433b'], [0.2, 3, '#2f6fc4'], [0.6, 2, '#c9433b'], [1, 1, '#2f6fc4']].forEach(([x, men, color]) => {
    add('#d5dbe0', [x - 0.02, 0.96, -0.86], [x + 0.02, 1, 0.86], { style: 'metal' });
    const end = color === '#c9433b' ? 1 : -1;
    add('#1b2029', [x - 0.045, 0.935, end * 0.92 - 0.06], [x + 0.045, 1.025, end * 0.92 + 0.06]);
    for (let i = 0; i < men; i++) {
      const z = (i - (men - 1) / 2) * 0.34;
      add(color, [x - 0.045, 0.83, z - 0.055], [x + 0.045, 1.02, z + 0.055]);
      add('#e8b48a', [x - 0.035, 1.02, z - 0.04], [x + 0.035, 1.09, z + 0.04]);
    }
  });
});

define('pingpong_4x2', (add) => {
  legs(add, '#3a3f47', 1.5, 0.65, 0.66, 0.1);
  add('#1d6a86', [-1.9, 0.66, -0.94], [1.9, 0.73, 0.94]);
  for (const z of [-0.91, 0, 0.91]) add('#f3ecd8', [-1.9, 0.73, z - 0.02], [1.9, 0.735, z + 0.02]);
  for (const x of [-1.88, 1.88]) add('#f3ecd8', [x - 0.02, 0.73, -0.94], [x + 0.02, 0.735, 0.94]);
  add('#e4e9ec', [-0.015, 0.73, -0.97], [0.015, 0.9, 0.97], { style: 'cloth' });
  for (const z of [-0.97, 0.97]) add('#1b2029', [-0.03, 0.6, z - 0.03], [0.03, 0.93, z + 0.03]);
});

const cabinet = (add, half) => {
  add('#4a4f58', [-half + 0.05, 0, -0.42], [half - 0.05, 0.08, 0.3]);
  add('#d9ceb0', [-half, 0.08, -0.45], [half, 0.72, 0.36], { style: 'wood' });
  const doors = Math.round(half * 2);
  for (let i = 0; i < doors; i++) {
    const x = -half + i + 0.5 * ((half * 2) / doors);
    add('#c4b68f', [x - 0.42, 0.14, 0.36], [x + 0.42, 0.66, 0.38]);
    add('#6b7686', [x + 0.26, 0.46, 0.38], [x + 0.32, 0.58, 0.4]);
  }
  add('#6f7f8a', [-half, 0.72, -0.46], [half, 0.79, 0.42], { style: 'metal' });
};

define('kitchenSink_2x1', (add) => {
  cabinet(add, 0.98);
  add('#c3ccd2', [-0.62, 0.79, -0.28], [0.24, 0.81, 0.3], { style: 'metal' });
  add('#4a565f', [-0.54, 0.81, -0.2], [0.16, 0.815, 0.24]);
  add('#e4e9ec', [-0.23, 0.79, -0.38], [-0.15, 1.12, -0.3], { style: 'metal' });
  add('#e4e9ec', [-0.23, 1.06, -0.3], [-0.15, 1.12, -0.04], { style: 'metal' });
  add('#a9b4c2', [0.4, 0.79, -0.3], [0.88, 0.83, 0.26], { part: 'dishes' });
  for (let i = 0; i < 4; i++) add(['#f3ecd8', '#5cc6dc', '#f3ecd8', '#e8963c'][i], [0.46 + i * 0.1, 0.83, -0.2], [0.5 + i * 0.1, 1.05, 0.14], { part: 'dishes' });
});

define('coffeemaker_1x1', (add) => {
  cabinet(add, 0.49);
  const part = 'coffeemaker';
  add('#23272e', [-0.26, 0.79, -0.3], [0.26, 0.86, 0.2], { part });
  add('#2f343d', [-0.26, 0.86, -0.3], [0.26, 1.34, -0.06], { part });
  add('#23272e', [-0.28, 1.2, -0.32], [0.28, 1.4, 0.2], { part, art: { front: ['..........', '.dd...r.g.', '..........'] } });
  add('#5a2f18', [-0.14, 0.86, -0.04], [0.14, 1, 0.17], { part });
  add('#b9d3da', [-0.14, 1, -0.04], [0.14, 1.09, 0.17], { part });
  add('#1b2029', [0.14, 0.9, 0.04], [0.21, 1.06, 0.09], { part });
});

define('microwave_1x1', (add) => {
  cabinet(add, 0.49);
  const part = 'microwave';
  add('#e4e6e2', [-0.42, 0.8, -0.34], [0.42, 1.2, 0.18], { part });
  add('#22303a', [-0.37, 0.86, 0.18], [0.14, 1.14, 0.2], { part, art: { front: ['..........', '.d........', '.d........', '..........'] } });
  add('#c9cfd2', [0.18, 0.86, 0.18], [0.38, 1.02, 0.2], { part, art: { front: ['d.d.d', '.....', 'd.d.d', '.....', 'r.g.g'] } });
  add('#123a26', [0.18, 1.05, 0.18], [0.38, 1.14, 0.2], { part, glow: true, art: { front: ['g.g.gg', 'ggg.g.'] } });
});

[['diningTable1', '#2fa39a'], ['diningTable2', '#e07a3f']].forEach(([name, color]) => define(`${name}_2x2`, (add) => {
  add('#3a3f47', [-0.42, 0, -0.42], [0.42, 0.06, 0.42]);
  add('#59616c', [-0.08, 0.06, -0.08], [0.08, 0.58, 0.08], { style: 'metal' });
  add(color, [-0.86, 0.58, -0.74], [0.86, 0.68, 0.74]);
  add(color, [-0.74, 0.58, -0.86], [0.74, 0.68, 0.86]);
  add('#f3ecd8', [-0.12, 0.68, -0.06], [0.12, 0.84, 0.06], { part: 'napkins', art: { front: ['wwwwww', 'kkkkkk', 'kkkkkk'] } });
}));

define('lostShelf_2x1', (add) => {
  for (const x of [-0.93, 0.93]) for (const z of [-0.3, 0.3]) add('#59616c', [x - 0.03, 0, z - 0.03], [x + 0.03, 1.8, z + 0.03], { style: 'metal' });
  const levels = [0.1, 0.62, 1.14, 1.7];
  for (const y of levels) add('#7c8794', [-0.95, y, -0.34], [0.95, y + 0.05, 0.34], { style: 'metal' });
  const put = (level, color, x, w, h, d = 0.4, options = {}) => add(color, [x - w / 2, levels[level] + 0.05, -d / 2], [x + w / 2, levels[level] + 0.05 + h, d / 2], options);
  put(0, '#8a5a34', -0.55, 0.62, 0.34, 0.5, { style: 'wood', art: { front: ['.........', '..kkkkk..', '.........'] } });
  put(0, '#2f6fc4', 0.1, 0.42, 0.36, 0.36, { style: 'cloth' });
  put(0, '#1b2029', 0.62, 0.36, 0.2, 0.44);
  put(1, '#e8963c', -0.68, 0.24, 0.24, 0.24);
  put(1, '#c9433b', -0.3, 0.3, 0.14, 0.34, { style: 'cloth' });
  put(1, '#5cc6dc', 0, 0.13, 0.36, 0.14);
  put(1, '#4fb06a', 0.24, 0.13, 0.3, 0.14);
  put(1, '#d6d2c4', 0.62, 0.4, 0.26, 0.36, { art: { front: ['.......', '.kkkkk.', '.kccck.', '.kkkkk.'] } });
  put(2, '#a9713f', -0.6, 0.3, 0.3, 0.26, { style: 'cloth', art: { front: ['......', '.k..k.', '..kk..', '......'] } });
  put(2, '#8a4fa8', -0.15, 0.36, 0.12, 0.3, { style: 'cloth' });
  put(2, '#ffd866', 0.2, 0.18, 0.4, 0.2);
  put(2, '#33507a', 0.62, 0.42, 0.18, 0.36, { style: 'cloth' });
});

const stripes = Array.from({ length: 4 }, (_, y) => Array.from({ length: 58 }, (_, x) => ((x + y) % 8 < 4 ? 'r' : 'w')).join(''));
define('barrier_3x1', (add) => {
  for (const x of [-1.25, 1.25]) {
    add('#3a3f47', [x - 0.1, 0, -0.25], [x + 0.1, 0.07, 0.25]);
    add('#c7ccd2', [x - 0.04, 0.07, -0.04], [x + 0.04, 1.1, 0.04], { style: 'metal' });
    add('#ffb03c', [x - 0.08, 1.1, -0.06], [x + 0.08, 1.26, 0.06], { glow: true });
  }
  for (const y of [0.38, 0.8]) add('#f3ecd8', [-1.5, y, 0.04], [1.5, y + 0.22, 0.1], { art: { front: stripes, top: [stripes[0]] } });
});

define('stairsDown_3x4', (add) => {
  const BOTTOM = -2.3;
  const shade = (hex, light) => `#${rgb(hex).map((value) => Math.round(value * light).toString(16).padStart(2, '0')).join('')}`;
  for (let i = 0; i < 8; i++) {
    const [z, y, light] = [-1.95 + i * 0.45, -0.24 * (i + 1), Math.max(0.06, 1 - i * 0.17)];
    add(shade('#8f8c7c', light), [-1.34, BOTTOM, z], [1.34, y - 0.07, z + 0.45]);
    add(shade('#c2bda6', light), [-1.34, y - 0.07, z], [1.34, y, z + 0.47]);
  }
  for (let i = 0; i < 4; i++) {
    const [y0, y1, color] = [Math.max(BOTTOM, -0.6 * (i + 1)), -0.6 * i, shade('#4c6a68', 1 - i * 0.25)];
    for (const x of [-1.42, 1.42]) add(color, [x - 0.08, y0, -2], [x + 0.08, y1, 2]);
    add(color, [-1.34, y0, 1.84], [1.34, y1, 2]);
    add(color, [-1.34, y0, -2], [1.34, y1, -1.95]);
  }
  for (const x of [-1.42, 1.42]) add('#6f8a84', [x - 0.08, 0, -2], [x + 0.08, 0.08, 2]);
  add('#6f8a84', [-1.34, 0, 1.84], [1.34, 0.08, 2]);
  for (const x of [-1.42, 1.42]) {
    for (const z of [-1.92, -0.64, 0.64, 1.92]) add('#5a3a24', [x - 0.06, 0.08, z - 0.06], [x + 0.06, 0.74, z + 0.06], { style: 'wood' });
    add('#7d5030', [x - 0.08, 0.74, -2], [x + 0.08, 0.84, 2], { style: 'wood' });
  }
  add('#7d5030', [-1.34, 0.74, 1.84], [1.34, 0.84, 2], { style: 'wood' });
  for (const x of [-0.7, 0, 0.7]) add('#5a3a24', [x - 0.05, 0.08, 1.87], [x + 0.05, 0.74, 1.97], { style: 'wood' });
});

define('cone_1x1', (add) => {
  add('#2a2f38', [-0.24, 0, -0.24], [0.24, 0.05, 0.24]);
  [[0.17, '#e8702a'], [0.145, '#e8702a'], [0.12, '#f3ecd8'], [0.09, '#e8702a'], [0.06, '#e8702a']].forEach(([radius, color], i) =>
    add(color, [-radius, 0.05 + i * 0.12, -radius], [radius, 0.17 + i * 0.12, radius]));
});

define('bricks_2x1', (add) => {
  for (const z of [-0.3, 0, 0.3]) add('#a9713f', [-0.85, 0, z - 0.08], [0.85, 0.12, z + 0.08], { style: 'wood' });
  for (let row = 0; row < 4; row++) {
    const count = 5 - (row === 3 ? 2 : 0);
    for (let i = 0; i < count; i++) {
      const x = -0.8 + i * 0.32 + (row % 2) * 0.04;
      add(['#b5533a', '#a34732', '#c06246'][(row + i) % 3], [x, 0.12 + row * 0.14, -0.36], [x + 0.29, 0.25 + row * 0.14, 0.36]);
    }
  }
});
