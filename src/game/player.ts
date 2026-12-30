import type { Building, Facing, Location, Portal, Rect, World } from '../world/types.ts';
import { heightAt } from '../world/walkable.ts';
import type { CharacterId } from './characters.ts';
import { moveAndSlide, type Point } from './collision.ts';

const SPEED = 4;
const FRAMES_PER_SECOND = 8;
const WALK_CYCLE = [0, 1, 2, 1] as const;
const IDLE_COLUMN = 1;

export class Player implements Location {
  floor: string;
  x: number;
  z: number;
  facing: Facing;
  readonly character: CharacterId;
  column: number = IDLE_COLUMN;
  /** De 0 a 1 mientras sale volando por un golpe. */
  tumble = 0;
  private walkTime = 0;
  private boost = { speed: 1, seconds: 0 };
  private obstacles: { world: World; rects: Rect[] } | null = null;
  private readonly building: Building;

  constructor(building: Building, character: CharacterId = 'player') {
    this.building = building;
    this.character = character;
    ({ floor: this.floor, x: this.x, z: this.z, facing: this.facing } = building.spawn);
  }

  get world(): World {
    return this.building.floors.get(this.floor)!;
  }

  get portal(): Portal | undefined {
    const { x, z } = this;
    return this.world.portals.find(({ zones }) =>
      zones.some((zone) => x >= zone.minX && x <= zone.maxX && z >= zone.minZ && z <= zone.maxZ),
    );
  }

  /** Altura de los pies: positiva al subir una escalera y negativa al bajarla. */
  get y(): number {
    return heightAt(this.world.ramps, this.x, this.z);
  }

  goTo({ floor, x, z, facing }: Location): void {
    Object.assign(this, { floor, x, z, facing });
    this.walkTime = 0;
    this.tumble = 0;
    this.column = IDLE_COLUMN;
  }

  speedUp(speed: number, seconds: number): void {
    this.boost = { speed, seconds };
  }

  get boostLeft(): number {
    return this.boost.seconds;
  }

  /** Muros, muebles y las demás personas; el amigo que se está jugando no aparece en el mapa. */
  private get colliders(): readonly Rect[] {
    const { world } = this;
    if (this.obstacles?.world !== world) {
      const people = world.npcs.filter(({ person }) => person !== this.character).map(({ body }) => body);
      this.obstacles = { world, rects: [...world.colliders, ...people] };
    }
    return this.obstacles.rects;
  }

  /** `input` son ejes en -1..1; la diagonal se normaliza aquí. */
  update(input: Point, dt: number): void {
    this.boost.seconds = Math.max(this.boost.seconds - dt, 0);
    const length = Math.hypot(input.x, input.z);
    if (length === 0) {
      this.walkTime = 0;
      this.column = IDLE_COLUMN;
      return;
    }

    const speed = SPEED * (this.boost.seconds > 0 ? this.boost.speed : 1);
    const distance = (speed * dt) / length;
    moveAndSlide(this, input.x * distance, input.z * distance, this.colliders);

    this.facing = nextFacing(this.facing, input);
    this.column = WALK_CYCLE[Math.floor(this.walkTime * FRAMES_PER_SECOND) % WALK_CYCLE.length]!;
    this.walkTime += dt;
  }
}

/** En diagonal conserva la dirección actual si sigue pulsada, para que el sprite no parpadee. */
function nextFacing(current: Facing, { x, z }: Point): Facing {
  const horizontal: Facing | null = x < 0 ? 'left' : x > 0 ? 'right' : null;
  const vertical: Facing | null = z < 0 ? 'up' : z > 0 ? 'down' : null;
  if (current === horizontal || current === vertical) return current;
  return horizontal ?? vertical ?? current;
}
