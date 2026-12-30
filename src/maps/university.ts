import type { BuildingDef, FloorDef } from '../world/types.ts';
import campus from './campus.json' with { type: 'json' };
import chou from './chou.json' with { type: 'json' };
import first from './first.json' with { type: 'json' };
import food from './food.json' with { type: 'json' };
import lucy from './lucy.json' with { type: 'json' };
import second from './second.json' with { type: 'json' };
import subway from './subway.json' with { type: 'json' };

/** Cada piso es un JSON con el nombre de su clave; el editor (F2) los reescribe al guardar. */
export const university: BuildingDef = {
  floors: { first, second, campus, food, lucy, subway, chou } as unknown as Record<string, FloorDef>,
  spawn: { floor: 'first', room: 'hall', at: [4, 3.6], facing: 'up' },
};
