export type Brush = CanvasRenderingContext2D;

export const PALETTE: Readonly<Record<string, string>> = {
  k: '#1d2230', w: '#f6f1e2', r: '#d8483e', o: '#e9a24a', y: '#ffd866', b: '#7a4a2c', g: '#59b36a', c: '#54c4d8', n: '#33507a', s: '#a9b4c2',
};

export function fill(c: Brush, color: string, x: number, y: number, w: number, h: number): void {
  c.fillStyle = color;
  c.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h));
}

/** Caja con borde oscuro y bisel de un píxel; hundida si `pressed`. */
export function panel(c: Brush, x: number, y: number, w: number, h: number, face: string, pressed = false): void {
  fill(c, '#0d1119', x, y, w, h);
  fill(c, face, x + 1, y + 1, w - 2, h - 2);
  const [light, dark] = pressed ? ['#00000059', '#ffffff40'] : ['#ffffff4d', '#0000004d'];
  fill(c, light, x + 1, y + 1, w - 2, 1);
  fill(c, light, x + 1, y + 1, 1, h - 2);
  fill(c, dark, x + 1, y + h - 2, w - 2, 1);
  fill(c, dark, x + w - 2, y + 1, 1, h - 2);
}

/** Círculo relleno por filas, sin suavizado. */
export function disc(c: Brush, color: string, x: number, y: number, radius: number): void {
  for (let dy = -radius; dy <= radius; dy++) {
    const half = Math.round(Math.sqrt(radius * radius - dy * dy));
    fill(c, color, x - half, y + dy, half * 2 + 1, 1);
  }
}

/** Dibujo con un carácter por píxel; los que no están en la paleta son transparentes. */
export function sprite(c: Brush, rows: readonly string[], x: number, y: number, scale = 1, palette = PALETTE): void {
  rows.forEach((row, dy) =>
    [...row].forEach((pixel, dx) => {
      const color = palette[pixel];
      if (color) fill(c, color, x + dx * scale, y + dy * scale, scale, scale);
    }),
  );
}

export const CHAR = 8;
export const LINE = 10;
const FONT = '8px "Press Start 2P"';
const GLYPH = { width: 8, height: 12, baseline: 10 };
const glyphs = new Map<string, HTMLCanvasElement>();

export const loadFont = (): Promise<unknown> => document.fonts.load(FONT, 'Aáñ¿Ωτµ₡');

/** Letra sin suavizado: el navegador siempre difumina el texto de un canvas. */
function glyph(char: string, color: string): HTMLCanvasElement {
  const key = color + char;
  const cached = glyphs.get(key);
  if (cached) return cached;
  const canvas = document.createElement('canvas');
  canvas.width = GLYPH.width;
  canvas.height = GLYPH.height;
  const context = canvas.getContext('2d', { willReadFrequently: true })!;
  context.font = FONT;
  context.fillStyle = color;
  // La fuente no trae el colón: una C con dos trazos.
  context.fillText(char === '₡' ? 'C' : char, 0, GLYPH.baseline);
  const image = context.getImageData(0, 0, GLYPH.width, GLYPH.height);
  for (let i = 3; i < image.data.length; i += 4) image.data[i] = image.data[i]! > 110 ? 255 : 0;
  context.putImageData(image, 0, 0);
  if (char === '₡') {
    context.fillRect(3, 1, 1, 10);
    context.fillRect(5, 1, 1, 10);
  }
  if (document.fonts.check(FONT, char)) glyphs.set(key, canvas);
  return canvas;
}

export function text(c: Brush, value: string, x: number, y: number, color = '#f3ead2'): void {
  [...value.replace(/\s/g, ' ')].forEach((char, i) => {
    if (char !== ' ') c.drawImage(glyph(char, color), Math.round(x) + i * CHAR, Math.round(y) - 2);
  });
}

export const centered = (c: Brush, value: string, x: number, y: number, color?: string): void =>
  text(c, value, x - (value.length * CHAR) / 2, y, color);

export function wrap(value: string, columns: number): string[] {
  const lines: string[] = [];
  let line = '';
  for (const word of value.split(/\s+/)) {
    if (line && line.length + 1 + word.length > columns) {
      lines.push(line);
      line = '';
    }
    line = line ? `${line} ${word}` : word;
    for (; line.length > columns; line = line.slice(columns)) lines.push(line.slice(0, columns));
  }
  return line ? [...lines, line] : lines;
}

/** Escribe un párrafo y devuelve la altura donde termina. */
export function paragraph(c: Brush, value: string, x: number, y: number, columns: number, color?: string, maxLines = 99): number {
  const lines = wrap(value, columns).slice(0, maxLines);
  lines.forEach((line, i) => text(c, line, x, y + i * LINE, color));
  return y + lines.length * LINE;
}
