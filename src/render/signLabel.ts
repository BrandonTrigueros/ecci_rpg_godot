import type { SignId } from '../world/types.ts';
import { type Brush, fill } from '../ui/pixel/art.ts';

const BLUE = '#1f5468';
const RED = '#8a4346';
const TEXT = '#fff0b8';
const ADVANCE = 6;
const HEIGHT = 17;

/** Letreros que se escriben; los demás son dibujos. */
export const LABELS: Partial<Record<SignId, { text: string; color?: string }>> = {
  '101': { text: '101' }, '102': { text: '102' }, '103': { text: '103' }, '104': { text: '104' }, '105': { text: '105' }, '106': { text: '106' }, '107': { text: '107' },
  aula: { text: 'AULA', color: RED }, baths: { text: 'BAÑOS' }, locks: { text: 'LOCKERS' }, library: { text: 'BIBLIOTECA' }, study: { text: 'ESTUDIO' },
  tears: { text: 'LLOROS' }, up: { text: 'P2 ↑' }, down: { text: 'P1 ↓' }, exit: { text: 'SALIDA' },
};

/** Letras de 5x7: dos cifras hexadecimales por fila. */
export const GLYPHS: Readonly<Record<string, string>> = {
  A: '0e11111f111111', B: '1e11111e11111e', C: '0e11101010110e', D: '1e11111111111e', E: '1f10101e10101f', F: '1f10101e101010', G: '0e11101711110e',
  H: '1111111f111111', I: '0e04040404040e', J: '0702020202120c', K: '11121418141211', L: '1010101010101f', M: '111b1515111111', N: '11191513111111',
  Ñ: '0e001119151311', O: '0e11111111110e', P: '1e11111e101010', Q: '0e11111115120d', R: '1e11111e141211', S: '0f10100e01011e', T: '1f040404040404',
  U: '1111111111110e', V: '11111111110a04', W: '1111111515150a', X: '11110a040a1111', Y: '11110a04040404', Z: '1f01020408101f',
  0: '0e11131519110e', 1: '040c040404040e', 2: '0e11010204081f', 3: '1f02040201110e', 4: '02060a121f0202', 5: '1f101e0101110e', 6: '0608101e11110e',
  7: '1f010204080808', 8: '0e11110e11110e', 9: '0e11110f01020c', '.': '00000000000c0c', ',': '000000000c0408', ':': '000c0c000c0c00', '-': '0000001f000000',
  '+': '0004041f040400', '/': '00010204081000', '!': '04040404000004', '?': '0e110102040004', '¡': '04000004040404', '¿': '0400040810110e',
  '&': '0c12140815120d', '#': '0a0a1f0a1f0a0a', '(': '02040808080402', ')': '08040202020408', "'": '04040800000000', '"': '0a0a0a00000000', '↑': '040e1504040404', '↓': '04040404150e04',
};

const plain = (value: string): string =>
  [...value.normalize('NFC').toUpperCase()].map((char) => (char === 'Ñ' ? char : char.normalize('NFD')[0]!)).join('');

export function drawLabel(value: string, color = BLUE): HTMLCanvasElement {
  const chars = [...plain(value)];
  const canvas = document.createElement('canvas');
  canvas.width = Math.max(32, chars.length * ADVANCE + 11);
  canvas.height = HEIGHT;
  const c: Brush = canvas.getContext('2d')!;
  const { width } = canvas;
  fill(c, '#14283a', 0, 0, width, HEIGHT);
  fill(c, color, 1, 1, width - 2, HEIGHT - 3);
  fill(c, '#ffffff66', 1, 1, width - 2, 1);
  fill(c, '#f0a848', 1, 1, 3, HEIGHT - 3);
  const left = 4 + Math.round((width - 5 - (chars.length * ADVANCE - 1)) / 2);
  chars.forEach((char, i) => {
    const rows = GLYPHS[char]?.match(/../g) ?? [];
    rows.forEach((row, y) => {
      for (let x = 0; x < 5; x++) if (parseInt(row, 16) & (16 >> x)) fill(c, TEXT, left + i * ADVANCE + x, 5 + y, 1, 1);
    });
  });
  return canvas;
}
