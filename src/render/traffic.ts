import { Group, type Object3D } from 'three';
import { busOf, trafficOf } from '../game/traffic.ts';
import type { ModelId, World } from '../world/types.ts';
import { loadModel } from './assets.ts';

/** Carros y bus de un piso; `update` los coloca según el estado del juego. */
export async function createTraffic(world: World) {
  const group = new Group();
  const load = async (model: ModelId): Promise<Object3D> => {
    const object = (await loadModel(model)).clone();
    object.traverse((child) => { child.raycast = () => {}; });
    group.add(object);
    return object;
  };
  const cars = world.traffic ? await Promise.all(trafficOf(world).map(async (car) => ({ car, object: await load(car.model) }))) : [];
  const bus = world.traffic ? await load('bus_8x2') : null;

  return {
    group,
    update(): void {
      for (const { car, object } of cars) {
        object.position.set(car.x, 0, car.z);
        object.rotation.y = -car.heading;
      }
      if (!bus) return;
      const state = busOf(world);
      bus.visible = state !== null;
      if (!state) return;
      bus.position.set(state.x, 0, state.z);
      bus.rotation.y = -state.heading;
    },
  };
}
