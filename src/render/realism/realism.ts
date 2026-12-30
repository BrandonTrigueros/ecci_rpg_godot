import { type Material, Mesh, type Object3D, PMREMGenerator, type Scene, type Texture, type WebGLRenderer } from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import type { FloorId, World } from '../../world/types.ts';
import { loadModel } from '../assets.ts';
import { type ClutterKit, createClutter, createClutterKit } from './clutter.ts';
import { loadMaterials, type Materials, surfaceOf } from './materials.ts';

/** Datos que deja cada suelo para poder repintarlo. */
export interface FloorSurface {
  ids: readonly (FloorId | null)[];
  width: number;
  depth: number;
}

export type Realism = Awaited<ReturnType<typeof loadRealism>>;
export type RealLayer = ReturnType<Realism['createLayer']>;

/** Carga una sola vez lo que comparte el modo realista. `sky` da los reflejos del exterior. */
export async function loadRealism(renderer: WebGLRenderer, sky: Scene) {
  const [materials, tree] = await Promise.all([loadMaterials(), loadModel('tree_2x2')]);
  const kit = createClutterKit(materials, tree);
  const generator = new PMREMGenerator(renderer);
  const reflections: { indoor: Texture; outdoor: Texture } = {
    indoor: generator.fromScene(new RoomEnvironment(), 0.04).texture,
    outdoor: generator.fromScene(sky, 0.02).texture,
  };
  generator.dispose();
  return {
    reflections,
    setTime: (time: number) => { materials.uniforms.realTime.value = time; },
    createLayer: (id: string, world: World, root: Object3D) => createLayer(id, world, root, materials, kit),
  };
}

/** Capa realista de un piso: cambia materiales y añade objetos; al apagarla todo vuelve a su sitio. */
function createLayer(id: string, world: World, root: Object3D, { realFor }: Materials, kit: ClutterKit) {
  const clutter = createClutter(id, world, kit);
  const swapped = new Map<Mesh, Material>();
  let active = false;

  const visit = (object: Object3D, model: string | undefined) => {
    const current = (object.userData.model as string | undefined) ?? model;
    if (object instanceof Mesh && object.name !== 'drawing' && object.name !== 'player' && !object.name.startsWith('npc:')) {
      const floors = object.userData.floors as FloorSurface | undefined;
      const classic = object.material as Material;
      const real = realFor(classic, floors ? 'floor' : surfaceOf(current), floors);
      if (real) {
        swapped.set(object, classic);
        object.material = real;
      }
    }
    for (const child of object.children) visit(child, current);
  };

  return {
    count: clutter.count,
    setActive(next: boolean, onFoot: boolean): void {
      clutter.onFootOnly.visible = onFoot;
      if (next === active) return;
      active = next;
      if (active) {
        visit(root, undefined);
        root.add(clutter.group);
        clutter.group.updateMatrixWorld(true);
        return;
      }
      root.remove(clutter.group);
      for (const [mesh, classic] of swapped) mesh.material = classic;
      swapped.clear();
    },
    dispose: () => clutter.dispose(),
  };
}
