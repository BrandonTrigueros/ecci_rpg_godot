import type { Vector3 } from 'three';

/** Lleva `point` a la rejilla de paso `step` de una cámara con ejes `right` y `up`. */
export function snapToGrid(point: Vector3, right: Vector3, up: Vector3, step: number): void {
  for (const axis of [right, up]) {
    const distance = point.dot(axis);
    point.addScaledVector(axis, Math.round(distance / step) * step - distance);
  }
}
