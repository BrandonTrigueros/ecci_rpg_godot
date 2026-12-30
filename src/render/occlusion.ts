import { type Material, Mesh } from 'three';
import type { Player } from '../game/player.ts';
import { CAMERA_OFFSET } from './camera.ts';
import type { PlacedObject } from './environment.ts';

type Feet = Pick<Player, 'x' | 'y' | 'z'>;

const FADED_OPACITY = 0.22;
const FADE_RATE = 12;
const DIRECTION = CAMERA_OFFSET.clone().normalize();
const SAMPLE_X = [-0.18, 0, 0.18];
const SAMPLE_Y = [0.35, 0.8, 1.25];

/** ¿Alguna caja del objeto corta la línea entre el personaje y la cámara? */
export function obstructs({ boxes, height }: PlacedObject['placement'], { x, y, z }: Feet): boolean {
  return boxes.some((box) =>
    SAMPLE_Y.some((sample) => {
      const near = Math.max(0, (box.minZ - z) / DIRECTION.z);
      const far = Math.min((box.maxZ - z) / DIRECTION.z, (height - y - sample) / DIRECTION.y);
      return near < far && SAMPLE_X.some((dx) => x + dx > box.minX && x + dx < box.maxX);
    }),
  );
}

interface FadedMesh {
  mesh: Mesh;
  solid: Material;
  faded: Material;
}

interface Fader extends PlacedObject {
  opacity: number;
  meshes: FadedMesh[] | null;
}

/** Atenúa los objetos que tapan al personaje; los materiales originales nunca se modifican. */
export class OcclusionFader {
  private readonly faders: Fader[];

  constructor(objects: readonly PlacedObject[]) {
    this.faders = objects.map((object) => ({ ...object, opacity: 1, meshes: null }));
  }

  /** Sin personaje (en el editor) todo vuelve a ser opaco. */
  update(player: Feet | null, dt: number): void {
    const blend = 1 - Math.exp(-FADE_RATE * dt);
    const feet = player && { x: player.x, y: player.y, z: player.z };
    for (const fader of this.faders) {
      const goal = feet && obstructs(fader.placement, feet) ? FADED_OPACITY : 1;
      if (fader.opacity === goal) continue;
      fader.opacity += (goal - fader.opacity) * blend;
      if (Math.abs(goal - fader.opacity) < 0.01) fader.opacity = goal;
      this.apply(fader);
    }
  }

  /** Devuelve a cada objeto su material opaco antes de soltar los atenuados. */
  dispose(): void {
    for (const { meshes } of this.faders) {
      meshes?.forEach(({ mesh, solid, faded }) => {
        if (mesh.material === faded) mesh.material = solid;
        faded.dispose();
      });
    }
  }

  private apply(fader: Fader): void {
    const meshes = (fader.meshes ??= createFadedMaterials(fader));
    for (const { mesh, solid, faded } of meshes) {
      mesh.material = fader.opacity === 1 ? solid : faded;
      faded.opacity = fader.opacity;
      // El recorte alfa se evalúa tras la opacidad: hay que escalarlo o el objeto desaparecería.
      faded.alphaTest = solid.alphaTest * fader.opacity;
    }
  }
}

function createFadedMaterials({ object }: PlacedObject): FadedMesh[] {
  const meshes: FadedMesh[] = [];
  object.traverse((child) => {
    if (!(child instanceof Mesh)) return;
    const solid = child.material as Material;
    const faded = solid.clone();
    // `clone` no copia la modificación del shader ni sus constantes.
    if (Object.hasOwn(solid, 'onBeforeCompile')) faded.onBeforeCompile = solid.onBeforeCompile;
    if (solid.defines) faded.defines = { ...solid.defines };
    faded.transparent = true;
    // Sin esto las caras traseras y delanteras se mezclan dos veces y oscurecen al personaje.
    faded.forceSinglePass = true;
    meshes.push({ mesh: child, solid, faded });
  });
  return meshes;
}
