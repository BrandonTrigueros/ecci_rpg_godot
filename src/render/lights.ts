import { DirectionalLight, Group, HemisphereLight, Matrix4, PointLight, Vector3 } from 'three';
import type { ModelId, World } from '../world/types.ts';
import { snapToGrid } from './snap.ts';

// Cubre lo visible alrededor del jugador, no el mapa entero, para conservar sombras nítidas.
const SHADOW_RADIUS = 24;
const SHADOW_MAP_SIZE = 2048;
/** Al aire libre: sol bajo desde el noroeste, que alarga las sombras hacia la cámara. */
const DAYLIGHT = {
  offset: new Vector3(-11, 11, -7), color: 0xffe0a8, intensity: 2.5, shadow: 1, blur: 1, sky: 0xc5def9, ground: 0x9a9eb5, ambient: 1.15, bounce: 0.85,
};
/** Bajo techo: tubos casi verticales, con sombras cortas y tenues junto a los muebles. */
const LAMPS: typeof DAYLIGHT = {
  offset: new Vector3(-2, 14, 3), color: 0xfff0d4, intensity: 1.35, shadow: 0.5, blur: 4, sky: 0xdfe9f2, ground: 0xa7a3a6, ambient: 1.5, bounce: 0.7,
};

/** Modo realista: menos luz pareja y más contraste; el resto lo ponen los reflejos. */
const REAL_DAYLIGHT: typeof DAYLIGHT = { ...DAYLIGHT, color: 0xffdcae, intensity: 4.6, blur: 2, sky: 0xbdd6f2, ground: 0x7c7566, ambient: 0.75, bounce: 0.25 };
const REAL_LAMPS: typeof DAYLIGHT = { ...LAMPS, intensity: 1.5, shadow: 0.65, sky: 0xe6edf2, ground: 0x8f8a84, ambient: 0.85, bounce: 0.35 };

/** Brillo local de los muebles con pantalla o luces propias. */
const GLOWS: Partial<Record<ModelId, { color: number; intensity: number }>> = {
  soda_1x2: { color: 0xff9a5a, intensity: 2 },
  server_1x2: { color: 0x4ad8ff, intensity: 3 },
  retroTv_2x1: { color: 0x6fa8ff, intensity: 2.5 },
};

export function createLighting() {
  const group = new Group();
  const ambient = new HemisphereLight();
  group.add(ambient);

  // Rebote cálido que ilumina las caras que miran a la cámara.
  const bounce = new DirectionalLight(0xffedca);
  bounce.position.set(4, 8, 12);
  group.add(bounce);

  const sun = new DirectionalLight();
  sun.castShadow = true;
  sun.shadow.bias = -0.0003;
  sun.shadow.mapSize.set(SHADOW_MAP_SIZE, SHADOW_MAP_SIZE);
  sun.shadow.normalBias = 0.03;
  Object.assign(sun.shadow.camera, {
    left: -SHADOW_RADIUS,
    right: SHADOW_RADIUS,
    top: SHADOW_RADIUS,
    bottom: -SHADOW_RADIUS,
    near: 0.1,
    far: SHADOW_RADIUS * 2 + 10,
  });
  group.add(sun, sun.target);

  const [right, up, offset] = [new Vector3(), new Vector3(), new Vector3()];

  return {
    group,
    sun,
    setPlace(indoor: boolean, real: boolean): void {
      const light = real ? (indoor ? REAL_LAMPS : REAL_DAYLIGHT) : indoor ? LAMPS : DAYLIGHT;
      offset.copy(light.offset).setLength(SHADOW_RADIUS + 5);
      new Matrix4().lookAt(offset, new Vector3(), sun.up).extractBasis(right, up, new Vector3());
      sun.color.set(light.color);
      sun.intensity = light.intensity;
      sun.shadow.intensity = light.shadow;
      sun.shadow.radius = light.blur;
      ambient.color.set(light.sky);
      ambient.groundColor.set(light.ground);
      ambient.intensity = light.ambient;
      bounce.intensity = light.bounce;
    },
    follow(x: number, z: number): void {
      sun.target.position.set(x, 0, z);
      // Sin el ajuste a texeles los bordes de las sombras tiemblan al caminar.
      snapToGrid(sun.target.position, right, up, (SHADOW_RADIUS * 2) / SHADOW_MAP_SIZE);
      sun.position.copy(sun.target.position).add(offset);
    },
  };
}

/** Los brillos de una sala oculta se apagan con ella: `visibility` va de 0 a 1. */
export function createGlows(world: World) {
  const group = new Group();
  const lights: { light: PointLight; intensity: number; room: string | null }[] = [];
  for (const { model, room, x, z } of world.placements) {
    const glow = GLOWS[model];
    if (!glow) continue;
    const light = new PointLight(glow.color, glow.intensity, 4.5);
    light.position.set(x, 1.2, z + 1.4);
    group.add(light);
    lights.push({ light, intensity: glow.intensity, room });
  }
  return {
    group,
    lights: lights.map(({ light }) => light),
    update(visibility: (room: string | null) => number): void {
      for (const { light, intensity, room } of lights) light.intensity = intensity * visibility(room);
    },
  };
}
