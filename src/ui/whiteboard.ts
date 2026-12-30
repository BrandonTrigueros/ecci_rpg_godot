import { button, h } from './dom.ts';
import type { Screen } from './screen.ts';

const SIZE = { width: 1216, height: 298 };
const COLORS = { Negro: '#1d2733', Azul: '#2456c4', Rojo: '#c9302c', Verde: '#1f8a4c' };
const UNDO_LIMIT = 20;

/** Pizarra para dibujar y escribir; al salir entrega el resultado si hubo cambios. */
export function createWhiteboard(current: string | undefined, onSave: (dataUrl: string) => void): Screen {
  const canvas = h('canvas', { ...SIZE, className: 'whiteboard' });
  const context = canvas.getContext('2d', { willReadFrequently: true })!;
  context.lineCap = context.lineJoin = 'round';
  if (current) {
    const image = new Image();
    image.onload = () => context.drawImage(image, 0, 0);
    image.src = current;
  }

  const undone: ImageData[] = [];
  let changed = false;
  let color = COLORS.Negro;
  let tool: 'pen' | 'eraser' | 'text' = 'pen';
  const remember = () => {
    changed = true;
    undone.push(context.getImageData(0, 0, SIZE.width, SIZE.height));
    if (undone.length > UNDO_LIMIT) undone.shift();
  };

  const size = h('input', { type: 'range', min: '3', max: '30', value: '7', ariaLabel: 'Grosor' });
  const text = h('input', { type: 'text', placeholder: 'Texto: escribe y haz clic en la pizarra', maxLength: 80 });
  text.addEventListener('focus', () => choose('text'));

  const colors = Object.entries(COLORS).map(([name, value]) => {
    const entry = button(name, () => {
      color = value;
      choose(tool === 'eraser' ? 'pen' : tool);
    });
    entry.style.borderBottom = `5px solid ${value}`;
    return { entry, value };
  });
  const eraser = button('Borrador', () => choose('eraser'));
  const choose = (next: typeof tool) => {
    tool = next;
    for (const { entry, value } of colors) entry.setAttribute('aria-pressed', String(tool !== 'eraser' && value === color));
    eraser.setAttribute('aria-pressed', String(tool === 'eraser'));
  };
  choose('pen');

  let last: { x: number; y: number } | null = null;
  const point = (event: PointerEvent) => {
    const box = canvas.getBoundingClientRect();
    return { x: ((event.clientX - box.left) / box.width) * SIZE.width, y: ((event.clientY - box.top) / box.height) * SIZE.height };
  };
  const stroke = (to: { x: number; y: number }) => {
    context.globalCompositeOperation = tool === 'eraser' ? 'destination-out' : 'source-over';
    context.strokeStyle = color;
    context.lineWidth = Number(size.value) * (tool === 'eraser' ? 4 : 1);
    context.beginPath();
    context.moveTo(last!.x, last!.y);
    context.lineTo(to.x, to.y);
    context.stroke();
    last = to;
  };
  canvas.addEventListener('pointerdown', (event) => {
    const start = point(event);
    if (tool === 'text') {
      if (!text.value) return;
      remember();
      context.globalCompositeOperation = 'source-over';
      context.fillStyle = color;
      context.font = `bold ${20 + Number(size.value) * 3}px "Segoe Print", "Comic Sans MS", cursive`;
      context.textBaseline = 'middle';
      context.fillText(text.value, start.x, start.y);
      return;
    }
    remember();
    canvas.setPointerCapture(event.pointerId);
    last = start;
    stroke(start);
  });
  canvas.addEventListener('pointermove', (event) => { if (last) stroke(point(event)); });
  canvas.addEventListener('lostpointercapture', () => { last = null; });

  const undo = () => {
    const previous = undone.pop();
    if (previous) context.putImageData(previous, 0, 0);
  };
  const clear = () => {
    remember();
    context.clearRect(0, 0, SIZE.width, SIZE.height);
  };

  return {
    title: 'Pizarra',
    content: h('div', { className: 'station wide' },
      h('div', { className: 'row' }, ...colors.map(({ entry }) => entry), eraser, size, button('Deshacer', undo), button('Borrar todo', clear)),
      canvas, text,
      h('p', {}, 'Al salir, lo que escribas queda en la pizarra del aula.'),
    ),
    dispose: () => { if (changed) onSave(canvas.toDataURL('image/png')); },
  };
}
