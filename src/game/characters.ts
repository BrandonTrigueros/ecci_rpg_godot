/** Hoja de cuatro filas (abajo, izquierda, derecha y arriba) con fotogramas cuadrados. */
export interface Sheet {
  frame: number;
  columns: number;
  idle: number;
  walk: readonly number[];
  /** Si está, el retrato usa `walk` al hablar: píxeles que baja la cabeza en cada columna, en ciclo. */
  headDrop?: readonly number[];
}

/** `mouth` es la boca en el fotograma de frente: [x, y, ancho] en píxeles de la hoja. */
interface Character {
  name: string;
  sprite: string;
  mouth: readonly [x: number, y: number, width: number];
  /** Solo si no es la hoja habitual de 96x128. */
  sheet?: Sheet;
}

const COMMON_SHEET: Sheet = { frame: 32, columns: 3, idle: 1, walk: [0, 1, 2, 1] };

/** Personajes jugables; todas las hojas son de 96x128 con el mismo orden de filas. */
export const CHARACTERS = {
  player: { name: 'Jose', sprite: '/sprites/player.png', mouth: [15, 13, 2] },
  marquito: { name: 'Marquito', sprite: '/sprites/npc_marquito.png', mouth: [15, 13, 2] },
  red: { name: 'Dav', sprite: '/sprites/npc_red.png', mouth: [14, 13, 4] },
  purple: { name: 'BT', sprite: '/sprites/npc_purple.png', mouth: [15, 13, 2] },
} as const satisfies Record<string, Character>;

export type CharacterId = keyof typeof CHARACTERS;
export const CHARACTER_IDS = Object.keys(CHARACTERS) as CharacterId[];

/** Todos los que pueden aparecer en el mapa: los amigos que no se están jugando y el personal. */
export const PEOPLE = {
  ...CHARACTERS,
  vendedora: { name: 'Vendedora', sprite: '/sprites/npc_vendedora.png', mouth: [15, 15, 2] },
  guarda: { name: 'Guarda', sprite: '/sprites/npc_guarda.png', mouth: [15, 14, 2] },
  soporte: { name: 'Soporte TI', sprite: '/sprites/npc_it.png', mouth: [14, 15, 3] },
  lucy: { name: 'Lucy', sprite: '/sprites/npc_lucy.png', mouth: [15, 15, 2] },
  subway: { name: 'Dependiente de Subway', sprite: '/sprites/npc_subway.png', mouth: [14, 15, 3] },
  chou: { name: 'Cocinero de Plaza Chou', sprite: '/sprites/npc_chou.png', mouth: [15, 13, 2] },
  ped1: { name: 'Estudiante de Letras', sprite: '/sprites/ped_1.png', mouth: [14, 13, 4] },
  ped2: { name: 'Estudiante de Artes', sprite: '/sprites/ped_2.png', mouth: [14, 13, 4] },
  ped3: { name: 'Vecino de San Pedro', sprite: '/sprites/ped_3.png', mouth: [15, 13, 2] },
  ped4: { name: 'Asistente de curso', sprite: '/sprites/ped_4.png', mouth: [14, 15, 3] },
  ped5: { name: 'Estudiante de Biología', sprite: '/sprites/ped_5.png', mouth: [15, 15, 2] },
  piedrero: { name: 'Piedrero', sprite: '/sprites/npc_piedrero.png', mouth: [14, 15, 3] },
  rebelde: { name: 'Nuevo ingreso rebelde', sprite: '/sprites/npc_rebelde.png', mouth: [15, 13, 2] },
  profesora: {
    name: 'Profesora', sprite: '/sprites/npc_th.png', mouth: [30, 23, 5],
    sheet: {
      frame: 64, columns: 25, idle: 0, walk: Array.from({ length: 24 }, (_, i) => i + 1),
      headDrop: [0, 1, 1, 1, 2, 2, 2, 1, 1, 1, 0, 0],
    },
  },
} as const satisfies Record<string, Character>;

export type PersonId = keyof typeof PEOPLE;
export const sheetOf = (person: PersonId): Sheet => (PEOPLE[person] as Character).sheet ?? COMMON_SHEET;
export const PERSON_IDS = Object.keys(PEOPLE) as PersonId[];
