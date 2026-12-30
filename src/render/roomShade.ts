import { Color, DataTexture, LinearFilter, type Material, RGFormat, Vector4 } from 'three';
import type { Point } from '../game/collision.ts';
import { roomAt } from '../game/location.ts';
import { union } from '../world/rect.ts';
import type { Doorway, Room, World } from '../world/types.ts';

const SHADE_COLOR = 0x16263a;
const BEAM_COLOR = 0xc98a45;
const TEXELS_PER_CELL = 8;
/** Largo de la luz del pasillo que entra por una puerta. */
const BEAM_LENGTH = 2.8;
/** Distancias a la puerta entre las que la sala pasa de oculta a revelada. */
const REVEAL_FAR = 4.5;
const REVEAL_NEAR = 0.9;
const EDGE_SOFTNESS = 3;
const REVEAL_RATE = 6;

const uniforms = {
  /** Rojo: cuánto se ve cada punto. Verde: luz que entra por las puertas. */
  shadeMap: { value: null as DataTexture | null },
  shadeArea: { value: new Vector4(0, 0, 1, 1) },
  shadeColor: { value: new Color(SHADE_COLOR) },
  beamColor: { value: new Color(BEAM_COLOR) },
};

/** Oscurece el material según la sala en la que cae cada punto. */
export function shadeByRoom<T extends Material>(material: T): T {
  material.onBeforeCompile = (shader) => {
    Object.assign(shader.uniforms, uniforms);
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nuniform vec4 shadeArea;\nvarying vec2 vShadeUv;')
      .replace(
        '#include <project_vertex>',
        `#include <project_vertex>
        {
          vec4 placed = vec4(transformed, 1.0);
          #ifdef USE_INSTANCING
            placed = instanceMatrix * placed;
          #endif
          vShadeUv = ((modelMatrix * placed).xz - shadeArea.xy) / shadeArea.zw;
        }`,
      );
    shader.fragmentShader = shader.fragmentShader
      .replace('#include <common>', '#include <common>\nuniform sampler2D shadeMap;\nuniform vec3 shadeColor;\nuniform vec3 beamColor;\nvarying vec2 vShadeUv;')
      .replace(
        '#include <tonemapping_fragment>',
        `vec2 shade = texture2D(shadeMap, vShadeUv).rg;
        vec3 covered = shadeColor + gl_FragColor.rgb * 0.05 + beamColor * shade.g;
        gl_FragColor.rgb = mix(covered, gl_FragColor.rgb, shade.r);
        #include <tonemapping_fragment>`,
      );
  };
  return material;
}

/** Salas a oscuras que se revelan a la vez: las que se unen sin una puerta de por medio. */
interface HiddenArea {
  rooms: Room[];
  /** Puertas que dan afuera de la zona. */
  doors: Doorway[];
  /** Puerta desde la que se extiende la luz. */
  origin: Point;
  progress: number;
}

const middle = (door: Doorway): Point => ({ x: (door.minX + door.maxX) / 2, z: (door.minZ + door.maxZ) / 2 });

function hiddenAreas(world: World): HiddenArea[] {
  const pending = new Map(world.rooms.filter(({ visible }) => !visible).map((room) => [room.id, room]));
  const areas: HiddenArea[] = [];
  for (const first of pending.values()) {
    pending.delete(first.id);
    const rooms = [first];
    for (const { id } of rooms) {
      for (const door of world.doorways) {
        if (door.closable || !door.rooms.includes(id)) continue;
        const neighbour = pending.get(door.rooms.find((other) => other !== id)!);
        if (!neighbour) continue;
        pending.delete(neighbour.id);
        rooms.push(neighbour);
      }
    }
    const inside = (id: string) => rooms.some((room) => room.id === id);
    const doors = world.doorways.filter((door) => inside(door.rooms[0]) !== inside(door.rooms[1]));
    areas.push({ rooms, doors, origin: middle(doors[0]!), progress: 0 });
  }
  return areas;
}

/** Mantiene a oscuras las salas hasta que el jugador se acerca a su puerta o entra. */
export class RoomShade {
  private readonly world: World;
  private readonly hidden: Map<string, HiddenArea>;
  private readonly areas: readonly HiddenArea[];
  private readonly area: { x: number; z: number; columns: number; rows: number };
  private readonly base: Uint8Array;
  private readonly data: Uint8Array<ArrayBuffer>;
  private readonly texture: DataTexture;
  private revealed = false;

  constructor(world: World) {
    this.world = world;
    const { minX, minZ, maxX, maxZ } = union(world.rooms);
    this.area = {
      x: minX - 1,
      z: minZ - 1,
      columns: (maxX - minX + 2) * TEXELS_PER_CELL,
      rows: (maxZ - minZ + 2) * TEXELS_PER_CELL,
    };
    this.data = new Uint8Array(this.area.columns * this.area.rows * 2);
    for (let i = 0; i < this.data.length; i += 2) this.data[i] = 255;

    this.areas = hiddenAreas(world);
    this.hidden = new Map(this.areas.flatMap((area) => area.rooms.map(({ id }) => [id, area] as const)));
    for (const { rooms, doors } of this.areas) {
      for (const room of rooms) {
        this.paint(room, (x, z, i) => {
          this.data[i] = 0;
          this.data[i + 1] = 255 * Math.max(0, ...doors.map((door) => beamAt(door, x, z)));
        });
      }
    }
    this.base = this.data.slice();

    this.texture = new DataTexture(this.data, this.area.columns, this.area.rows, RGFormat);
    this.texture.magFilter = LinearFilter;
    this.texture.minFilter = LinearFilter;
    this.texture.needsUpdate = true;
  }

  activate(): void {
    const { x, z, columns, rows } = this.area;
    uniforms.shadeMap.value = this.texture;
    uniforms.shadeArea.value.set(x, z, columns / TEXELS_PER_CELL, rows / TEXELS_PER_CELL);
  }

  /** Muestra el piso entero, para el editor. */
  setRevealed(revealed: boolean): void {
    this.revealed = revealed;
    this.draw();
  }

  /** Cuánto se ve una sala: 0 oculta, 1 completa. */
  visibility(roomId: string | null): number {
    if (this.revealed || roomId === null) return 1;
    return this.hidden.get(roomId)?.progress ?? 1;
  }

  update(player: Point, dt: number): void {
    const current = roomAt(this.world, player)?.id;
    const blend = 1 - Math.exp(-REVEAL_RATE * dt);
    let changed = false;
    for (const state of this.areas) {
      const goal = this.goalFor(state, current, player);
      if (state.progress === goal) continue;
      state.progress += (goal - state.progress) * blend;
      if (Math.abs(goal - state.progress) < 0.002) state.progress = goal;
      changed = true;
    }
    if (changed) this.draw();
  }

  dispose(): void {
    this.texture.dispose();
  }

  private goalFor(state: HiddenArea, current: string | undefined, player: Point): number {
    if (state.rooms.some(({ id }) => id === current)) return 1;
    let goal = 0;
    for (const door of state.doors) {
      if (!current || !door.rooms.includes(current)) continue;
      const dx = Math.max(door.minX - player.x, 0, player.x - door.maxX);
      const dz = Math.max(door.minZ - player.z, 0, player.z - door.maxZ);
      const t = Math.min(Math.max((REVEAL_FAR - Math.hypot(dx, dz)) / (REVEAL_FAR - REVEAL_NEAR), 0), 1);
      if (t <= goal) continue;
      goal = t * t * (3 - 2 * t);
      state.origin = middle(door);
    }
    return goal;
  }

  private draw(): void {
    this.texture.needsUpdate = true;
    if (this.revealed) {
      this.data.fill(255);
      return;
    }
    this.data.set(this.base);
    for (const { rooms, origin, progress } of this.areas) {
      if (progress === 0) continue;
      const { minX, minZ, maxX, maxZ } = union(rooms);
      const farX = Math.max(origin.x - minX, maxX - origin.x);
      const farZ = Math.max(origin.z - minZ, maxZ - origin.z);
      const radius = progress * (Math.hypot(farX, farZ) + EDGE_SOFTNESS);
      for (const room of rooms) {
        this.paint(room, (x, z, i) => {
          const light = (radius - Math.hypot(x - origin.x, z - origin.z)) / EDGE_SOFTNESS;
          this.data[i] = 255 * Math.min(Math.max(light, 0), 1);
        });
      }
    }
  }

  /** Recorre los texeles de una sala con su posición en el mundo y su índice. */
  private paint(room: Room, visit: (x: number, z: number, index: number) => void): void {
    const { x: left, z: top, columns } = this.area;
    const texel = (value: number) => Math.round(value * TEXELS_PER_CELL);
    for (let row = texel(room.minZ - top); row < texel(room.maxZ - top); row++) {
      const z = top + (row + 0.5) / TEXELS_PER_CELL;
      for (let column = texel(room.minX - left); column < texel(room.maxX - left); column++) {
        visit(left + (column + 0.5) / TEXELS_PER_CELL, z, (row * columns + column) * 2);
      }
    }
  }
}

/** Intensidad de la luz de una puerta: se abre y se apaga al alejarse de ella. */
function beamAt(door: Doorway, x: number, z: number): number {
  const alongX = door.minZ === door.maxZ;
  const depth = alongX ? Math.abs(z - door.minZ) : Math.abs(x - door.minX);
  const { x: centerX, z: centerZ } = middle(door);
  const side = alongX ? Math.abs(x - centerX) : Math.abs(z - centerZ);
  const halfWidth = (door.maxX - door.minX + door.maxZ - door.minZ) / 2 - 0.2 + depth * 0.2;
  if (depth > BEAM_LENGTH || side > halfWidth) return 0;
  return (1 - depth / BEAM_LENGTH) ** 1.6 * 0.6;
}
