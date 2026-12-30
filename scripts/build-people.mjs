// Crea las hojas de los personajes de la calle recoloreando las existentes (assets/sprites/*.png).
import { readFileSync, writeFileSync } from 'node:fs';
import { inflateSync } from 'node:zlib';
import { png } from './build-models.mjs';

const DIR = new URL('../assets/sprites/', import.meta.url);

function decode(name) {
  const data = readFileSync(new URL(`${name}.png`, DIR));
  const [width, height, depth, type] = [data.readUInt32BE(16), data.readUInt32BE(20), data[24], data[25]];
  const channels = { 2: 3, 3: 1, 6: 4 }[type];
  if ((depth !== 8 && type !== 3) || !channels || data[28]) throw new Error(`${name}: PNG no admitido (${depth} bits, tipo ${type}).`);
  const chunks = {};
  for (let at = 8; at < data.length; ) {
    const length = data.readUInt32BE(at);
    (chunks[data.toString('latin1', at + 4, at + 8)] ??= []).push(data.subarray(at + 8, at + 8 + length));
    at += length + 12;
  }
  const raw = inflateSync(Buffer.concat(chunks.IDAT));
  const stride = Math.ceil((width * channels * depth) / 8);
  const rows = new Uint8Array(stride * height);
  for (let y = 0; y < height; y++) {
    const filter = raw[y * (stride + 1)];
    for (let x = 0; x < stride; x++) {
      const [a, b, c] = [x >= channels ? rows[y * stride + x - channels] : 0, y ? rows[(y - 1) * stride + x] : 0, y && x >= channels ? rows[(y - 1) * stride + x - channels] : 0];
      const [pa, pb, pc] = [Math.abs(b - c), Math.abs(a - c), Math.abs(a + b - 2 * c)];
      const guess = [0, a, b, (a + b) >> 1, pa <= pb && pa <= pc ? a : pb <= pc ? b : c][filter];
      rows[y * stride + x] = raw[y * (stride + 1) + 1 + x] + guess;
    }
  }
  const pixels = new Uint8Array(width * height * 4);
  for (let i = 0; i < width * height; i++) {
    const p = type === 3
      ? (rows[Math.floor(i / width) * stride + (((i % width) * depth) >> 3)] >> (8 - depth - (((i % width) * depth) & 7))) & (2 ** depth - 1)
      : 0;
    const color = type === 3 ? [...chunks.PLTE[0].subarray(p * 3, p * 3 + 3), chunks.tRNS?.[0][p] ?? 255] : [...rows.subarray(i * channels, i * channels + channels), 255].slice(0, 4);
    pixels.set(color, i * 4);
  }
  return { width, height, pixels };
}

function toHsl([r, g, b]) {
  const [max, min] = [Math.max(r, g, b) / 255, Math.min(r, g, b) / 255];
  const [l, d] = [(max + min) / 2, max - min];
  if (d === 0) return [0, 0, l];
  const h = max === r / 255 ? ((g - b) / 255 / d) % 6 : max === g / 255 ? (b - r) / 255 / d + 2 : (r - g) / 255 / d + 4;
  return [(h * 60 + 360) % 360, d / (1 - Math.abs(2 * l - 1)), l];
}
const toRgb = ([h, s, l]) => [0, 8, 4].map((n) => {
  const k = (n + h / 30) % 12;
  return Math.round(255 * (l - s * Math.min(l, 1 - l) * Math.max(-1, Math.min(k - 3, 9 - k, 1))));
});

/** Cambia de tono la ropa que cae en `range`; `detail` retoca cada píxel según su sitio en el fotograma. */
function recolor(source, target, range, [hue, saturation, light], detail) {
  const { width, height, pixels } = decode(source);
  const inRange = (h) => (range[0] <= range[1] ? h >= range[0] && h <= range[1] : h >= range[0] || h <= range[1]);
  for (let i = 0; i < width * height; i++) {
    if (pixels[i * 4 + 3] < 128) continue;
    const [h, s, l] = toHsl(pixels.subarray(i * 4, i * 4 + 3));
    let color = inRange(h) && s > range[2] && l > 0.08 ? [hue, Math.min(1, s * saturation), Math.min(0.95, l * light)] : [h, s, l];
    color = detail?.(color, i % 32, Math.floor(i / width) % 32, Math.floor(i / width / 32)) ?? color;
    pixels.set(toRgb(color), i * 4);
  }
  writeFileSync(new URL(`${target}.png`, DIR), png(width, height, pixels));
  console.log(target);
}

const RED = [335, 12, 0.5];
const PURPLE = [235, 300, 0.25];
const TEAL = [160, 205, 0.2];
/** Barba, ropa gastada y manchas. */
const ragged = ([h, s, l], x, y, row) => {
  const skin = h > 12 && h < 45 && s > 0.3 && l > 0.5;
  if (skin && row < 3 && y >= 13 && y <= 15) return [24, 0.25, 0.2];
  if (skin) return [h, s * 0.75, l * 0.85];
  if (y > 16 && (x * 7 + y * 5) % 11 === 0) return [30, 0.2, l * 0.7];
  return [h, s * 0.8, l];
};
/** Banda de guerra en la frente, como en la semana de bienvenida. */
const rebel = (color, _x, y) => (y === 8 && color[2] > 0.05 ? [52, 0.95, 0.55] : color);

recolor('npc_vendedora', 'npc_lucy', [8, 30, 0.78], [335, 0.75, 0.95]);
recolor('npc_it', 'npc_subway', TEAL, [145, 1.2, 1.05]);
recolor('npc_purple', 'npc_chou', PURPLE, [2, 1.1, 1.05]);
recolor('npc_red', 'ped_1', RED, [205, 0.8, 1.05]);
recolor('npc_red', 'ped_2', RED, [48, 0.85, 1.2]);
recolor('npc_purple', 'ped_3', PURPLE, [150, 0.8, 1]);
recolor('npc_it', 'ped_4', TEAL, [275, 0.7, 1.2]);
recolor('npc_vendedora', 'ped_5', [8, 30, 0.78], [195, 0.8, 1]);
recolor('npc_it', 'npc_piedrero', TEAL, [38, 0.35, 0.95], ragged);
recolor('npc_purple', 'npc_rebelde', PURPLE, [18, 1.3, 1.1], rebel);
