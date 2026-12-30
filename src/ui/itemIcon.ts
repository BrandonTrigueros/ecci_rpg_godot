import type { ItemId } from '../game/items.ts';
import { type Brush, sprite } from './pixel/art.ts';

/** 10x10; los colores salen de PALETTE. */
const ICONS: Record<ItemId, readonly string[]> = {
  refresco: ['...kkkk...', '..kssssk..', '..krrrrk..', '..krwwrk..', '..kwwrrk..', '..krrwwk..', '..krwwrk..', '..krrrrk..', '..kssssk..', '...kkkk...'],
  te: ['....kk....', '...kyyk...', '....kk....', '...kook...', '..koooik..', '..kyyyyk..', '..kygyyk..', '..kyyyyk..', '..kooook..', '..kkkkkk..'],
  jugo: ['.....kk...', '....kwk...', '..kkkkkkk.', '..kwwwwwk.', '..kooooyk.', '..koyyook.', '..koyyook.', '..koogook.', '..kwwwwwk.', '..kkkkkkk.'],
  agua: ['....kk....', '...knnk...', '....kk....', '...kcck...', '..kcwcck..', '..kwwwwk..', '..knnnnk..', '..kwwwwk..', '..kcccck..', '..kkkkkk..'],
  galletas: ['.kkkkkkkk.', 'krwrwrwrwk', 'krrrrrrrrk', 'krrkkkkrrk', 'krkooookrk', 'krkobookrk', 'krkoobokrk', 'krrkkkkrrk', 'krwrwrwrwk', '.kkkkkkkk.'],
  capuchino: ['...s.s....', '..s.s.....', '.kkkkkk...', '.kwwwwkkk.', '.kowwok.k.', '.krrrrk.k.', '.krrrrkkk.', '.krrrrk...', '..kkkk....', '.ssssssss.'],
  chocolate: ['...s.s....', '..s.s.....', '.kkkkkk...', '.kbwbwkkk.', '.kbbbbk.k.', '.kyyyyk.k.', '.kyyyykkk.', '.kyyyyk...', '..kkkk....', '.ssssssss.'],
  cafe: ['...s.s....', '..s.s.....', '.kkkkkk...', '.kbbbbkkk.', '.kwwwwk.k.', '.kwwwwk.k.', '.kwwwwkkk.', '.kwwwwk...', '..kkkk....', '.ssssssss.'],
  energizante: ['...kkkk...', '..kssssk..', '..kccgck..', '..kcggck..', '..kgggck..', '..kccggk..', '..kcggck..', '..kcgcck..', '..kssssk..', '...kkkk...'],
  empanada: ['..........', '...kkkk...', '..kooook..', '.kooyyook.', 'kooyooyook', 'kooooooook', 'kobobobook', '.kkkkkkkk.', '..........', '..........'],
  hojas: ['..kkkkkk..', '..kwwwwkk.', '.kkwwwwwk.', '.kwkssswk.', '.kwkwwwwk.', '.kwkssswk.', '.kwkwwwwk.', '.kwkkkkkk.', '.kwwwwwk..', '.kkkkkkk..'],
  calculadora: ['.kkkkkkkk.', '.knnnnnnk.', '.knggggnk.', '.knggggnk.', '.knnnnnnk.', '.knwnwnrk.', '.knnnnnnk.', '.knwnwnok.', '.knnnnnnk.', '.kkkkkkkk.'],
  panuelos: ['....ww....', '...wwww...', '..wwwwww..', '.kkwwwwkk.', '.kcccccck.', '.kcwccwck.', '.kccwwcck.', '.kcccccck.', '.kkkkkkkk.', '..........'],
  raquetas: ['...kkkk...', '..krrrrk..', '.krrrrrrk.', '.krrrrrrk.', '.krrrrrrk.', '..krrrrk..', '...kkkk.kk', '...kbbkkwk', '...kbbk.kk', '...kkkk...'],
  pinto: ['..........', '..........', '..kkkkkk..', '.kbwbkwwk.', 'kbkbwbwywk', 'kwbkbbwwwk', 'kkkkkkkkkk', 'kwwwwwwwwk', '.kwwwwwwk.', '..kkkkkk..'],
  casado: ['..........', '..kkkkkk..', '.kwwwkkkk.', 'kwwwwkkkkk', 'kwwwwkkkkk', 'kgggobbbbk', 'kggrobbbbk', '.kggobbbk.', '..kkkkkk..', '..........'],
  chifrijo: ['..........', '.o..kk..o.', '.ookrrkoo.', '..kgrrgk..', '.kobobobk.', 'kkkkkkkkkk', 'krrrrrrrrk', '.krrrrrrk.', '..krrrrk..', '...kkkk...'],
  teriyaki: ['.......b..', '......b.b.', '.....b.b..', '..kkkkkk..', '.kbobbobk.', 'kbbobgbbwk', 'kkkkkkkkkk', 'krrrrrrrrk', '.krwwwwrk.', '..kkkkkk..'],
  cantones: ['..........', '...kkkk...', '..kyoyok..', '.kyoygyok.', '.koyryoyk.', 'kkkkkkkkkk', 'kwwwrrwwwk', '.kwwrrwwk.', '.kwwwwwwk.', '..kkkkkk..'],
  subpollo: ['..........', '..kkkkkk..', '.kooooook.', 'kooyooyook', 'kggggggggk', 'krwwrwwrrk', 'kyyyyyyyyk', 'kooooooook', '.kkkkkkkk.', '..........'],
  subveggie: ['..........', '..kkkkkk..', '.kbbbbbbk.', 'kbbobbobbk', 'kggggggggk', 'krrgrrgrrk', 'kggggggggk', 'kbbbbbbbbk', '.kkkkkkkk.', '..........'],
};

export const drawItem = (c: Brush, id: ItemId, x: number, y: number, scale: number): void => sprite(c, ICONS[id], x, y, scale);

export function itemIcon(id: ItemId): HTMLCanvasElement {
  const canvas = document.createElement('canvas');
  canvas.className = 'item-icon';
  canvas.width = canvas.height = 10;
  drawItem(canvas.getContext('2d')!, id, 0, 0, 1);
  return canvas;
}
