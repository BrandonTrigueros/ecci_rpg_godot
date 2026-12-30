import {
  AdditiveBlending,
  BufferAttribute,
  BufferGeometry,
  DoubleSide,
  Mesh,
  MeshBasicMaterial,
  Points,
  PointsMaterial,
} from 'three';
import type { Point } from '../game/collision.ts';
import type { World } from '../world/types.ts';
import type { PlacedObject } from './environment.ts';

const MOTES = 90;
const SPREAD = { x: 24, y: 2.6, z: 17 };

/** Polvo en el aire que acompa\u00f1a al jugador. */
export function createDust() {
  const positions = Float32Array.from({ length: MOTES * 3 }, (_, i) => {
    const size = [SPREAD.x, SPREAD.y, SPREAD.z][i % 3]!;
    return Math.random() * size - (i % 3 === 1 ? 0 : size / 2);
  });
  const geometry = new BufferGeometry().setAttribute('position', new BufferAttribute(positions, 3));
  const material = new PointsMaterial({ color: 0xffe7b0, size: 0.05, transparent: true, opacity: 0.5, depthWrite: false });
  const points = new Points(geometry, material);
  points.frustumCulled = false;
  let time = 0;
  return {
    points,
    update({ x, z }: Point, dt: number): void {
      time += dt;
      points.position.set(x + Math.sin(time * 0.21) * 0.8, Math.sin(time * 0.37) * 0.12, z + Math.cos(time * 0.17) * 0.8);
    },
  };
}

const shaftMaterial = new MeshBasicMaterial({
  color: 0xffd98a,
  vertexColors: true,
  transparent: true,
  opacity: 0.2,
  blending: AdditiveBlending,
  depthWrite: false,
  side: DoubleSide,
});

/** Sol en el suelo: los cuatro vidrios de la ventana, con la misma inclinación que el haz. */
const PANES = [[0.02, 0.47], [0.53, 0.98]].flatMap(([left, right]) => [[0.02, 0.46], [0.54, 0.98]].map(([near, far]) =>
  [[left, near], [right, near], [right, far], [left, far]].flatMap(([u, v]) => [-0.28 + v! * 0.42 + u! * 1.55, 0.035, 1.64 + v! * 1.26])));
const paneIndex = PANES.flatMap((_, i) => [0, 3, 1, 1, 3, 2].map((corner) => 4 + i * 4 + corner));

const shaftGeometry = new BufferGeometry()
  .setAttribute(
    'position',
    new BufferAttribute(new Float32Array([-0.75, 1.65, 0.3, 0.75, 1.65, 0.3, 1.75, 0.03, 2.9, 0.1, 0.03, 2.9, ...PANES.flat()]), 3),
  )
  .setAttribute('color', new BufferAttribute(new Float32Array([1, 1, 1, 1, 1, 1, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12, ...PANES.flat().map(() => 2.2)]), 3))
  .setIndex([0, 3, 1, 1, 3, 2, ...paneIndex]);

/** El modo realista calcula sus propios rayos. */
export const showShafts = (shown: boolean): void => { shaftMaterial.visible = shown; };

/** Haces de luz que entran por las ventanas. */
export function createShafts(world: World): PlacedObject[] {
  return world.placements
    .filter(({ model, kind }) => kind === 'wall' && model === 'wall_window_2x1')
    .map(({ x, z, room }) => {
      const object = new Mesh(shaftGeometry, shaftMaterial);
      object.position.set(x, 0, z);
      object.raycast = () => {};
      return { placement: { boxes: [], height: 0 }, object, room };
    });
}
