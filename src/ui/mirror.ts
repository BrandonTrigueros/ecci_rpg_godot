import { CHARACTERS, type CharacterId } from '../game/characters.ts';
import { button, h } from './dom.ts';
import type { Screen } from './screen.ts';

const SIZE = { width: 140, height: 160 };
const FINGER = 9;
const FRAME = 32;
/** Fila de la hoja según hacia dónde mira el reflejo. */
const POSES = { front: 0, left: 1, right: 2, back: 3 } as const;

/** Espejo del baño: refleja al personaje y se puede empañar y limpiar con el dedo. */
export function createMirror(character: CharacterId): Screen {
  const reflection = h('canvas', SIZE);
  const steam = h('canvas', { ...SIZE, className: 'steam' });
  const image = new Image();
  let pose: keyof typeof POSES = 'front';

  const draw = () => {
    const context = reflection.getContext('2d')!;
    const { width, height } = SIZE;
    const wall = context.createLinearGradient(0, 0, width, height);
    wall.addColorStop(0, '#b9d3d8');
    wall.addColorStop(1, '#6f929c');
    context.fillStyle = wall;
    context.fillRect(0, 0, width, height);
    for (let line = 20; line < height; line += 20) {
      context.fillStyle = '#ffffff40';
      context.fillRect(0, line, width, 1);
      context.fillRect(line, 0, 1, height);
    }
    context.imageSmoothingEnabled = false;
    context.save();
    context.translate(width, 0);
    context.scale(-1, 1);
    context.drawImage(image, FRAME, POSES[pose] * FRAME, FRAME, FRAME, -10, 20, 160, 160);
    context.restore();
    context.fillStyle = '#ffffff1c';
    context.beginPath();
    context.moveTo(13, 0);
    context.lineTo(50, 0);
    context.lineTo(0, 87);
    context.lineTo(0, 30);
    context.fill();
  };
  image.onload = draw;
  image.src = CHARACTERS[character].sprite;

  const breathe = () => {
    const context = steam.getContext('2d')!;
    context.globalCompositeOperation = 'source-over';
    context.clearRect(0, 0, SIZE.width, SIZE.height);
    context.fillStyle = '#dfeaedd9';
    context.fillRect(0, 0, SIZE.width, SIZE.height);
  };

  let last: { x: number; y: number } | null = null;
  const point = (event: PointerEvent) => {
    const box = steam.getBoundingClientRect();
    return { x: ((event.clientX - box.left) / box.width) * SIZE.width, y: ((event.clientY - box.top) / box.height) * SIZE.height };
  };
  steam.addEventListener('pointerdown', (event) => {
    steam.setPointerCapture(event.pointerId);
    last = point(event);
  });
  steam.addEventListener('pointermove', (event) => {
    if (!last) return;
    const next = point(event);
    const context = steam.getContext('2d')!;
    context.globalCompositeOperation = 'destination-out';
    context.lineWidth = FINGER;
    context.lineCap = 'round';
    context.beginPath();
    context.moveTo(last.x, last.y);
    context.lineTo(next.x, next.y);
    context.stroke();
    last = next;
  });
  steam.addEventListener('lostpointercapture', () => { last = null; });

  const turn = (next: keyof typeof POSES) => {
    pose = next;
    draw();
  };
  const keydown = ({ code }: KeyboardEvent) => {
    const next = ({ ArrowLeft: 'left', KeyA: 'left', ArrowRight: 'right', KeyD: 'right', ArrowDown: 'front', KeyS: 'front', ArrowUp: 'back', KeyW: 'back' } as const)[code];
    if (next) turn(next);
  };
  window.addEventListener('keydown', keydown);

  return {
    title: 'Espejo',
    content: h('div', { className: 'station' },
      h('div', { className: 'mirror' }, reflection, steam),
      h('div', { className: 'row' }, button('Empañar', breathe), button('De frente', () => turn('front')), button('Izquierda', () => turn('left')), button('Derecha', () => turn('right'))),
      h('p', {}, 'Empaña el espejo y dibuja con el dedo. Las flechas te giran.'),
    ),
    dispose: () => window.removeEventListener('keydown', keydown),
  };
}
