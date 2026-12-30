import type { ModelId, Rect, World } from '../world/types.ts';
import { feetAt, type Point } from './collision.ts';
import { overlaps } from '../world/rect.ts';

const MODELS = ['car1_4x2', 'car3_4x2', 'taxi_4x2', 'car2_4x2'] as const satisfies readonly ModelId[];
const HALF = { long: 1.8, wide: 0.8 };
const CRUISE = 7.5;
const ACCELERATION = 5;
const BRAKING = 13;
/** Distancia entre centros que se guarda con el carro de adelante. */
const GAP = 5;
/** Metros antes del paso peatonal en los que aún da tiempo de frenar. */
const SIGHT = 9;
/** Por debajo de esta velocidad un carro empuja, pero no atropella. */
const HARMFUL = 2;
const TURN = 2.2;

export interface Car {
  model: ModelId;
  x: number;
  z: number;
  /** Radianes; 0 mira hacia +X. */
  heading: number;
  speed: number;
  route: number;
  travelled: number;
  cruise: number;
}

interface Route {
  points: readonly Point[];
  length: number;
}

const routesOf = new WeakMap<World, Route[]>();
const carsOf = new WeakMap<World, Car[]>();

function measure(points: readonly Point[]): Route {
  return { points, length: points.slice(1).reduce((sum, p, i) => sum + Math.hypot(p.x - points[i]!.x, p.z - points[i]!.z), 0) };
}

function pointAt({ points }: Route, distance: number): Point {
  let left = Math.max(distance, 0);
  for (let i = 1; i < points.length; i++) {
    const [a, b] = [points[i - 1]!, points[i]!];
    const length = Math.hypot(b.x - a.x, b.z - a.z);
    if (left <= length || i === points.length - 1) {
      const t = Math.min(left / length, 1);
      return { x: a.x + (b.x - a.x) * t, z: a.z + (b.z - a.z) * t };
    }
    left -= length;
  }
  return points[0]!;
}

/** Coloca el carro uniendo sus dos ejes: así dobla las esquinas sin girar de golpe. */
function place(car: Car, route: Route): void {
  const [rear, front] = [pointAt(route, car.travelled - TURN / 2), pointAt(route, car.travelled + TURN / 2)];
  car.x = (rear.x + front.x) / 2;
  car.z = (rear.z + front.z) / 2;
  if (rear.x !== front.x || rear.z !== front.z) car.heading = Math.atan2(front.z - rear.z, front.x - rear.x);
}

export function trafficOf(world: World): readonly Car[] {
  const known = carsOf.get(world);
  if (known) return known;
  const { routes = [], cars = 0 } = world.traffic ?? {};
  const measured = routes.map(measure);
  const fleet = measured.flatMap((route, r) => Array.from({ length: cars }, (_, i): Car => {
    const car = { model: MODELS[(i + r * 2) % MODELS.length]!, x: 0, z: 0, heading: 0, speed: CRUISE, route: r, travelled: ((i + 0.5 * r) * route.length) / cars, cruise: CRUISE * (0.85 + Math.random() * 0.3) };
    place(car, route);
    return car;
  }));
  routesOf.set(world, measured);
  carsOf.set(world, fleet);
  return fleet;
}

const contains = (r: Rect, { x, z }: Point) => x > r.minX && x < r.maxX && z > r.minZ && z < r.maxZ;

export interface Bus extends Point {
  heading: number;
}
const BUS = { distance: 24, seconds: 2.4, half: 5.4 };
const busesOf = new WeakMap<World, Bus & { from: number; to: number; time: number; arrived: () => void }>();

export const busOf = (world: World): Bus | null => busesOf.get(world) ?? null;

/** Hace llegar el bus por el carril más cercano a la parada; se resuelve al detenerse. */
export function callBus(world: World, stop: Point): Promise<void> {
  const lanes = world.traffic!.routes.map((route) => {
    const [a, b] = route.find((point, i) => i > 0 && point.z === route[i - 1]!.z) ? straight(route) : [route[0]!, route[1]!];
    return { z: a.z, direction: Math.sign(b.x - a.x) };
  });
  const lane = lanes.sort((a, b) => Math.abs(a.z - stop.z) - Math.abs(b.z - stop.z))[0]!;
  return new Promise((arrived) => {
    const from = stop.x - lane.direction * BUS.distance;
    busesOf.set(world, { x: from, z: lane.z, heading: lane.direction > 0 ? 0 : Math.PI, from, to: stop.x, time: 0, arrived });
  });
}

export const dismissBus = (world: World): void => void busesOf.delete(world);

function straight(route: readonly Point[]): [Point, Point] {
  const i = route.findIndex((point, k) => k > 0 && point.z === route[k - 1]!.z);
  return [route[i - 1]!, route[i]!];
}

function updateBus(world: World, dt: number): Rect | null {
  const bus = busesOf.get(world);
  if (!bus) return null;
  const before = bus.time;
  bus.time += dt;
  const t = Math.min(bus.time / BUS.seconds, 1);
  bus.x = bus.from + (bus.to - bus.from) * (1 - (1 - t) ** 2);
  if (before < BUS.seconds && bus.time >= BUS.seconds) bus.arrived();
  return { minX: bus.x - BUS.half, maxX: bus.x + BUS.half, minZ: bus.z - 1, maxZ: bus.z + 1 };
}

/** Avanza el tráfico y devuelve el carro que atropella al jugador, si lo hay. */
export function updateTraffic(world: World, player: Point, dt: number): Car | null {
  const cars = trafficOf(world);
  if (!world.traffic) return null;
  const bus = updateBus(world, dt);
  const routes = routesOf.get(world)!;
  const busy = world.traffic.crossings.filter((crossing) => [player, ...world.npcs].some((person) => contains(crossing, person)));
  if (bus) busy.push(bus);
  let hit: Car | null = null;

  for (const car of cars) {
    const route = routes[car.route]!;
    const ahead = Math.min(...cars.filter((other) => other !== car && other.route === car.route)
      .map((other) => (other.travelled - car.travelled + route.length) % route.length));
    // Frena en los pasos peatonales; fuera de ellos no da tiempo.
    const yields = busy.some((crossing) => {
      if (contains(crossing, car)) return false;
      for (let d = HALF.long; d < HALF.long + SIGHT; d += 0.5) if (contains(crossing, pointAt(route, car.travelled + d))) return true;
      return false;
    });
    const goal = yields || ahead < GAP ? 0 : car.cruise;
    car.speed = goal > car.speed ? Math.min(goal, car.speed + ACCELERATION * dt) : Math.max(goal, car.speed - BRAKING * dt);
    car.travelled += car.speed * dt;
    // Quien queda dentro del bus que llega se aparta hacia delante.
    if (bus && contains(bus, car)) car.travelled += CRUISE * 2 * dt;
    if (car.travelled > route.length) {
      car.travelled = 0;
      car.cruise = CRUISE * (0.85 + Math.random() * 0.3);
    }
    place(car, route);
    if (overlaps(bodyOf(car), feetAt(player.x, player.z)) && car.speed > HARMFUL) hit = car;
  }
  return hit;
}

export function bodyOf({ x, z, heading }: Car): Rect {
  const [c, s] = [Math.abs(Math.cos(heading)), Math.abs(Math.sin(heading))];
  const [halfX, halfZ] = [c * HALF.long + s * HALF.wide, s * HALF.long + c * HALF.wide];
  return { minX: x - halfX, maxX: x + halfX, minZ: z - halfZ, maxZ: z + halfZ };
}
