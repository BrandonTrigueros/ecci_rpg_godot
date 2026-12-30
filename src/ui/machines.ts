import { ITEMS, type Item, type ItemId, money } from '../game/items.ts';
import type { Progress } from '../game/progress.ts';
import { drawItem } from './itemIcon.ts';
import { type Brush, centered, CHAR, disc, fill, panel, text } from './pixel/art.ts';
import { HEIGHT, type PixelStage, pixelScreen as screen, WIDTH } from './pixel/stage.ts';
import type { Screen } from './screen.ts';

type UseItem = (id: ItemId) => string;

function room(c: Brush, wall: string, line: string): void {
  fill(c, wall, 0, 0, WIDTH, HEIGHT);
  for (let y = 12; y < 190; y += 24) fill(c, line, 0, y, WIDTH, 1);
  fill(c, '#3b3f4a', 0, 190, WIDTH, HEIGHT - 190);
  fill(c, '#565c69', 0, 190, WIDTH, 2);
}

/** Trazo grueso de puntas redondas con contorno. */
function limb(c: Brush, color: string, [x0, y0]: readonly [number, number], [x1, y1]: readonly [number, number], radius: number): void {
  const steps = Math.ceil(Math.hypot(x1 - x0, y1 - y0));
  for (const [tone, r] of [['#0d1119', radius + 1], [color, radius]] as const) {
    for (let i = 0; i <= steps; i++) disc(c, tone, Math.round(x0 + ((x1 - x0) * i) / steps), Math.round(y0 + ((y1 - y0) * i) / steps), r);
  }
}

/** El producto en la mano, visto desde los ojos del personaje. */
function drawHolding(stage: PixelStage, id: ItemId, onUse: () => void, onKeep: () => void): void {
  const { c } = stage;
  const { name, description }: Item = ITEMS[id];
  stage.cover();
  panel(c, 72, 24, 240, 34, '#141d2a');
  centered(c, name, 192, 30, '#ffdf9a');
  centered(c, description.slice(0, 29), 192, 43, '#c3cedb');
  // La mano se dibuja a un tercio para que sus píxeles se parezcan a los del producto.
  c.save();
  c.scale(3, 3);
  limb(c, '#e8b48a', [75, 60], [73, 46], 7);
  limb(c, '#3a5f96', [76, 78], [75, 65], 9);
  fill(c, '#2c4a78', 67, 57, 17, 2);
  for (let i = 0; i < 4; i++) limb(c, '#d99e74', [70, 33 + i * 4], [52, 33 + i * 4], 2);
  limb(c, '#e8b48a', [73, 47], [73, 38], 6);
  c.restore();
  drawItem(c, id, 157, 74, 7);
  c.save();
  c.scale(3, 3);
  limb(c, '#f3c49c', [75, 47], [66, 38], 2);
  fill(c, '#ffe3cc', 65, 37, 2, 2);
  c.restore();
  stage.button('CONSUMIR', 40, 160, 90, 20, onUse);
  stage.button('GUARDAR', 254, 160, 90, 20, onKeep, '#3d5f96');
}

const SHELF: readonly ItemId[] = ['refresco', 'energizante', 'te', 'jugo', 'agua', 'galletas'];
const FALL_SECONDS = 0.9;

/** Expendedora: se elige en la vitrina, se paga y se recoge de la bandeja. */
export function createVending(progress: Progress, use: UseItem): Screen {
  let selected: ItemId | null = null;
  let falling: { id: ItemId; time: number } | null = null;
  let tray: ItemId | null = null;
  let holding: ItemId | null = null;
  let display = 'ELIGE';
  let message = 'Señala la bebida que quieras en la vitrina.';

  const pay = () => {
    if (falling || tray) {
      message = 'Primero recoge lo que está en la bandeja.';
    } else if (!selected) {
      message = 'Todavía no has elegido nada.';
    } else if (progress.buy(selected)) {
      falling = { id: selected, time: 0 };
      display = 'GRACIAS';
      message = 'Clonc...';
    } else {
      display = 'SALDO';
      message = 'No me alcanza.';
    }
  };

  return screen('Máquina de bebidas', (stage, dt) => {
    const { c } = stage;
    room(c, '#4a6078', '#435770');
    panel(c, 40, 2, 304, 192, '#b5322f');
    fill(c, '#d9534b', 42, 4, 300, 14);
    centered(c, 'Bebidas frías', 140, 7, '#fff3d6');

    panel(c, 50, 22, 188, 124, '#12202e', true);
    fill(c, '#274a63', 52, 24, 184, 120);
    SHELF.forEach((id, i) => {
      const [x, y] = [56 + (i % 3) * 60, 27 + Math.floor(i / 3) * 60];
      const { hover } = stage.hotspot(ITEMS[id].name, x, y, 56, 56, () => {
        selected = id;
        display = money(ITEMS[id].price);
        message = `${ITEMS[id].name}: ${ITEMS[id].description}`;
      });
      if (selected === id || hover) fill(c, selected === id ? '#4f86a8' : '#376482', x, y, 56, 56);
      drawItem(c, id, x + 13, y + 3, 3);
      const drop = falling?.id === id ? Math.min(falling.time * 60, 8) : 0;
      for (let k = 0; k < 4; k++) fill(c, '#c7ccd2', x + 12 + k * 9, y + 35 + drop / 4, 5, 1);
      fill(c, '#c7ccd2', x, y + 38, 56, 3);
      fill(c, '#f3ead2', x + 2, y + 43, 52, 11);
      text(c, `${'AB'[Math.floor(i / 3)]}${(i % 3) + 1}`, x + 4, y + 44, '#8a2f26');
      const price = String(ITEMS[id].price);
      text(c, price, x + 54 - price.length * CHAR, y + 44, '#2a2f3a');
    });
    fill(c, '#ffffff14', 196, 24, 12, 120);
    fill(c, '#ffffff14', 212, 24, 4, 120);

    panel(c, 246, 22, 90, 124, '#3b4350');
    panel(c, 251, 27, 80, 18, '#1c2b1a', true);
    centered(c, display, 291, 32, '#8dff9b');
    text(c, 'SALDO', 254, 54, '#c3cedb');
    text(c, money(progress.state.money), 254, 65);
    fill(c, '#0d1119', 286, 82, 10, 20);
    fill(c, '#c9a227', 283, 80, 16, 24);
    fill(c, '#0d1119', 290, 84, 2, 16);
    stage.primary = 'PAGAR';
    stage.button('PAGAR', 253, 116, 76, 22, pay);

    panel(c, 70, 152, 148, 36, '#20262f', true);
    fill(c, '#0d1119', 74, 156, 140, 28);
    if (falling) {
      falling.time += dt;
      const progressed = falling.time / FALL_SECONDS;
      drawItem(c, falling.id, 129, Math.round(20 + Math.min(progressed, 1) ** 2 * 137), 3);
      fill(c, '#20262f', 70, 146, 148, 6);
      if (progressed >= 1) {
        tray = falling.id;
        falling = null;
        display = 'RECOGE';
        message = 'Ya cayó. Recógelo de la bandeja.';
      }
    }
    if (tray) {
      const id = tray;
      stage.primary = 'Recoger';
      const { hover } = stage.hotspot('Recoger', 74, 154, 140, 32, () => {
        tray = null;
        holding = id;
      });
      if (hover) fill(c, '#2a3646', 74, 156, 140, 28);
      drawItem(c, id, 129, 155, 3);
    }

    panel(c, 4, 196, WIDTH - 8, 18, '#141d2a');
    text(c, message.slice(0, 46), 9, 201);
    if (holding) {
      const id = holding;
      const done = (result: string) => () => {
        holding = null;
        selected = null;
        display = 'ELIGE';
        message = result;
      };
      drawHolding(stage, id, () => done(use(id))(), done('Guardado en la mochila (I).'));
    }
  });
}

const DRINKS = [
  { id: 'cafe', name: 'Café', color: '#4a2715' },
  { id: 'capuchino', name: 'Capuchino', color: '#b98552' },
  { id: 'chocolate', name: 'Chocolate', color: '#5b2f22' },
] as const satisfies readonly { id: ItemId; name: string; color: string }[];
const POUR_SECONDS = 2.4;

/** Cafetera: se pulsa un botón, cae el vaso, se llena y se toma. */
export function createCoffeeMachine(progress: Progress, use: UseItem): Screen {
  let order: { drink: (typeof DRINKS)[number]; time: number } | null = null;
  let holding: ItemId | null = null;
  let message = 'Elige una bebida caliente.';
  let time = 0;

  const choose = (drink: (typeof DRINKS)[number]) => {
    if (order) {
      message = 'Espera: hay un vaso en la máquina.';
      return;
    }
    if (!progress.buy(drink.id)) {
      message = 'No me alcanza.';
      return;
    }
    order = { drink, time: 0 };
    message = `Preparando: ${drink.name}...`;
  };

  return screen('Máquina de café', (stage, dt) => {
    const { c } = stage;
    time += dt;
    room(c, '#6b5a4c', '#5f4f43');
    panel(c, 60, 4, 264, 190, '#4a3a34');
    fill(c, '#6d564b', 62, 6, 260, 16);
    centered(c, 'Café de la ECCI', 192, 11, '#ffe0b0');

    panel(c, 70, 30, 118, 156, '#241c1a', true);
    panel(c, 96, 32, 66, 22, '#8a94a1');
    fill(c, '#5d6672', 124, 54, 10, 8);
    panel(c, 82, 164, 94, 18, '#5d6672');
    for (let x = 88; x < 170; x += 8) fill(c, '#20262f', x, 168, 4, 9);

    if (order) {
      order.time += dt;
      const fall = Math.min(order.time / 0.4, 1);
      const level = Math.min(Math.max((order.time - 0.6) / POUR_SECONDS, 0), 1);
      const top = Math.round(70 + fall * fall * 44);
      const ready = level === 1;
      if (level > 0 && !ready) fill(c, order.drink.color, 127, 62, 4, 98 - level * 34);
      const { hover } = ready
        ? stage.hotspot('Tomar el vaso', 100, top - 4, 58, 56, () => {
            holding = order!.drink.id;
            order = null;
          })
        : { hover: false };
      fill(c, '#0d1119', 103, top, 52, 50);
      fill(c, hover ? '#ffffff' : '#f3ead2', 105, top, 48, 48);
      fill(c, '#d9cba6', 145, top, 8, 48);
      fill(c, '#b5322f', 105, top + 18, 48, 12);
      const depth = Math.round(level * 8);
      fill(c, '#0d1119', 105, top, 48, 9);
      fill(c, order.drink.color, 106, top + 9 - depth, 46, depth);
      if (ready) {
        stage.primary = 'Tomar el vaso';
        message = 'Listo. Toma el vaso, que quema.';
        for (let i = 0; i < 3; i++) {
          const rise = (time * 12 + i * 8) % 24;
          fill(c, `rgba(255, 255, 255, ${0.5 - rise / 50})`, 116 + i * 12 + Math.sin(time * 3 + i) * 2, top - 6 - rise, 3, 5);
        }
      }
    }

    panel(c, 198, 30, 116, 156, '#33292a');
    DRINKS.forEach((drink, i) => {
      const y = 36 + i * 34;
      const { hover, held } = stage.hotspot(drink.name, 203, y, 106, 30, () => choose(drink));
      panel(c, 203, y, 106, 30, hover ? '#7a5e4d' : '#5f493d', held || order?.drink === drink);
      disc(c, '#0d1119', 216, y + 15, 9);
      disc(c, drink.color, 216, y + 15, 7);
      text(c, drink.name, 229, y + 5);
      text(c, money(ITEMS[drink.id].price), 229, y + 17, '#ffdf9a');
    });
    text(c, 'SALDO', 206, 146, '#c3cedb');
    text(c, money(progress.state.money), 206, 158);

    panel(c, 4, 196, WIDTH - 8, 18, '#141d2a');
    text(c, message.slice(0, 46), 9, 201);
    if (holding) {
      const id = holding;
      const done = (result: string) => {
        holding = null;
        message = result;
      };
      drawHolding(stage, id, () => done(use(id)), () => done('Guardado en la mochila (I).'));
    }
  });
}

/** Dispensador: se pone un vaso y se mantiene pulsada una de las dos llaves. */
export function createWaterCooler(drink: (level: number) => void): Screen {
  let cup: { level: number; hot: number } | null = null;
  let message = 'Toma un vaso de la torre de la derecha.';
  let time = 0;

  const swallow = () => {
    if (!cup || cup.level < 0.15) {
      message = 'El vaso está casi vacío.';
      return;
    }
    const heat = cup.hot / cup.level;
    drink(Math.min(cup.level, 1));
    message = heat > 0.7 ? '¡Quema! Debí mezclarla con fría.' : heat > 0.25 ? 'Tibia. Perfecta para la garganta.' : 'Agua fría. Justo lo que necesitaba.';
    cup = null;
  };

  return screen('Dispensador de agua', (stage, dt) => {
    const { c } = stage;
    time += dt;
    room(c, '#5f8296', '#557689');

    // Botellón con burbujas al servir.
    fill(c, '#0d1119', 118, 0, 104, 62);
    fill(c, '#8fd0ec', 120, 0, 100, 60);
    fill(c, '#b9e6f7', 126, 0, 8, 56);
    fill(c, '#6fb6d8', 206, 0, 12, 60);
    panel(c, 104, 60, 132, 134, '#e6ecef');
    fill(c, '#c3ccd2', 220, 62, 14, 130);
    panel(c, 114, 82, 112, 98, '#2b3440', true);
    panel(c, 122, 168, 96, 10, '#5d6672');

    let pouring = false;
    for (const [label, x, color, stream] of [['Fría', 134, '#3d7fd0', '#a8dcf5'], ['Caliente', 186, '#cf4238', '#dff0f7']] as const) {
      const { held, hover } = stage.hotspot(`Llave ${label.toLowerCase()}`, x - 12, 66, 36, 36, () => {
        if (!cup) message = 'Sin vaso se moja el piso.';
      });
      panel(c, x, 84, 12, 14, '#8a94a1');
      panel(c, x - 6, held ? 78 : 72, 24, 14, color);
      if (hover) fill(c, '#ffffff33', x - 5, (held ? 78 : 72) + 1, 22, 12);
      if (!held || !cup) continue;
      pouring = true;
      fill(c, stream, x + 4 + Math.round(Math.sin(time * 30)), 98, 4, 66 - Math.min(cup.level, 1) * 34);
      cup.level += dt * 0.42;
      if (label === 'Caliente') cup.hot += dt * 0.42;
      if (cup.level > 1.12) {
        cup.level = 1;
        cup.hot = Math.min(cup.hot, 1);
        message = '¡Se desbordó! Suelta la llave.';
      } else if (cup.level < 1) message = 'Glu, glu, glu...';
    }
    if (pouring) for (let i = 0; i < 4; i++) disc(c, '#d8f2fc', 146 + i * 17, 54 - ((time * 40 + i * 13) % 50), 2);

    if (cup) {
      stage.primary = 'Beber';
      const { hover } = stage.hotspot('Beber', 138, 126, 64, 42, swallow);
      const depth = Math.round(Math.min(cup.level, 1) * 34);
      fill(c, '#0d1119', 141, 128, 58, 40);
      fill(c, hover ? '#ffffff' : '#edf3f5', 143, 128, 54, 38);
      fill(c, cup.hot / Math.max(cup.level, 0.01) > 0.6 ? '#cfe3ea' : '#7cc7ea', 146, 164 - depth, 48, depth);
      fill(c, '#ffffffb3', 146, 164 - depth, 48, depth > 0 ? 2 : 0);
      if (!pouring && cup.level === 0) message = 'Mantén pulsada una llave para servir.';
      else if (!pouring && cup.level > 0) message = 'Pulsa el vaso para beber, o sigue llenando.';
    }

    const { hover } = stage.hotspot('Tomar un vaso', 262, 62, 44, 114, () => {
      if (cup) message = 'Ya tengo un vaso.';
      else cup = { level: 0, hot: 0 };
    });
    panel(c, 258, 54, 52, 8, '#8a94a1');
    for (let i = 0; i < 11; i++) {
      fill(c, '#0d1119', 266, 62 + i * 9, 36, 10);
      fill(c, hover ? '#ffffff' : '#edf3f5', 267, 62 + i * 9, 34, 8);
      fill(c, '#7cc7ea', 267, 67 + i * 9, 34, 1);
    }
    centered(c, 'VASOS', 284, 170, '#eaf4f8');
    centered(c, 'Fría', 58, 86, '#a8d4ff');
    centered(c, 'Caliente', 58, 100, '#ffb3a6');

    panel(c, 4, 196, WIDTH - 8, 18, '#141d2a');
    text(c, message.slice(0, 46), 9, 201);
  });
}
