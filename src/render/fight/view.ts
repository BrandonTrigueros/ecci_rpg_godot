import {
  CanvasTexture, Color, DirectionalLight, DoubleSide, Group, HemisphereLight, type Material, Mesh, MeshBasicMaterial, MeshLambertMaterial, type Object3D,
  PCFShadowMap, PerspectiveCamera, PlaneGeometry, RepeatWrapping, Scene, SRGBColorSpace, Vector3, WebGLRenderer, BoxGeometry,
} from 'three';
import { PEOPLE } from '../../game/characters.ts';
import { ARENA, type Fight, type Fighter, type Prop, type Shot, type ShotKind } from '../../game/fight.ts';
import type { FloorId, ModelId } from '../../world/types.ts';
import { loadImage, loadModel, pixelated } from '../assets.ts';
import { createOptics } from '../optics.ts';
import { Rig, RIG_SIZE } from './rig.ts';

const METERS_PER_PIXEL = 0.056;
const FEET_PIXELS = 6;
const TARGET_PIXELS_HIGH = 540;
const PARTICLES = 160;

export type ArenaId = 'street' | 'campus' | 'school';
interface Arena {
  sky: string;
  floor: FloorId;
  back: FloorId;
  scenery: readonly (readonly [model: ModelId, x: number, z: number, rotation?: number])[];
  /** Objetos que se pueden recoger. */
  props: readonly ModelId[];
}

const wall = (z: number): Arena['scenery'] => Array.from({ length: 26 }, (_, i) => ['wall_1x1', -12.5 + i, z] as const);
export const ARENAS: Record<ArenaId, Arena> = {
  street: {
    sky: '#8fb2c8', floor: 'asphalt', back: 'sidewalk',
    scenery: [
      ['subwayFront_12x5', -8.4, -6.4], ['fitosFront_8x5', 2.4, -6.4], ['copiasFront_8x5', 11, -6.4], ['streetlight_1x1', -2.4, -2.6], ['streetlight_1x1', 7.4, -2.6],
      ['car3_4x2', 4.6, -1.9], ['taxi_4x2', -5.8, -1.9], ['tree_2x2', 15.6, -4],
    ],
    props: ['bin_1x1', 'cone_1x1', 'chair_1x1'],
  },
  campus: {
    sky: '#9cc4dc', floor: 'plaza', back: 'grass',
    scenery: [['ecciFacade_26x6', 2, -7], ['cactusBed_6x2', 3.6, -2.8], ['banana_2x2', -8, -2.6], ['banana_2x2', -10.4, -3.6], ['tree_2x2', 12, -3], ['railing_4x1', -4.4, -2.2]],
    props: ['bin_1x1', 'bag_1x1', 'chair_1x1'],
  },
  school: {
    sky: '#22303f', floor: 'hall', back: 'hall',
    scenery: [
      ...wall(-3.4), ['lockers_1x1', -6.4, -2.9], ['lockers_1x1', -5.4, -2.9], ['lockers_1x1', -4.4, -2.9], ['lockers_1x1', -3.4, -2.9], ['soda_1x2', 5.6, -2.7], ['sofa_3x1', 1.2, -2.7],
      ['plant1_1x1', -1.4, -2.8], ['plant4_1x1', 3.6, -2.8], ['plant5_1x1', 8.4, -2.8], ['cooler_1x1', 7, -2.8],
    ],
    props: ['bin_1x1', 'chair_1x1', 'bag_1x1'],
  },
};

const SHOT_MODEL: Partial<Record<ShotKind, ModelId>> = { alpaca: 'alpaca_1x1', alpacaDrop: 'alpaca_1x1', bottle: 'rooster_1x1', stone: 'stone_1x1', book: 'book_1x1' };

interface Particle { mesh: Mesh<BoxGeometry, MeshBasicMaterial>; velocity: Vector3; life: number; total: number; gravity: number; grow: number }

/** Copia un modelo sin la sombra por salas del mapa, que aquí no existe. */
async function copyModel(model: ModelId): Promise<Object3D> {
  const object = (await loadModel(model)).clone();
  object.traverse((child) => {
    if (!(child instanceof Mesh)) return;
    // `clone` conserva colores y texturas, pero no el shader de las salas.
    child.material = (child.material as Material).clone();
  });
  return object;
}

async function createGround(floor: FloorId, z: number, depth: number, y: number): Promise<Mesh> {
  const map = pixelated(new CanvasTexture(await loadImage(`/floors/${floor}_1.png`) as unknown as HTMLCanvasElement));
  map.colorSpace = SRGBColorSpace;
  map.wrapS = map.wrapT = RepeatWrapping;
  map.repeat.set(40, depth);
  const mesh = new Mesh(new PlaneGeometry(40, depth), new MeshLambertMaterial({ map }));
  mesh.rotation.x = -Math.PI / 2;
  mesh.position.set(0, y, z);
  mesh.receiveShadow = true;
  return mesh;
}

interface Doll { fighter: Fighter; rig: Rig; mesh: Mesh<PlaneGeometry, MeshLambertMaterial>; map: CanvasTexture; flash: number; ghosts: number }

export async function createFightView(fight: Fight, arenaId: ArenaId) {
  const arena = ARENAS[arenaId];
  const canvas = document.createElement('canvas');
  canvas.className = 'fight-canvas';
  const renderer = new WebGLRenderer({ canvas });
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = PCFShadowMap;
  const camera = new PerspectiveCamera(30, 16 / 9, 1, 60);
  const optics = createOptics();
  const scene = new Scene();
  scene.background = new Color(arena.sky);

  scene.add(new HemisphereLight(0xc5def9, 0x9a9eb5, 1.3));
  const front = new DirectionalLight(0xffedca, 1.1);
  front.position.set(3, 6, 12);
  const sun = new DirectionalLight(0xffe0a8, 2.2);
  sun.position.set(-7, 12, 7);
  sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048);
  sun.shadow.bias = -0.0004;
  Object.assign(sun.shadow.camera, { left: -13, right: 13, top: 10, bottom: -8, near: 0.1, far: 40 });
  scene.add(front, sun);
  scene.add(await createGround(arena.floor, 1.5, 7, 0), await createGround(arena.back, -8, 12, 0.01));

  const place = async ([model, x, z, rotation = 0]: Arena['scenery'][number]) => {
    const object = await copyModel(model);
    object.position.set(x, 0, z);
    object.rotation.y = (rotation * Math.PI) / 180;
    scene.add(object);
  };
  const shotModels = [...new Set(Object.values(SHOT_MODEL))];
  const [images, templates] = await Promise.all([
    Promise.all(fight.fighters.map(({ id }) => loadImage(PEOPLE[id].sprite))),
    Promise.all([...shotModels, ...arena.props].map(async (model) => [model, await copyModel(model)] as const)),
    ...arena.scenery.map(place),
  ] as const);
  const models = new Map<string, Object3D>(templates);

  const size = RIG_SIZE * METERS_PER_PIXEL;
  const dolls = fight.fighters.map((fighter, i): Doll => {
    const rig = new Rig(fighter.id, images[i]!);
    const map = pixelated(new CanvasTexture(rig.canvas));
    map.colorSpace = SRGBColorSpace;
    const geometry = new PlaneGeometry(size, size).translate(0, size / 2 - FEET_PIXELS * METERS_PER_PIXEL, 0);
    const mesh = new Mesh(geometry, new MeshLambertMaterial({ map, alphaTest: 0.4, side: DoubleSide }));
    mesh.castShadow = true;
    scene.add(mesh);
    return { fighter, rig, mesh, map, flash: 0, ghosts: 0 };
  });

  // --- Partículas ---

  const cube = new BoxGeometry(1, 1, 1);
  const particles: Particle[] = Array.from({ length: PARTICLES }, () => {
    const mesh = new Mesh(cube, new MeshBasicMaterial({ transparent: true, depthWrite: false }));
    mesh.visible = false;
    scene.add(mesh);
    return { mesh, velocity: new Vector3(), life: 0, total: 1, gravity: 0, grow: 0 };
  });
  let cursor = 0;
  const emit = (color: string, x: number, y: number, z: number, side: number, velocity: readonly [number, number, number], life: number, gravity = 0, grow = 0) => {
    const particle = particles[cursor++ % PARTICLES]!;
    particle.mesh.visible = true;
    particle.mesh.material.color.set(color);
    particle.mesh.position.set(x, y, z);
    particle.mesh.scale.setScalar(side);
    particle.mesh.rotation.z = Math.random() * 3;
    particle.velocity.set(...velocity);
    Object.assign(particle, { life, total: life, gravity, grow });
  };
  const spread = (power: number) => (Math.random() - 0.5) * power;
  let shake = 0;

  const consume = () => {
    for (const event of fight.events) {
      if (event.type === 'hit') {
        const count = event.blocked ? 6 : 8 + Math.min(event.power, 20);
        const colors = event.blocked ? ['#8fd6ff', '#dff4ff'] : ['#fff3c4', '#ffd23c', '#ff8a3c'];
        for (let i = 0; i < count; i++) emit(colors[i % colors.length]!, event.x, event.y, 0.35, 0.06 + Math.random() * 0.09, [spread(9), spread(8) + 1.5, spread(2)], 0.28, 9);
        if (!event.blocked) emit('#ffffff', event.x, event.y, 0.3, 0.3 + event.power * 0.018, [0, 0, 0], 0.09, 0, 5);
        shake = Math.max(shake, event.blocked ? 0.03 : 0.03 + event.power * 0.006);
        if (!event.blocked) {
          const doll = dolls.reduce((a, b) => (Math.abs(a.fighter.x - event.x) < Math.abs(b.fighter.x - event.x) ? a : b));
          doll.flash = 0.07;
        }
      } else if (event.type === 'blast') {
        for (let i = 0; i < 34; i++) {
          const angle = Math.random() * Math.PI * 2;
          const speed = event.radius * (1.5 + Math.random() * 2.5);
          emit(i % 3 ? event.color : '#fff6dc', event.x, event.y, 0.3, 0.12 + Math.random() * 0.22, [Math.cos(angle) * speed, Math.sin(angle) * speed + 1, spread(3)], 0.5, 5, -0.2);
        }
        emit('#ffffff', event.x, event.y, 0.25, event.radius * 0.7, [0, 0, 0], 0.12, 0, 9);
        shake = Math.max(shake, 0.08 + event.radius * 0.05);
      } else if (event.type === 'puff') for (let i = 0; i < 8; i++) emit('#d5dccb', event.x, event.y, 0.2, 0.2, [spread(2), spread(2), 0], 0.6, -0.6, 0.6);
      else if (event.type === 'dust') for (let i = 0; i < 5; i++) emit('#cbbfa6', event.x + spread(0.5), 0.08, 0.2, 0.1, [spread(2.4), Math.random() * 0.9, spread(1)], 0.35, 1, 0.3);
      else if (event.type === 'wall') {
        for (let i = 0; i < 16; i++) emit('#e8dcc0', event.x, event.y, 0.2, 0.12, [-Math.sign(event.x) * Math.random() * 6, spread(6), spread(2)], 0.45, 10);
        shake = Math.max(shake, 0.16);
      }
    }
  };

  // --- Objetos en juego ---

  const shots = new Map<number, Object3D>();
  const props = new Map<number, Object3D>();
  const spawn = (pool: Map<number, Object3D>, id: number, model: string) => {
    const known = pool.get(id);
    if (known) return known;
    const object = models.get(model)?.clone() ?? new Group();
    pool.set(id, object);
    scene.add(object);
    return object;
  };
  const sweep = (pool: Map<number, Object3D>, alive: ReadonlySet<number>) => {
    for (const [id, object] of pool) {
      if (alive.has(id)) continue;
      scene.remove(object);
      pool.delete(id);
    }
  };
  let clock = 0;

  const drawShot = (shot: Shot) => {
    if (shot.kind === 'smoke') {
      if (Math.random() < 0.8) emit(Math.random() < 0.5 ? '#dfe6d4' : '#b9c7ae', shot.x + spread(0.4), shot.y + spread(0.4), 0.15, 0.24 + Math.random() * 0.2, [shot.vx * 0.25, 0.3, 0], 0.5, -0.4, 0.5);
      return;
    }
    const object = spawn(shots, shot.id, shot.prop?.model ?? SHOT_MODEL[shot.kind]!);
    if (shot.kind === 'alpaca') {
      object.position.set(shot.x, Math.abs(Math.sin(clock * 14 + shot.id)) * 0.28, 0.25);
      object.rotation.set(0, shot.vx > 0 ? 0 : Math.PI, Math.sin(clock * 14 + shot.id) * 0.14);
      if (Math.random() < 0.3) emit('#cbbfa6', shot.x - Math.sign(shot.vx) * 0.5, 0.08, 0.2, 0.1, [spread(1), 0.6, 0], 0.3, 1);
    } else {
      object.position.set(shot.x, shot.y - (shot.kind === 'alpacaDrop' ? 0.5 : 0.25), 0.25);
      object.rotation.z = shot.kind === 'alpacaDrop' ? Math.sin(clock * 12) * 0.3 : clock * -9 * Math.sign(shot.vx || 1);
    }
  };

  const drawProp = (prop: Prop) => {
    const object = spawn(props, prop.id, prop.model);
    const holder = prop.holder && dolls.find(({ fighter }) => fighter === prop.holder);
    if (!holder) {
      object.position.set(prop.x, 0, -0.75);
      object.rotation.set(0, 0, 0);
      return;
    }
    const { fighter, rig } = holder;
    object.position.set(fighter.x + rig.hand.x * fighter.dir, fighter.y + rig.hand.y - 0.1, 0.2);
    object.rotation.set(0, fighter.dir > 0 ? 0 : Math.PI, (rig.hand.angle - 0.3) * (fighter.dir > 0 ? 1 : 1));
  };

  const look = { x: 0, y: 1.4, distance: 12 };
  const resize = () => {
    const { clientWidth, clientHeight } = canvas;
    if (!clientWidth || !clientHeight) return;
    renderer.setPixelRatio(window.devicePixelRatio);
    renderer.setSize(clientWidth, clientHeight, false);
    const factor = Math.max(1, Math.round((clientHeight * window.devicePixelRatio) / TARGET_PIXELS_HIGH));
    camera.aspect = clientWidth / clientHeight;
    camera.updateProjectionMatrix();
    optics.resize(Math.ceil((clientWidth * window.devicePixelRatio) / factor), Math.ceil((clientHeight * window.devicePixelRatio) / factor));
  };
  const observer = new ResizeObserver(resize);
  observer.observe(canvas);

  return {
    canvas,
    render(dt: number): void {
      clock += dt;
      consume();
      const frozen = fight.freeze > 0;
      for (const doll of dolls) {
        const { fighter, rig, mesh, map } = doll;
        doll.flash = Math.max(0, doll.flash - dt);
        rig.draw(fighter, frozen ? dt * 0.12 : dt, doll.flash > 0, METERS_PER_PIXEL);
        map.needsUpdate = true;
        const tremble = frozen && doll.flash > 0 ? spread(0.09) : 0;
        mesh.position.set(fighter.x + tremble, fighter.y, fighter.state === 'move' ? 0.08 : 0);
        mesh.scale.x = fighter.dir;
        mesh.visible = fighter.invulnerable <= 0 || Math.floor(clock * 24) % 3 > 0;
        if (fighter.fast > 0 && Math.random() < 0.35) emit('#ffcf4a', fighter.x + spread(0.8), fighter.y + Math.random() * 1.6, -0.1, 0.07, [0, 1.6, 0], 0.4);
        if (fighter.sabotaged && Math.random() < 0.3) emit('#d8483e', fighter.x + spread(0.8), fighter.y + 1 + Math.random(), -0.1, 0.08, [0, 1.4, 0], 0.45);
      }
      for (const { x, radius, life } of fight.clouds) {
        const visible = Math.min(radius, ARENA);
        if (Math.random() < 0.4 + visible * 0.08) emit(Math.random() < 0.5 ? '#dfe6d4' : '#aebda4', x + spread(visible * 2), 0.2 + Math.random() * 1.3, 0.4 + spread(0.8), 0.35, [spread(0.4), 0.35, 0], Math.min(life, 1.1), -0.1, 0.7);
      }
      fight.shots.forEach(drawShot);
      fight.props.forEach(drawProp);
      sweep(shots, new Set(fight.shots.map(({ id }) => id)));
      sweep(props, new Set(fight.props.map(({ id }) => id)));

      for (const particle of particles) {
        if (particle.life <= 0) continue;
        particle.life -= dt;
        particle.velocity.y -= particle.gravity * dt;
        particle.mesh.position.addScaledVector(particle.velocity, dt);
        particle.mesh.scale.setScalar(Math.max(0.01, particle.mesh.scale.x + particle.grow * dt));
        particle.mesh.material.opacity = Math.min(1, (particle.life / particle.total) * 1.6) * (particle.grow > 0 ? 0.62 : 1);
        particle.mesh.visible = particle.life > 0;
      }

      const [a, b] = fight.fighters;
      const special = fight.freeze > 0.17;
      const blend = 1 - Math.exp(-(special ? 14 : 6) * dt);
      const spanX = Math.abs(a.x - b.x);
      look.x += (Math.max(-3.4, Math.min(3.4, (a.x + b.x) / 2)) - look.x) * blend;
      look.y += (1.35 + Math.max(a.y, b.y) * 0.25 - look.y) * blend;
      look.distance += ((special ? 7.4 : Math.max(8.6, 5.8 + spanX * 0.95)) - look.distance) * blend;
      shake = Math.max(0, shake - dt * 0.6);
      camera.position.set(look.x + spread(shake), look.y + 1.15 + spread(shake), look.distance);
      camera.lookAt(look.x, look.y, 0);
      optics.render(renderer, scene, camera, look.distance, 1);
    },
    dispose(): void {
      observer.disconnect();
      scene.traverse((object) => {
        if (object instanceof Mesh) (object.material as Material).dispose();
      });
      for (const { map, mesh } of dolls) {
        map.dispose();
        mesh.geometry.dispose();
      }
      cube.dispose();
      renderer.dispose();
      renderer.forceContextLoss();
    },
  };
}
