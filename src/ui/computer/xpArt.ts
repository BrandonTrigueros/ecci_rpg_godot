import { type Brush, disc, fill, sprite } from '../pixel/art.ts';

const COLORS: Readonly<Record<string, string>> = {
  k: '#1b2333', w: '#ffffff', y: '#ffd75e', o: '#d99a2b', b: '#2f6fd6', c: '#8fc7ff', g: '#4caf50', s: '#c3ccd8', d: '#6b7688', r: '#d8483e',
};

const ICONS = {
  folder: ['................', '................', '.kkkkkk.........', 'kyyyyyyk........', 'kyyyyyyykkkkkk..', 'kyyyyyyyyyyyyyk.', 'kyyyyyyyyyyyyyk.', 'kwwwwwwwwwwwwwk.', 'kyyyyyyyyyyyyyk.', 'kyyyyyyyyyyyyyk.', 'kyyyyyyyyyyyyyk.', 'kyyyyyyyyyyyyyk.', 'koooooooooooook.', '.kkkkkkkkkkkkk..', '................', '................'],
  text: ['..kkkkkkkkk.....', '..kwwwwwwwkk....', '..kwwwwwwwksk...', '..kwwwwwwwkkkk..', '..kwddddddwwwk..', '..kwwwwwwwwwwk..', '..kwddddddddwk..', '..kwwwwwwwwwwk..', '..kwdddddddwwk..', '..kwwwwwwwwwwk..', '..kwddddddddwk..', '..kwwwwwwwwwwk..', '..kwddddwwwwwk..', '..kwwwwwwwwwwk..', '..kkkkkkkkkkkk..', '................'],
  code: ['..kkkkkkkkk.....', '..kwwwwwwwkk....', '..kwwwwwwwksk...', '..kwwwwwwwkkkk..', '..kwwwwwwwwwwk..', '..kwwwbbbbbwwk..', '..kwwbbbbbbbwk..', '..kwwbbwwwbbwk..', '..kwwbbwwwwwwk..', '..kwwbbwwwbbwk..', '..kwwbbbbbbbwk..', '..kwwwbbbbbwwk..', '..kwwwwwwwwwwk..', '..kwwwwwwwwwwk..', '..kkkkkkkkkkkk..', '................'],
  globe: ['.....kkkkkk.....', '...kkccggcckk...', '..kccggggggcck..', '.kcccgggggggcbk.', '.kccccggggcccbk.', 'kcccccccgccccbbk', 'kggcccccccccgbbk', 'kgggccccccccggbk', 'kggggcccccccggbk', 'kggggccccccgggbk', 'kbgggcccccccgbbk', '.kbggcccccccbbk.', '.kbbgccccccbbbk.', '..kbbbbbbbbbbk..', '...kkbbbbbbkk...', '.....kkkkkk.....'],
  computer: ['................', '.kkkkkkkkkkkkkk.', '.kssssssssssssk.', '.ksbbbbbbbbbbsk.', '.ksbccbbbbbbbsk.', '.ksbcbbbbbbbbsk.', '.ksbbbbbbbbbbsk.', '.ksbbbbbbbbbbsk.', '.ksbbbbbbbbbbsk.', '.kssssssssssgsk.', '.kkkkkkkkkkkkkk.', '......kssk......', '....kkkkkkkk....', '...kssssssssk...', '...kkkkkkkkkk...', '................'],
} as const satisfies Record<string, readonly string[]>;

export type IconId = keyof typeof ICONS;

export function icon(id: IconId): HTMLCanvasElement {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 16;
  canvas.className = 'xp-icon';
  sprite(canvas.getContext('2d')!, ICONS[id], 0, 0, 1, COLORS);
  return canvas;
}

function cloud(c: Brush, x: number, y: number, size: number): void {
  const puffs = [[0, 0, 5], [7, -3, 7], [15, -1, 6], [22, 1, 4], [-6, 2, 3]] as const;
  for (const [dx, dy, r] of puffs) disc(c, '#cfe3f8', x + dx * size, y + (dy + 1) * size, Math.round(r * size));
  for (const [dx, dy, r] of puffs) disc(c, '#ffffff', x + dx * size, y + dy * size, Math.round(r * size) - 1);
}

/** Colina verde bajo un cielo azul, dibujada a 320x200. */
export function wallpaper(): string {
  const canvas = document.createElement('canvas');
  canvas.width = 320;
  canvas.height = 200;
  const c = canvas.getContext('2d')!;
  const sky = ['#2f6fce', '#3b7dd6', '#4a8cde', '#5b9be5', '#70abeb', '#88bcf1', '#a2cdf5', '#bcdcf8'];
  sky.forEach((color, i) => fill(c, color, 0, i * 17, 320, 18));
  // Tramado entre franjas, como en una paleta reducida.
  for (let i = 1; i < sky.length; i++) for (let x = i % 2; x < 320; x += 2) fill(c, sky[i - 1]!, x, i * 17, 1, 1);
  cloud(c, 46, 34, 1.2);
  cloud(c, 210, 24, 1.5);
  cloud(c, 128, 62, 0.8);
  cloud(c, 274, 72, 0.7);

  const grass = ['#8fce4a', '#7dc03f', '#6bb136', '#5aa12e', '#4a9028', '#3c7f22'];
  for (let x = 0; x < 320; x++) {
    const back = Math.round(126 - Math.sin((x + 60) / 74) * 12);
    fill(c, '#4f8f3a', x, back, 1, 200 - back);
    fill(c, '#66a548', x, back, 1, 3);
    const top = Math.round(138 - Math.sin((x - 20) / 96) * 24);
    for (let y = top; y < 200; y++) {
      const shade = (y - top) / 14 + Math.sin(x / 31) * 0.6 + ((x + y) % 2) * 0.4;
      fill(c, grass[Math.min(Math.max(Math.floor(shade), 0), grass.length - 1)]!, x, y, 1, 1);
    }
  }
  for (let i = 0; i < 90; i++) {
    const [x, y] = [(i * 73) % 320, 150 + ((i * 41) % 48)];
    fill(c, i % 3 ? '#a6dd62' : '#ffe98a', x, y, 1, i % 3 ? 2 : 1);
  }
  return canvas.toDataURL();
}

const POINTER = ['k...........', 'kk..........', 'kwk.........', 'kwwk........', 'kwwwk.......', 'kwwwwk......', 'kwwwwwk.....', 'kwwwwwwk....', 'kwwwwwwwk...', 'kwwwwwwwwk..', 'kwwwwwwwwwk.', 'kwwwwwwkkkkk', 'kwwwkwwk....', 'kwwkkwwk....', 'kwk..kwwk...', 'kk...kwwk...', '......kk....'];

/** Flecha clásica como cursor del sistema, ampliada `scale` veces. */
export function pointerCursor(scale: number): string {
  const canvas = document.createElement('canvas');
  canvas.width = 12 * scale;
  canvas.height = 17 * scale;
  sprite(canvas.getContext('2d')!, POINTER, 0, 0, scale, COLORS);
  return `url(${canvas.toDataURL()}) 0 0, default`;
}
