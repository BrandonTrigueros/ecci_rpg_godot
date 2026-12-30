// Maquetas y suelos del exterior: fachada de la ECCI, calle de comidas, vehículos y mobiliario urbano.
import { writeFileSync } from 'node:fs';
import { GLYPHS } from '../src/render/signLabel.ts';
import { ART, define, png } from './build-models.mjs';

Object.assign(ART, { t: '#1f3038', l: '#6d909c', f: '#dfe5e6', v: '#2b2c78', m: '#8a8f8c', e: '#2f8a4a', u: '#2a3a8c' });
const WALL = { hide: ['back'] };

/** Ventanal: vidrio con reflejos en diagonal y marcos entre paños. */
function glazing(width, height, columns, rows, frame = 'f') {
  const [w, h] = [Math.round(width * 20), Math.round(height * 20)];
  return Array.from({ length: h }, (_, y) => Array.from({ length: w }, (_, x) => {
    const edge = Math.floor((x * columns) / w) !== Math.floor(((x - 1) * columns) / w) || Math.floor((y * rows) / h) !== Math.floor(((y - 1) * rows) / h);
    if (edge || x === w - 1 || y === h - 1) return frame;
    return (x + y) % 34 < 7 ? 'l' : 't';
  }).join(''));
}
const window = (add, x0, x1, y0, y1, z, columns, rows, frame) =>
  add('#1f3038', [x0, y0, z], [x1, y1, z + 0.05], { art: { front: glazing(x1 - x0, y1 - y0, columns, rows, frame) }, ...WALL });

/** Rótulo de letras de 5x7 centrado en `x`; `size` es lo que mide cada punto. */
function lettering(add, text, x, y, z, size, ink, color, options = {}) {
  const lines = Array.from({ length: 7 }, (_, row) => [...text].map((char) => {
    const bits = parseInt((GLYPHS[char] ?? '00000000000000').slice(row * 2, row * 2 + 2), 16);
    return Array.from({ length: 6 }, (_, i) => (i < 5 && bits & (16 >> i) ? ink : '.')).join('');
  }).join('').slice(0, -1));
  const [w, blank] = [lines[0].length + 4, '.'.repeat(lines[0].length + 4)];
  const front = [blank, ...lines.map((line) => `..${line}..`), blank];
  add(color, [x - (w * size) / 2, y, z], [x + (w * size) / 2, y + 9 * size, z + 0.08], { art: { front }, ...WALL, ...options });
}

/** Tela a franjas verticales. */
const striped = (width, a, b) => [Array.from({ length: Math.round(width * 4) }, (_, i) => (i % 2 ? a : b)).join('')];

define('ecciFacade_26x6', (add) => {
  const concrete = '#9c9b91';
  // Ala izquierda: azul arriba, amarillo en medio y celeste abajo.
  add('#6f8290', [-13, 0, -3], [-5, 6.6, -0.6], WALL);
  for (const [y0, y1] of [[6, 6.7], [3.9, 4.5], [2, 2.4]]) add(concrete, [-13, y0, -0.6], [-5, y1, -0.35], WALL);
  add('#2b2c78', [-13, 4.5, -0.6], [-5, 6, -0.5], WALL);
  add('#e8b02e', [-13, 2.4, -0.6], [-5, 3.9, -0.5], WALL);
  add('#3aa3bd', [-13, 0, -0.6], [-5, 2, -0.5], WALL);
  for (const x of [-12.8, -9]) {
    window(add, x, x + 3.6, 4.9, 5.75, -0.5, 6, 2);
    window(add, x, x + 3.6, 2.8, 3.6, -0.5, 5, 1);
    window(add, x, x + 3.6, 0.5, 1.7, -0.5, 4, 2);
  }
  add(concrete, [-9.2, 0, -0.6], [-9, 6.7, -0.3], WALL);
  // Bloque gris con el ventanal enmarcado.
  add('#8797a5', [-5, 0, -3], [3.2, 6.8, 0.1], WALL);
  add(concrete, [-4.3, 4.1, 0.1], [2.5, 6.3, 0.35], WALL);
  window(add, -4, 2.2, 4.3, 6.05, 0.35, 5, 3);
  add('#e9ecec', [3.3, 0, -3], [5.3, 7.8, 0.3], WALL);
  add('#c4cacb', [4.7, 0.2, 0.3], [4.8, 7.5, 0.36], WALL);
  add('#8797a5', [5.3, 0, -3], [6.4, 6.6, -0.6], WALL);
  window(add, 5.5, 6.3, 4.6, 6, -0.6, 1, 3);
  add('#74879a', [6.4, 0, -3], [13, 7.5, 0.4], WALL);
  add(concrete, [6.4, 4.2, 0.4], [13, 4.8, 0.5], WALL);
  add(concrete, [6.4, 7.1, 0.4], [13, 7.6, 0.55], WALL);
  window(add, 7.6, 12.4, 6.2, 6.9, 0.4, 6, 1);
  window(add, 10.2, 12.4, 2.6, 3.4, 0.4, 3, 1);
  // Entrada: pórtico de concreto a la izquierda y volumen blanco a la derecha.
  add('#e9ecec', [-2.8, 0, 0.1], [9, 4.4, 2.2], WALL);
  add('#1b2029', [-2.4, 2.85, 2.2], [5.6, 3.3, 2.22], WALL);
  add('#8d8c82', [-7.4, 0, 0.1], [-6.9, 3.4, 3], WALL);
  add('#8d8c82', [-7.4, 3.4, 0.1], [6.2, 3.7, 3], WALL);
  add('#8d8c82', [-1.2, 2.5, 2.2], [-0.95, 3.4, 2.8], WALL);
  add('#b5563c', [-6.9, 0, 0.6], [-2.8, 0.05, 3]);
  window(add, -6.9, -2.8, 0.05, 3.4, 1.4, 2, 2);
  add('#0f171c', [-4.7, 0.05, 1.45], [-3, 1.75, 1.5], WALL);
  add('#f3ecd8', [-6.6, 0.9, 1.45], [-6.2, 1.4, 1.48], WALL);
  add('#ffe9a8', [-5.2, 3.3, 2.2], [-4.6, 3.4, 2.5], { glow: true });
  lettering(add, 'ECCI', 3.2, 3.75, 2.2, 0.075, 'n', '#e9ecec');
});

define('lucyFront_18x5', (add) => {
  add('#c9502b', [-9, 0, -2.5], [9, 2.5, 0], WALL);
  add('#7a2f1c', [-9, 0, 0], [-1.6, 0.8, 0.06], WALL);
  add('#7a2f1c', [1.6, 0, 0], [9, 0.8, 0.06], WALL);
  add('#15241c', [-1.5, 0, 0], [1.5, 2.1, 0.05], WALL);
  add('#2f6b45', [-1.4, 1.5, 0.05], [1.4, 2.05, 0.08], WALL);
  for (const x of [-8.4, -4.8, 2.4, 5.6]) window(add, x, x + 2.6, 0.95, 1.95, 0.02, 3, 1, 'b');
  for (let i = 0; i < 5; i++) add(i % 2 ? '#b0473c' : '#c25a4a', [-9.2, 2.5 + i * 0.18, -2.5 + i * 0.32], [9.2, 2.7 + i * 0.18, 1 - i * 0.55], WALL);
  add('#e3c62f', [-3.6, 3, 0.75], [3.6, 4.3, 0.85], WALL);
  add('#7a1f24', [-3.4, 3.12, 0.85], [3.4, 4.18, 0.88], WALL);
  lettering(add, 'JARDÍN DE LUCY'.normalize('NFD').replace(/\p{M}/gu, ''), 0, 3.52, 0.88, 0.072, 'y', '#7a1f24');
  add('#f3c9d0', [-3.15, 3.25, 0.88], [-2.95, 3.45, 0.92]);
  // Verja con plantas a los lados de la entrada.
  for (const side of [-1, 1]) {
    for (let i = 0; i < 17; i++) add('#23272e', [side * (2 + i * 0.42) - 0.03, 0, 2.3], [side * (2 + i * 0.42) + 0.03, 1.5, 2.36]);
    for (const y of [0.25, 1.3]) add('#23272e', [Math.min(side * 2, side * 8.8), y, 2.3], [Math.max(side * 2, side * 8.8), y + 0.06, 2.36]);
    for (let i = 0; i < 6; i++) add(['#3f7a3a', '#4f8f45'][i % 2], [side * (2.8 + i) - 0.4, 0, 1.9], [side * (2.8 + i) + 0.4, 0.45 + (i % 3) * 0.12, 2.25], { style: 'cloth' });
    // Toldo lila de feria.
    for (const x of [3.4, 6.6]) for (const z of [0.4, 1.8]) add('#dfe5e6', [side * x - 0.04, 0, z - 0.04], [side * x + 0.04, 1.8, z + 0.04]);
    for (let i = 0; i < 4; i++) add(i === 0 ? '#7a78b8' : '#d5d4ea', [side * 5 - 1.8 + i * 0.42, 1.8 + i * 0.16, 0.2 + i * 0.2], [side * 5 + 1.8 - i * 0.42, 1.98 + i * 0.16, 2 - i * 0.2], { style: 'cloth' });
  }
  add('#f3ecd8', [1.55, 0, 1.7], [2.05, 0.95, 1.8], { art: { front: ['wwwwwwww', 'wkkkkkkw', 'wwwwwwww', 'wkkkkwww', 'wwwwwwww', 'wkkkkkww', 'wwwwwwww', 'wkkkwwww'] } });
});

define('subwayFront_12x5', (add) => {
  add('#c9bd97', [-6, 0, -2.5], [6, 6, 1.6], WALL);
  add('#7d6f63', [-6, 0, 1.6], [6, 0.6, 1.66], WALL);
  for (const y of [3.3, 5.8]) add('#a39870', [-6, y, 1.6], [6, y + 0.2, 1.75], WALL);
  for (const x of [-5.4, -1.6, 2.2]) window(add, x, x + 3, 3.9, 5.3, 1.6, 4, 2, 'm');
  window(add, -5.6, -0.6, 0.6, 2.3, 1.66, 4, 1);
  window(add, 3, 5.6, 0.6, 2.3, 1.66, 2, 1);
  window(add, 0, 2.4, 0.05, 2.3, 1.66, 2, 1);
  for (let i = 0; i < 3; i++) add('#12723c', [-6.15, 2.35 + i * 0.2, 1.6], [6.15, 2.57 + i * 0.2, 2.5 - i * 0.28], WALL);
  add('#ffd23c', [-6.15, 2.3, 2.42], [6.15, 2.38, 2.5], WALL);
  lettering(add, 'SUBWAY', -1.8, 2.42, 2.42, 0.05, 'y', '#12723c');
  lettering(add, 'SUBWAY', 3.8, 2.42, 2.42, 0.05, 'y', '#12723c');
  lettering(add, 'ABIERTO', -4.4, 1.7, 1.72, 0.03, 'r', '#1b2029', { glow: true });
  add('#2a3a8c', [-6.2, 3.55, 1.7], [-3.2, 5.55, 1.85], WALL);
  lettering(add, 'SUB DEL DIA', -4.7, 4.75, 1.85, 0.04, 'w', '#2a3a8c');
  lettering(add, '2990', -4.7, 3.85, 1.85, 0.08, 'y', '#2a3a8c');
});

define('chouFront_16x6', (add) => {
  add('#4a4f58', [-8, 0, -3], [8, 5.4, -1.2], WALL);
  add('#2a2320', [-7.4, 0, -1.2], [7.4, 2.5, -1.15], WALL);
  // Piso de arriba abierto con vigas y baranda.
  add('#d9a02c', [-8, 3.3, -1.2], [-4.6, 5.4, -1.1], WALL);
  add('#a8362f', [4.6, 3.3, -1.2], [8, 5.4, -1.1], WALL);
  window(add, -4.4, 4.4, 3.6, 5, -1.2, 7, 2, 'm');
  add('#59616c', [-8.2, 5.4, -3], [8.2, 5.6, 1.2], WALL);
  add('#59616c', [-8, 3.1, -1.2], [8, 3.3, 1], WALL);
  for (let i = 0; i < 33; i++) add('#2f343d', [-8 + i * 0.5 - 0.02, 3.3, 0.94], [-8 + i * 0.5 + 0.02, 3.95, 0.98]);
  add('#2f343d', [-8, 3.92, 0.92], [8, 4, 1]);
  for (const x of [-7.9, -2.7, 2.7, 7.9]) add('#c9682c', [x - 0.12, 0, 0.7], [x + 0.12, 3.1, 0.95], WALL);
  add('#2a3580', [-8.1, 2.35, 1], [8.1, 3.6, 1.15], WALL);
  add('#c9ccd8', [-8.1, 2.35, 1.15], [8.1, 2.45, 1.18], WALL);
  lettering(add, 'PLAZA CHOU', 0, 2.55, 1.15, 0.1, 'w', '#2a3580');
  // Locales iluminados al fondo.
  [['#c9433b', 'TERIYAKI', -5.2], ['#4f8f45', 'WOK', 0], ['#e8963c', 'JUGOS', 5.2]].forEach(([color, name, x]) => {
    add('#59616c', [x - 2, 0, -1.15], [x + 2, 0.95, -0.7], { style: 'metal' });
    add(color, [x - 2, 1.75, -1.15], [x + 2, 2.3, -1], WALL);
    lettering(add, name, x, 1.8, -1, 0.045, 'w', color, { glow: true });
    add('#ffe9b0', [x - 1.8, 1.05, -1.14], [x + 1.8, 1.7, -1.1], { glow: true, hide: ['back'] });
  });
  add('#1d4fa0', [5.4, 2.45, 1.15], [7.8, 2.95, 1.2], WALL);
  lettering(add, 'REFRESCOS', 6.6, 2.48, 1.2, 0.036, 'w', '#1d4fa0');
});

const shopFront = (name, color, trim, label, labelColor, ink) => define(name, (add) => {
  add(color, [-4, 0, -2.5], [4, 3.6, 1.6], WALL);
  add(trim, [-4, 0, 1.6], [4, 0.55, 1.68], WALL);
  add(trim, [-0.9, 0, 1.6], [0.9, 2.1, 1.7], { art: { front: ['..........', '.kkkkkkkk.', '.........k', '....kk....', '....kk....'] }, ...WALL });
  window(add, -3.5, -1.3, 0.8, 2, 1.62, 3, 2);
  window(add, 1.3, 3.5, 0.8, 2, 1.62, 3, 2);
  for (let i = 0; i < 5; i++) add(['#a8583a', '#bb6a48'][i % 2], [-4.2, 3.6 + i * 0.2, -2.5 + i * 0.3], [4.2, 3.82 + i * 0.2, 2 - i * 0.65], WALL);
  lettering(add, label, 0, 2.45, 1.62, 0.07, ink, labelColor);
});
shopFront('fitosFront_8x5', '#e2d08a', '#1f6b60', "FITO'S BAR", '#a8362f', 'w');
shopFront('copiasFront_8x5', '#b9c4ba', '#3d5f96', 'COPIAS', '#2f8a4a', 'w');

const wheels = (add, x, z, radius = 0.3) => {
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    add('#15181d', [sx * x - radius, 0.04, sz * z - 0.1], [sx * x + radius, radius * 2 - 0.02, sz * z + 0.1]);
    add('#a9b4c2', [sx * x - radius * 0.5, radius * 0.5, sz * (z + 0.1) - 0.01], [sx * x + radius * 0.5, radius * 1.5, sz * (z + 0.1) + 0.01]);
  }
};
// Los vehículos miran hacia +X.
[['car1', '#c0392f'], ['car2', '#2f4f7f'], ['car3', '#dfe3e6'], ['taxi', '#c62f24']].forEach(([name, color]) => define(`${name}_4x2`, (add) => {
  wheels(add, 1.05, 0.68);
  add(color, [-1.75, 0.24, -0.76], [1.75, 0.72, 0.76]);
  add(color, [-1.05, 0.72, -0.68], [0.75, 0.78, 0.68]);
  add('#22323c', [-1.1, 0.76, -0.66], [0.72, 1.14, 0.66], { art: { front: ['tttttttttktttttttt', 'tllttttttktltttttt', 'ttlltttttkttltttt'.padEnd(18, 't')], back: ['ttttttttkttttttttt', 'tllttttttktltttttt', 'ttttttttkttttttttt'] } });
  add(color, [-0.95, 1.14, -0.64], [0.45, 1.22, 0.64]);
  for (const z of [-0.52, 0.52]) {
    add('#fff3c4', [1.75, 0.46, z - 0.14], [1.78, 0.62, z + 0.14], { glow: true });
    add('#d0342a', [-1.78, 0.46, z - 0.14], [-1.75, 0.62, z + 0.14], { glow: true });
  }
  add('#2a2f38', [-1.8, 0.2, -0.72], [-1.7, 0.36, 0.72]);
  add('#2a2f38', [1.7, 0.2, -0.72], [1.8, 0.36, 0.72]);
  if (name === 'taxi') {
    add('#ffd23c', [-0.35, 1.22, -0.2], [0.05, 1.38, 0.2], { glow: true });
    add('#ffd23c', [-0.5, 0.36, 0.76], [0.1, 0.62, 0.77], { art: { front: ['...k...', '..kkk..', '...k...'] } });
  }
}));

define('bus_8x2', (add) => {
  wheels(add, 2.6, 0.82, 0.38);
  add('#8fce7c', [-3.8, 0.3, -0.94], [3.8, 1.05, 0.94]);
  add('#e8963c', [-3.8, 0.86, 0.94], [3.8, 0.98, 0.96]);
  add('#22323c', [-3.75, 1.05, -0.9], [3.75, 1.75, 0.9], { art: { front: glazing(7.5, 0.7, 8, 1, 'e'), back: glazing(7.5, 0.7, 8, 1, 'e') } });
  add('#a6dc92', [-3.8, 1.75, -0.94], [3.8, 2, 0.94]);
  add('#dfe5e6', [-1.4, 2, -0.5], [0.6, 2.14, 0.5]);
  lettering(add, 'BUS INTERNO UCR', -0.4, 0.4, 0.95, 0.045, 'w', '#2f7a45');
  const mirror = (tone, [x0, y0, z0], [x1, y1, z1], { art }) => add(tone, [x0, y0, z0], [x1, y1, z1], { art: { back: art.front }, hide: ['front'] });
  lettering(mirror, 'BUS INTERNO UCR', 0.4, 0.4, -1.03, 0.045, 'w', '#2f7a45');
  for (const z of [-0.65, 0.65]) add('#fff3c4', [3.8, 0.5, z - 0.16], [3.83, 0.7, z + 0.16], { glow: true });
});

define('busStop_5x2', (add) => {
  for (const x of [-2.2, 2.2]) for (const z of [-0.7, 0.6]) add('#59616c', [x - 0.06, 0, z - 0.06], [x + 0.06, 2, z + 0.06], { style: 'metal' });
  add('#3f6f8a', [-2.4, 2, -0.9], [2.4, 2.16, 0.85]);
  add('#8fb4c2', [-2.2, 0.35, -0.74], [2.2, 1.8, -0.7], { art: { front: glazing(4.4, 1.45, 4, 1, 'm') } });
  add('#8a5a34', [-1.6, 0.42, -0.5], [1, 0.52, -0.1], { style: 'wood' });
  for (const x of [-1.4, 0.8]) add('#3a3f47', [x - 0.05, 0, -0.45], [x + 0.05, 0.42, -0.15]);
  lettering(add, 'BUS INTERNO', 0, 2.12, 0.82, 0.05, 'w', '#1f5468');
});

define('streetlight_1x1', (add) => {
  add('#4a4f58', [-0.14, 0, -0.14], [0.14, 0.25, 0.14]);
  add('#6b7480', [-0.05, 0.25, -0.05], [0.05, 3.6, 0.05], { style: 'metal' });
  add('#6b7480', [-0.05, 3.5, -0.05], [0.05, 3.58, 0.8]);
  add('#ffe9a8', [-0.1, 3.42, 0.5], [0.1, 3.5, 0.85], { glow: true });
});

define('track_4x2', (add) => {
  for (let i = 0; i < 6; i++) add('#5a4334', [-1.85 + i * 0.68, 0, -0.85], [-1.6 + i * 0.68, 0.04, 0.85], { style: 'wood' });
  for (const z of [-0.5, 0.5]) add('#8c8f94', [-2, 0.04, z - 0.05], [2, 0.08, z + 0.05], { style: 'metal' });
});

define('crosswalk_4x7', (add) => {
  for (let i = 0; i < 7; i++) add('#e6e2d2', [-1.6, 0.005, -3.25 + i], [1.6, 0.015, -2.75 + i], { hide: ['front', 'back', 'left', 'right'] });
});
define('laneMark_2x1', (add) => add('#e0b93a', [-0.8, 0.005, -0.06], [0.8, 0.015, 0.06], { hide: ['front', 'back', 'left', 'right'] }));

define('hedge_4x1', (add) => {
  for (let i = 0; i < 9; i++) {
    const [x, tall] = [-1.78 + i * 0.44, 1.1 + ((i * 7) % 5) * 0.1];
    add(['#35692f', '#417a38', '#2f5f2c'][i % 3], [x - 0.24, 0, -0.4 + (i % 2) * 0.06], [x + 0.24, tall, 0.36 + (i % 3) * 0.05], { style: 'cloth' });
  }
});

define('tree_2x2', (add) => {
  add('#5f432c', [-0.14, 0, -0.14], [0.14, 1.5, 0.14], { style: 'wood' });
  [[0, 1.4, 0, 0.75, 0.7], [-0.45, 1.75, 0.15, 0.5, 0.6], [0.45, 1.8, -0.1, 0.52, 0.6], [0, 2.1, 0, 0.6, 0.65], [0.05, 2.65, 0, 0.36, 0.35]].forEach(([x, y, z, r, h], i) =>
    add(['#3f7a3a', '#4a8a42', '#356b33', '#549649', '#62a455'][i], [x - r, y, z - r], [x + r, y + h, z + r], { style: 'cloth' }));
});

define('banana_2x2', (add) => {
  add('#7a6a42', [-0.1, 0, -0.1], [0.1, 1.5, 0.1], { style: 'wood' });
  for (let i = 0; i < 8; i++) {
    const [dx, dz] = [Math.cos((i * Math.PI) / 4), Math.sin((i * Math.PI) / 4)];
    for (let k = 0; k < 4; k++) {
      const [cx, cz, y] = [dx * (0.15 + k * 0.24), dz * (0.15 + k * 0.24), 1.5 + [0.12, 0.3, 0.28, 0.08][k] + (i % 2) * 0.12];
      add(['#4f9a3f', '#5fae4a'][i % 2], [cx - 0.16, y, cz - 0.16], [cx + 0.16, y + 0.07, cz + 0.16]);
    }
  }
});

define('cactusBed_6x2', (add) => {
  add('#5a4334', [-2.9, 0, -0.8], [2.9, 0.14, 0.8], { style: 'cloth' });
  for (let i = 0; i < 12; i++) add(['#8d8c82', '#a19f92'][i % 2], [-2.95 + i * 0.49, 0, 0.62 + (i % 3) * 0.04], [-2.55 + i * 0.49, 0.24 + (i % 2) * 0.08, 0.9]);
  [[0.4, 2.5], [0.75, 3.1], [1.1, 2.3], [1.45, 1.6], [0.1, 1.5]].forEach(([x, tall], i) => add(['#46703f', '#537f49'][i % 2], [x - 0.11, 0.14, -0.35 + (i % 2) * 0.3], [x + 0.11, tall, -0.13 + (i % 2) * 0.3], { style: 'metal' }));
  for (const [x, z, r] of [[-2.2, 0.1, 0.45], [-1.2, 0.2, 0.4], [2.2, 0.1, 0.55]]) for (let k = 0; k < 3; k++) add(['#5d9c56', '#79b56a', '#8cc47a'][k], [x - r + k * 0.12, 0.14 + k * 0.2, z - r + k * 0.12], [x + r - k * 0.12, 0.36 + k * 0.2, z + r - k * 0.12], { style: 'cloth' });
});

define('railing_4x1', (add) => {
  for (let i = 0; i < 5; i++) add('#8a94a1', [-1.9 + i * 0.95 - 0.04, 0, -0.04], [-1.9 + i * 0.95 + 0.04, 0.8, 0.04], { style: 'metal' });
  for (const y of [0.42, 0.8]) add('#a9b4c2', [-2, y, -0.05], [2, y + 0.08, 0.05], { style: 'metal' });
});

// --- Interiores ---

const counter = (name, color, top, extras) => define(name, (add) => {
  add(color, [-2.5, 0, -0.45], [2.5, 0.86, 0.42]);
  add(top, [-2.55, 0.86, -0.5], [2.55, 0.95, 0.46], { style: 'metal' });
  extras(add);
});
const trays = (add, colors) => {
  add('#a9b4c2', [-2.3, 0.95, -0.36], [1.3, 1, 0.26], { style: 'metal' });
  colors.forEach((color, i) => add(color, [-2.2 + i * (3.4 / colors.length), 1, -0.28], [-2.28 + (i + 1) * (3.4 / colors.length), 1.06, 0.18], { style: 'cloth' }));
  add('#bfe0e8', [-2.35, 1.3, -0.1], [1.35, 1.34, 0.3]);
  for (const x of [-2.3, 1.3]) add('#8a94a1', [x - 0.03, 0.95, 0.24], [x + 0.03, 1.3, 0.3]);
};
const register = (add) => {
  add('#2f343d', [1.6, 0.95, -0.2], [2.2, 1.12, 0.2]);
  add('#6fd0e0', [1.68, 1.12, -0.1], [2.12, 1.4, -0.04], { glow: true });
};
counter('counterLucy_5x1', '#c9502b', '#7d5030', (add) => { trays(add, ['#1f1a1c', '#f3ecd8', '#a9713f', '#e8963c', '#6fae4a', '#c9433b']); register(add); });
counter('counterSubway_5x1', '#12723c', '#dfe5e6', (add) => { trays(add, ['#6fae4a', '#c9433b', '#ffd866', '#d9a07a', '#8fce5c', '#f3ecd8', '#4a2f1c']); register(add); });
counter('counterChou_5x1', '#6b7480', '#a9b4c2', (add) => { trays(add, ['#8a4a22', '#f3ecd8', '#5d9c56', '#d9682c', '#e8c08a']); register(add); });

const board = (name, color, ink, title, dishes) => define(name, (place) => {
  const add = (tone, [x0, y0, z0], [x1, y1, z1], options) => place(tone, [x0, y0 + 0.95, z0], [x1, y1 + 0.95, z1], options);
  add(color, [-1.45, 0, -0.08], [1.45, 1.02, 0.02]);
  lettering(add, title, 0, 0.56, 0.02, 0.05, ink, color);
  dishes.forEach((dish, i) => {
    const x = -1 + i;
    add('#f3ecd8', [x - 0.34, 0.12, 0.02], [x + 0.34, 0.54, 0.04]);
    dish.forEach((tone, k) => add(tone, [x - 0.26 + (k % 2) * 0.26, 0.17 + Math.floor(k / 2) * 0.16, 0.04], [x + (k % 2) * 0.26, 0.32 + Math.floor(k / 2) * 0.16, 0.06]));
  });
});
board('menuLucy_3x1', '#7a1f24', 'y', 'CASADOS', [['#1f1a1c', '#f3ecd8', '#a9713f', '#6fae4a'], ['#5a3a2a', '#e8963c', '#ffd866', '#5a3a2a'], ['#1f1a1c', '#c9433b', '#6fae4a', '#a9713f']]);
board('menuSubway_3x1', '#12723c', 'y', 'SUBS', [['#d9a05c', '#6fae4a', '#c9433b', '#d9a05c'], ['#b57a45', '#ffd866', '#6fae4a', '#b57a45'], ['#d9a05c', '#8a4a22', '#ffd866', '#d9a05c']]);
board('menuChou_3x1', '#1d4fa0', 'w', 'TERIYAKI', [['#8a4a22', '#f3ecd8', '#5d9c56', '#8a4a22'], ['#e8c08a', '#d9682c', '#5d9c56', '#e8c08a'], ['#8a4a22', '#e8c08a', '#c9433b', '#f3ecd8']]);

define('booth_2x3', (add) => {
  add('#3a3f47', [-0.1, 0, -0.1], [0.1, 0.6, 0.1]);
  add('#c9a56a', [-0.85, 0.6, -0.45], [0.85, 0.68, 0.45], { style: 'wood' });
  for (const side of [-1, 1]) {
    add('#e2b93a', [-0.85, 0, side * 0.95 - 0.28], [0.85, 0.38, side * 0.95 + 0.28]);
    add('#12723c', [-0.85, 0.38, side * 1.28 - 0.07], [0.85, 0.95, side * 1.28 + 0.07]);
  }
});

// --- Objetos del combate; miran hacia +X ---

define('alpaca_1x1', (add) => {
  const wool = { style: 'cloth' };
  for (const x of [-0.26, 0.2]) for (const z of [-0.14, 0.14]) add('#d8c6a4', [x - 0.06, 0, z - 0.06], [x + 0.06, 0.36, z + 0.06]);
  add('#f1e4c8', [-0.42, 0.32, -0.25], [0.34, 0.8, 0.25], wool);
  add('#e4d3b0', [-0.36, 0.76, -0.2], [0.28, 0.86, 0.2], wool);
  add('#c9433b', [-0.2, 0.5, -0.27], [0.12, 0.88, 0.27], { art: { front: ['yryryryr', 'cccccccc', 'rrrrrrrr', 'yryryryr'] } });
  add('#f1e4c8', [0.2, 0.7, -0.13], [0.44, 1.3, 0.13], wool);
  add('#f7eeda', [0.16, 1.22, -0.17], [0.5, 1.52, 0.17], wool);
  add('#d8c6a4', [0.48, 1.22, -0.1], [0.66, 1.4, 0.1]);
  add('#1b2029', [0.4, 1.36, 0.17], [0.46, 1.43, 0.18]);
  for (const z of [-0.12, 0.12]) add('#e4d3b0', [0.22, 1.5, z - 0.04], [0.3, 1.68, z + 0.04]);
});
define('rooster_1x1', (add) => {
  add('#d62f2a', [-0.09, 0, -0.09], [0.09, 0.4, 0.09], { art: { front: ['rrrrrr', 'yyyyyy', 'rwrrwr', 'rrwwrr', 'yyyyyy', 'rrrrrr'] } });
  add('#ffd23c', [-0.05, 0.4, -0.05], [0.05, 0.52, 0.05]);
  add('#1b2029', [-0.055, 0.52, -0.055], [0.055, 0.58, 0.055]);
});
define('stone_1x1', (add) => {
  add('#8a8f8c', [-0.14, 0, -0.12], [0.14, 0.2, 0.12], { style: 'cloth' });
  add('#a3a8a4', [-0.09, 0.2, -0.08], [0.08, 0.27, 0.08]);
});
define('book_1x1', (add) => {
  add('#2f5fae', [-0.2, 0, -0.14], [0.2, 0.32, 0.02], { art: { front: ['nnnnnnnnnn', 'nwwwwwwwwn', 'nnnnnnnnnn', 'nnnyynnnnn', 'nnnyynnnnn', 'nnnnnnnnnn'] } });
  add('#f3ecd8', [-0.18, 0.02, 0.02], [0.2, 0.3, 0.06]);
});

// --- Suelos: 32x32, tres variantes ---

const noise = (x, y, seed) => {
  let s = Math.imul(x + 11, 374761393) + Math.imul(y + 5, 668265263) + Math.imul(seed + 1, 1442695041);
  s = Math.imul(s ^ (s >>> 13), 1274126177);
  return ((s ^ (s >>> 16)) >>> 0) / 4294967296;
};
const FLOORS = {
  asphalt: (x, y, v) => {
    const crack = v === 3 && Math.abs(x - 14 - Math.round(3 * Math.sin(y / 4))) < 1 && y > 5 && y < 26;
    return [66, 70, 78].map((c) => c * (crack ? 0.72 : 0.94 + 0.12 * noise(x >> 1, y >> 1, v) + (noise(x, y, v + 9) > 0.96 ? 0.18 : 0)));
  },
  sidewalk: (x, y, v) => {
    const joint = x % 16 === 0 || y % 16 === 0;
    const tint = 0.95 + 0.07 * noise(x >> 4, y >> 4, v);
    return [168, 163, 150].map((c) => c * (joint ? 0.74 : tint * (0.97 + 0.06 * noise(x >> 1, y >> 1, v + 3)) + (x % 16 === 1 || y % 16 === 1 ? 0.06 : 0)));
  },
  ballast: (x, y, v) => {
    const stone = noise(x >> 1, y >> 1, v);
    return [128, 118, 108].map((c) => c * (0.62 + 0.55 * stone));
  },
};
for (const [name, color] of Object.entries(FLOORS)) {
  for (const variant of [1, 2, 3]) {
    const pixels = new Uint8Array(32 * 32 * 4);
    for (let y = 0; y < 32; y++) for (let x = 0; x < 32; x++) pixels.set([...color(x, y, variant).map((c) => Math.min(255, Math.round(c))), 255], (y * 32 + x) * 4);
    writeFileSync(new URL(`../assets/floors/${name}_${variant}.png`, import.meta.url), png(32, 32, pixels));
  }
}
