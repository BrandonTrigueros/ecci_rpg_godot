import type { FloorId, ModelId, SignId } from '../world/types.ts';

/** Paleta del editor, por categorías. */
export const CATALOG: Readonly<Record<string, Partial<Record<ModelId, string>>>> = {
  Paredes: {
    wall_1x1: 'Pared', lowWall_1x1: 'Pared baja', sideWall_1x1: 'Pared lateral', door_2x2: 'Puerta', glassWall_2x1: 'Vidrio', partition_1x1: 'División',
    wall_window_2x1: 'Ventana', wall_blinds_2x1: 'Persianas', wall_board_4x1: 'Pizarra', wall_notices_2x1: 'Avisos', wall_poster_2x1: 'Afiche', wall_crest_3x1: 'Escudo',
  },
  Estudio: {
    pc_1x1: 'Computadora', workstation_2x1: 'Estación doble', teacher_2x1: 'Escritorio docente', desk_1x1: 'Pupitre', chair_1x1: 'Silla', bookcase_2x2: 'Librero', studyTable_4x2: 'Mesa de estudio',
  },
  Laboratorio: {
    bench_3x1: 'Banco de circuitos', printer_1x1: 'Impresora', server_1x2: 'Servidor', rack_1x1: 'Rack', robot_1x1: 'Robot', circuit_3x4: 'Circuito de piso',
  },
  Descanso: { sofa_3x1: 'Sillón', tissue_2x1: 'Mesa con pañuelos', carpet_5x4: 'Alfombra', bag_1x1: 'Bulto', puff1_1x1: 'Puff rojo', puff2_1x1: 'Puff azul', puff3_1x1: 'Puff amarillo' },
  Juegos: { retroTv_2x1: 'Tele y consola', foosball_3x2: 'Futbolín', pingpong_4x2: 'Ping pong' },
  Comedor: {
    kitchenSink_2x1: 'Pila', coffeemaker_1x1: 'Coffee maker', microwave_1x1: 'Microondas', diningTable1_2x2: 'Mesa turquesa', diningTable2_2x2: 'Mesa naranja',
  },
  Obra: { barrier_3x1: 'Barrera', cone_1x1: 'Cono', bricks_2x1: 'Ladrillos' },
  Pasillo: {
    plant1_1x1: 'Planta 1', plant2_1x1: 'Planta 2', plant3_1x1: 'Planta 3', plant4_1x1: 'Planta 4', plant5_1x1: 'Planta 5',
    bin_1x1: 'Basurero', cooler_1x1: 'Agua', lockers_1x1: 'Locker', mat_4x2: 'Tapete',
  },
  Tienda: { shop_5x2: 'Estante', counter_5x1: 'Mostrador', soda_1x2: 'Expendedora', coffee_1x2: 'Café', lostShelf_2x1: 'Objetos perdidos' },
  Baño: { wc_1x1: 'Inodoro', sink_1x1: 'Lavamanos' },
  Calle: {
    tree_2x2: 'Árbol', banana_2x2: 'Banano', hedge_4x1: 'Seto', cactusBed_6x2: 'Jardinera', streetlight_1x1: 'Farola', railing_4x1: 'Baranda', busStop_5x2: 'Parada de bus',
    track_4x2: 'Vía del tren', crosswalk_4x7: 'Paso peatonal', laneMark_2x1: 'Línea de carril', car1_4x2: 'Carro rojo', car2_4x2: 'Carro azul', car3_4x2: 'Carro blanco', taxi_4x2: 'Taxi',
  },
  Edificios: {
    ecciFacade_26x6: 'Fachada ECCI', lucyFront_18x5: 'Jardín de Lucy', subwayFront_12x5: 'Subway', chouFront_16x6: 'Plaza Chou', fitosFront_8x5: "Fito's Bar", copiasFront_8x5: 'Copias',
  },
  Locales: {
    counterLucy_5x1: 'Mostrador Lucy', counterSubway_5x1: 'Mostrador Subway', counterChou_5x1: 'Mostrador Chou', menuLucy_3x1: 'Menú Lucy', menuSubway_3x1: 'Menú Subway', menuChou_3x1: 'Menú Chou', booth_2x3: 'Mesa con sillones',
  },
  Escaleras: { stairs_3x5: 'Escalera', stairsDown_3x4: 'Escalera de bajada', landing_3x2: 'Descanso' },
};

const PART_NAMES: Readonly<Record<string, string>> = {
  computer: 'Computadora', laptop: 'Laptop', cup: 'Taza', notes: 'Apuntes', box: 'Caja', bot: 'Robot', register: 'Caja registradora',
  leftScreen: 'Pantalla izquierda', rightScreen: 'Pantalla derecha', lampWest: 'Lámpara izquierda', lampEast: 'Lámpara derecha', books: 'Libros',
  console: 'Consola', dishes: 'Escurridor', coffeemaker: 'Coffee maker', microwave: 'Microondas', napkins: 'Servilletas',
};

export const partName = (part: string): string => PART_NAMES[part] ?? part;
export const modelName = (model: ModelId): string =>
  Object.values(CATALOG).map((group) => group[model]).find(Boolean) ?? model;

export const FLOORS: Readonly<Record<FloorId, string>> = {
  hall: 'Pasillo', lab: 'Laboratorio', classroom: 'Aula', bathroom: 'Baño', wood: 'Madera', study: 'Estudio', plaza: 'Plaza', grass: 'Césped', sidewalk: 'Acera', asphalt: 'Asfalto', ballast: 'Piedra del tren',
};

export const SIGNS: Readonly<Record<SignId, string>> = {
  '101': '101', '102': '102', '103': '103', '104': '104', '105': '105', '106': '106', '107': '107', aula: 'Aula', baths: 'Baños', men: 'Hombres',
  women: 'Mujeres', locks: 'Lockers', library: 'Biblioteca', study: 'Estudio', tears: 'Lloros', shop: 'Tienda', up: 'Subir', down: 'Bajar', exit: 'Salida',
};
