export interface Item {
  name: string;
  price: number;
  description: string;
  /** Multiplica la velocidad durante `seconds`. */
  boost?: { speed: number; seconds: number };
  /** Solo se consigue en una máquina, no en la tienda. */
  machine?: true;
  /** Se pide prestado y se devuelve; no se compra ni se gasta. */
  loan?: true;
  /** Local de la calle de comidas donde se vende. */
  venue?: 'lucy' | 'subway' | 'chou';
}

export const ITEMS = {
  cafe: { name: 'Café chorreado', price: 600, description: 'Caminas más rápido por 45 s.', boost: { speed: 1.35, seconds: 45 } },
  energizante: { name: 'Energizante', price: 1100, description: 'Mucho más rápido por 30 s.', boost: { speed: 1.75, seconds: 30 } },
  empanada: { name: 'Empanada de queso', price: 900, description: 'Un empujón que dura 90 s.', boost: { speed: 1.2, seconds: 90 } },
  hojas: { name: 'Hojas (x5)', price: 300, description: 'Cinco hojas para la impresora.' },
  calculadora: { name: 'Calculadora', price: 2500, description: 'Muestra los valores exactos en los bancos de circuitos.' },
  panuelos: { name: 'Pañuelos', price: 400, description: 'Para semanas de finales.' },
  refresco: { name: 'Refresco de cola', price: 700, description: 'Más rápido por 30 s.', boost: { speed: 1.3, seconds: 30 }, machine: true },
  te: { name: 'Té frío', price: 800, description: 'Más rápido por 40 s.', boost: { speed: 1.25, seconds: 40 }, machine: true },
  jugo: { name: 'Jugo de naranja', price: 750, description: 'Más rápido por 45 s.', boost: { speed: 1.2, seconds: 45 }, machine: true },
  agua: { name: 'Botella de agua', price: 500, description: 'Un poco más rápido por 60 s.', boost: { speed: 1.15, seconds: 60 }, machine: true },
  galletas: { name: 'Galletas', price: 650, description: 'Un poco más rápido por 75 s.', boost: { speed: 1.15, seconds: 75 }, machine: true },
  capuchino: { name: 'Capuchino', price: 900, description: 'Mucho más rápido por 40 s.', boost: { speed: 1.45, seconds: 40 }, machine: true },
  chocolate: { name: 'Chocolate caliente', price: 850, description: 'Más rápido por 60 s.', boost: { speed: 1.25, seconds: 60 }, machine: true },
  raquetas: { name: 'Raquetas y bolita', price: 0, description: 'Prestadas en la tienda, para la mesa de ping pong de la asocia.', loan: true },
  pinto: { name: 'Gallo pinto', price: 1800, description: 'Con huevo y natilla. Más rápido por 100 s.', boost: { speed: 1.25, seconds: 100 }, venue: 'lucy' },
  casado: { name: 'Casado', price: 2800, description: 'Arroz, frijoles, carne y ensalada. 150 s.', boost: { speed: 1.25, seconds: 150 }, venue: 'lucy' },
  chifrijo: { name: 'Chifrijo', price: 2500, description: 'Antes de que se acabe. 80 s.', boost: { speed: 1.4, seconds: 80 }, venue: 'lucy' },
  teriyaki: { name: 'Pollo teriyaki', price: 3000, description: 'Con arroz y vegetales. 120 s.', boost: { speed: 1.35, seconds: 120 }, venue: 'chou' },
  cantones: { name: 'Arroz cantonés', price: 2600, description: 'Porción para dos. O para uno. 140 s.', boost: { speed: 1.25, seconds: 140 }, venue: 'chou' },
  subpollo: { name: 'Sub de pollo', price: 2990, description: 'El sub del día. 110 s.', boost: { speed: 1.35, seconds: 110 }, venue: 'subway' },
  subveggie: { name: 'Sub vegetariano', price: 2500, description: 'Con todos los vegetales. 120 s.', boost: { speed: 1.3, seconds: 120 }, venue: 'subway' },
} as const satisfies Record<string, Item>;

export type ItemId = keyof typeof ITEMS;
export const ITEM_IDS = Object.keys(ITEMS) as ItemId[];
export const SHOP_ITEM_IDS = ITEM_IDS.filter((id) => !(ITEMS[id] as Item).machine && !(ITEMS[id] as Item).loan && !(ITEMS[id] as Item).venue);
export const menuOf = (venue: NonNullable<Item['venue']>): ItemId[] => ITEM_IDS.filter((id) => (ITEMS[id] as Item).venue === venue);

export const money = (amount: number): string => `₡${amount.toLocaleString('es-CR')}`;
