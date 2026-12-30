import { type Box, footprint } from './geometry.ts';
import { MODELS } from './models.generated.ts';
import { union } from './rect.ts';
import type { ModelId, Placement, Rect } from './types.ts';
import { WALKABLES } from './walkable.ts';

export const WALL_THICKNESS = 0.34;
const HALF = WALL_THICKNESS / 2;

export const isWall = (model: ModelId): boolean => /^(wall|lowWall|sideWall|glassWall|partition)_/.test(model);

/** Muros y puertas: pueden unirse entre sí y quedar en el borde del suelo. */
export const isStructure = (model: ModelId): boolean => isWall(model) || model === 'door_2x2' || model === 'lift_3x3';

/** Edificios: solo choca su planta baja, no los aleros ni el espacio frente a la puerta. */
const BUILDINGS: Partial<Record<ModelId, readonly Box[]>> = {
  ecciFacade_26x6: [[-13, -3, 13, 1.45], [-7.4, 1.45, -6.9, 3], [-2.8, 1.45, 9, 2.2]],
  lucyFront_18x5: [[-9.2, -2.5, 9.2, 0.1], [-9.2, 0.1, -1.95, 2.4], [1.5, 0.1, 9.2, 2.4]],
  subwayFront_12x5: [[-6.2, -2.5, 6.15, 1.72]],
  chouFront_16x6: [[-8.2, -3, 8.2, 1.1]],
};

const CONTOUR: readonly ModelId[] = ['wall_1x1', 'lowWall_1x1', 'sideWall_1x1'];
/** Muro liso del contorno: desde arriba se recorta para no tapar la sala. */
export const isContour = ({ kind, model }: Placement): boolean => kind === 'wall' && CONTOUR.includes(model);

/** Cajas locales de un modelo; los muros usan su grosor físico, no el del zócalo. */
function solidBoxes(model: ModelId): readonly Box[] {
  const boxes: readonly Box[] = BUILDINGS[model] ?? MODELS[model].boxes;
  if (/^(wall|lowWall)_/.test(model)) return boxes.map(([minX, , maxX]) => [minX, -HALF, maxX, HALF]);
  if (model === 'sideWall_1x1') return boxes.map(([, minZ, , maxZ]) => [-HALF, minZ, HALF, maxZ]);
  return boxes;
}

/** Caja local del mueble completo y de cada pieza suelta. */
export function partBoxes(model: ModelId): { base: Rect; pieces: Readonly<Record<string, Box>> } {
  const [width, depth] = nominalSize(model);
  const flat: Box = [-width / 2, -depth / 2, width / 2, depth / 2];
  const boxes: readonly Box[] = MODELS[model].boxes;
  const rects = (boxes.length > 0 ? boxes : [flat]).map(([minX, minZ, maxX, maxZ]) => ({ minX, minZ, maxX, maxZ }));
  return { base: union(rects), pieces: MODELS[model].parts };
}

/** Medidas en celdas según el sufijo WxD del modelo. */
export function nominalSize(model: ModelId): [width: number, depth: number] {
  const [, width, depth] = /_(\d+)x(\d+)$/.exec(model)!;
  return [Number(width), Number(depth)];
}

type PlacementInput = Pick<Placement, 'id' | 'kind' | 'model' | 'x' | 'z'> &
  Partial<Pick<Placement, 'rotation' | 'room' | 'parts' | 'scale' | 'boxes'>>;

/** Crea una instancia; por defecto sus cajas salen de la geometría medida del GLB. */
export function createPlacement(input: PlacementInput): Placement {
  const { model, x, z, rotation = 0, boxes } = input;
  if (!(model in MODELS)) throw new Error(`${input.id}: el modelo "${model}" no existe.`);
  const toWorld = (local: readonly Box[]) => local.flatMap((box) => footprint(box, x, z, rotation));
  const solid = boxes ?? toWorld(solidBoxes(model));
  const walkable = WALKABLES[model];
  return {
    ...input,
    room: input.room ?? null,
    parts: input.parts ?? {},
    scale: input.scale ?? [1, 1, 1],
    rotation,
    height: MODELS[model].height,
    footprint: solid,
    boxes: walkable ? toWorld(walkable.rails) : solid,
  };
}
