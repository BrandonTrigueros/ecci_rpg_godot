import { findRoom } from '../world/ground.ts';
import type { Room, World } from '../world/types.ts';
import type { Point } from './collision.ts';

export function roomAt(world: World, { x, z }: Point): Room | undefined {
  return findRoom(world, x, z);
}

