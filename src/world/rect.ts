import type { Rect } from './types.ts';

const EPSILON = 0.001;

export function overlaps(a: Rect, b: Rect): boolean {
  return (
    a.minX < b.maxX - EPSILON &&
    a.maxX > b.minX + EPSILON &&
    a.minZ < b.maxZ - EPSILON &&
    a.maxZ > b.minZ + EPSILON
  );
}

export function contains(outer: Rect, inner: Rect): boolean {
  return (
    inner.minX >= outer.minX - EPSILON &&
    inner.maxX <= outer.maxX + EPSILON &&
    inner.minZ >= outer.minZ - EPSILON &&
    inner.maxZ <= outer.maxZ + EPSILON
  );
}

export function union(rects: readonly Rect[]): Rect {
  return {
    minX: Math.min(...rects.map((r) => r.minX)),
    minZ: Math.min(...rects.map((r) => r.minZ)),
    maxX: Math.max(...rects.map((r) => r.maxX)),
    maxZ: Math.max(...rects.map((r) => r.maxZ)),
  };
}
