import { BackSide, Box3, Color, Fog, Mesh, MeshBasicMaterial, PCFShadowMap, Plane, Raycaster, Scene, SphereGeometry, Vector2, Vector3, WebGLRenderer } from 'three';
import { CHARACTER_IDS, CHARACTERS } from '../game/characters.ts';
import type { Point } from '../game/collision.ts';
import { boardKey } from '../game/interactions.ts';
import type { Player } from '../game/player.ts';
import type { CameraMode, Graphics } from '../game/settings.ts';
import type { Building, World } from '../world/types.ts';
import { loadDrawing, loadTexture } from './assets.ts';
import { createDust, showShafts } from './atmosphere.ts';
import { CAMERA_OFFSET, FirstPersonCamera, FollowCamera } from './camera.ts';
import { EditorOverlay } from './editorOverlay.ts';
import { attachDrawing, buildEnvironment } from './environment.ts';
import { createInterior, paint } from './interior.ts';
import { createGlows, createLighting } from './lights.ts';
import { OcclusionFader } from './occlusion.ts';
import { createOptics } from './optics.ts';
import { createPerson, PlayerSprite } from './playerSprite.ts';
import { createRealOptics, MAX_BEAMS, MAX_HALOS } from './realism/optics.ts';
import type { Realism, RealLayer } from './realism/realism.ts';
import { RoomShade } from './roomShade.ts';
import { createTraffic } from './traffic.ts';

const VOID_COLOR = 0x0f1a28;
const HORIZON_COLOR = 0xc4dbe2;
const INDOOR_FOG = new Fog(0x1b2833, 16, 60);
const OUTDOOR_FOG = new Fog(HORIZON_COLOR, 24, 58);

/** Cielo de la vista a pie; acompaña a la cámara. */
function createSky(): Mesh {
  const map = paint(256, 128, (c) => {
    const air = c.createLinearGradient(0, 0, 0, 66);
    air.addColorStop(0, '#5f9fcb');
    air.addColorStop(1, '#c4dbe2');
    c.fillStyle = air;
    c.fillRect(0, 0, 256, 128);
    c.fillStyle = '#f2f5ee';
    for (let i = 0; i < 9; i++) {
      const [x, y, width] = [(i * 61) % 232, 26 + ((i * 17) % 28), 12 + ((i * 7) % 14)];
      c.fillRect(x, y, width, 2);
      c.fillRect(x + 3, y - 2, width - 7, 2);
    }
  });
  const sky = new Mesh(new SphereGeometry(62, 24, 16), new MeshBasicMaterial({ map, side: BackSide, fog: false, depthWrite: false }));
  sky.renderOrder = -1;
  sky.visible = false;
  sky.raycast = () => {};
  return sky;
}

export type View = Awaited<ReturnType<typeof createView>>;

export interface Hit {
  /** ID del objeto tocado y nombres de sus nodos, de dentro hacia fuera. */
  id: string;
  nodes: string[];
  x: number;
  z: number;
}

type Boards = Readonly<Record<string, string>>;

async function buildFloor(world: World, boards: Boards) {
  const [environment, interior, people, traffic] = await Promise.all([
    buildEnvironment(world), createInterior(world), Promise.all(world.npcs.map(createPerson)), createTraffic(world),
  ]);
  const glows = createGlows(world);
  environment.root.add(interior.group, glows.group, traffic.group, ...people.map(({ mesh }) => mesh));
  await Promise.all(
    world.placements
      .filter(({ model }) => model === 'wall_board_4x1')
      .map(async (board) => {
        const image = boards[boardKey(world, board)];
        const object = environment.root.children.find(({ name }) => name === board.id);
        if (image && object) attachDrawing(object, await loadDrawing(image));
      }),
  );
  const indoor = world.rooms.some(({ open }) => !open);
  const windows = world.placements.filter(({ kind, model }) => kind === 'wall' && model === 'wall_window_2x1');
  return { ...environment, world, windows, layer: null as RealLayer | null, interior, indoor, people, glows, traffic, fader: new OcclusionFader(environment.objects), shade: new RoomShade(world) };
}

/** `boards` se consulta en cada reconstrucción: debe reflejar siempre lo último dibujado. */
export async function createView(canvas: HTMLCanvasElement, building: Building, player: Player, boards: () => Boards) {
  const [characterTextures, builtFloors] = await Promise.all([
    Promise.all(CHARACTER_IDS.map(async (id) => [id, await loadTexture(CHARACTERS[id].sprite)] as const)),
    Promise.all([...building.floors].map(async ([id, world]) => [id, await buildFloor(world, boards())] as const)),
  ]);
  const floors = new Map(builtFloors);

  const renderer = new WebGLRenderer({ canvas });
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = PCFShadowMap;

  const sprite = new PlayerSprite(new Map(characterTextures), player.character);
  const scene = new Scene();
  scene.background = new Color(VOID_COLOR);
  const lighting = createLighting();
  const sky = createSky();
  const dust = createDust();
  const overlay = new EditorOverlay();
  scene.add(...[...floors.values()].map(({ root }) => root), lighting.group, sky, sprite.mesh, dust.points, overlay.group);

  const follow = new FollowCamera(player.x, player.z);
  const eyes = new FirstPersonCamera();
  const optics = createOptics();
  const realOptics = createRealOptics(lighting.sun);
  const resize = () => {
    optics.resize(...follow.resize(renderer));
    realOptics.resize(renderer.domElement.width, renderer.domElement.height);
    eyes.resize(follow.camera.aspect);
  };
  window.addEventListener('resize', resize);
  resize();

  let focus: Point | null = null;
  let mode: CameraMode = 'top';
  /** El editor siempre trabaja desde arriba. */
  const onFoot = () => mode === 'first' && focus === null;

  let realism: Realism | null = null;
  let graphics: Graphics = 'classic';
  let time = 0;
  /** El editor se queda con los gráficos clásicos: muestran los muebles sin adornos. */
  const isReal = () => graphics === 'real' && focus === null;

  /** Enciende o apaga la capa realista del piso actual. */
  const showLayer = (): void => {
    const floor = floors.get(player.floor)!;
    const real = isReal() ? realism : null;
    if (real || floor.layer) {
      // Los objetos atenuados deben soltar su material antes de cambiarlo.
      floor.fader.dispose();
      if (real) floor.layer ??= real.createLayer(player.floor, floor.world, floor.root);
      floor.layer!.setActive(real !== null, onFoot());
      floor.fader = new OcclusionFader(floor.objects);
    }
    showShafts(!real);
    scene.environment = real ? real.reflections[floor.indoor ? 'indoor' : 'outdoor'] : null;
    scene.environmentIntensity = floor.indoor ? 0.45 : 0.6;
  };

  /** Lo que ilumina el aire cerca de un punto: ventanas de salas a la vista y luces propias. */
  const airAround = ({ x, z }: Point) => {
    const { windows, shade, glows, indoor } = floors.get(player.floor)!;
    const near = <T extends { x: number; z: number }>(items: readonly T[], limit: number) =>
      items.map((item) => ({ item, distance: Math.hypot(item.x - x, item.z - z) })).filter(({ distance }) => distance < 26)
        .sort((a, b) => a.distance - b.distance).slice(0, limit).map(({ item }) => item);
    return {
      indoor,
      beams: near(windows, MAX_BEAMS).map((window) => ({ x: window.x, z: window.z, strength: shade.visibility(window.room) })),
      halos: near(glows.lights.map(({ position, color, intensity }) => ({ x: position.x, y: position.y, z: position.z, color, strength: intensity })), MAX_HALOS),
    };
  };

  const showFloor = (): void => {
    for (const [id, { root }] of floors) root.visible = id === player.floor;
    const { shade, interior, indoor, objects } = floors.get(player.floor)!;
    const walking = onFoot();
    interior.group.visible = walking;
    for (const { object, aerial } of objects) if (aerial) object.visible = !walking;
    sprite.mesh.visible = !walking;
    sky.visible = walking && !indoor;
    scene.fog = walking ? (indoor ? INDOOR_FOG : OUTDOOR_FOG) : null;
    lighting.setPlace(indoor, isReal());
    showLayer();
    shade.update(player, Infinity);
    // A pie ya son los muros los que esconden las salas.
    shade.setRevealed(focus !== null || walking);
    shade.activate();
  };

  /** Muestra el piso del jugador y centra la cámara en él. */
  const setPlayer = (next: Player): void => {
    player = next;
    showFloor();
    follow.jumpTo(next.x, next.z);
    eyes.face(next.facing);
  };
  setPlayer(player);

  const raycaster = new Raycaster();
  const ground = new Plane(new Vector3(0, 1, 0), 0);
  const aim = (clientX: number, clientY: number) => {
    raycaster.setFromCamera(
      new Vector2((clientX / window.innerWidth) * 2 - 1, 1 - (clientY / window.innerHeight) * 2),
      follow.camera,
    );
  };

  return {
    setPlayer,
    /** La primera vez descarga las texturas; si falla, los gráficos no cambian. */
    async setGraphics(next: Graphics): Promise<void> {
      if (next === 'real' && !realism) {
        const { loadRealism } = await import('./realism/realism.ts');
        const surroundings = new Scene();
        const dome = createSky();
        dome.visible = true;
        surroundings.add(dome);
        realism = await loadRealism(renderer, surroundings);
      }
      graphics = next;
      realOptics.setEnabled(next === 'real');
      showFloor();
    },
    setMode(next: CameraMode): void {
      mode = next;
      eyes.face(player.facing);
      showFloor();
    },
    /** Dirección de la mirada en primera persona; null desde arriba. */
    get look(): Point | null {
      return onFoot() ? eyes.direction : null;
    },
    turn: (right: number, down: number) => eyes.turn(right, down),
    /** Píxeles de la ventana donde va el aviso de interacción. */
    promptPosition(): { left: number; top: number } {
      if (onFoot()) return { left: window.innerWidth / 2, top: window.innerHeight * 0.6 };
      const point = new Vector3(player.x, player.y, player.z + 0.35).project(follow.camera);
      return { left: ((point.x + 1) / 2) * window.innerWidth, top: ((1 - point.y) / 2) * window.innerHeight };
    },
    async setDrawing(boardId: string, dataUrl: string): Promise<void> {
      const map = await loadDrawing(dataUrl);
      const floor = floors.get(player.floor)!;
      const board = floor.root.children.find(({ name }) => name === boardId);
      if (!board) return;
      attachDrawing(board, map);
      floor.fader.dispose();
      floor.fader = new OcclusionFader(floor.objects);
    },
    render(dt: number): void {
      const { objects, people, fader, shade, glows, traffic } = floors.get(player.floor)!;
      traffic.update();
      const { x, z } = focus ?? player;
      const walking = onFoot();
      sprite.update(player);
      shade.update(player, dt);
      glows.update((room) => shade.visibility(room));
      for (const { object, room } of objects) if (room !== null) object.visible = shade.visibility(room) > 0;
      for (const { npc, mesh, update } of people) {
        mesh.visible = shade.visibility(npc.room) > 0 && npc.person !== player.character;
        update(walking ? player : null);
      }
      fader.update(focus || walking ? null : player, dt);
      follow.update(x, z, dt);
      lighting.follow(x, z);
      dust.update({ x, z }, dt);
      if (walking) {
        eyes.update(player);
        sky.position.copy(eyes.camera.position);
      }
      const camera = walking ? eyes.camera : follow.camera;
      if (isReal()) {
        time += dt;
        realism!.setTime(time);
        realOptics.render(renderer, scene, camera, airAround({ x, z }));
      } else if (walking) optics.render(renderer, scene, camera, 0, 0);
      else optics.render(renderer, scene, camera, CAMERA_OFFSET.length(), focus ? 0 : 1);
    },

    /** Herramientas del editor de mapas. */
    editing: {
      overlay,
      setZoom: (zoom: number) => follow.setZoom(zoom),
      /** La cámara sigue a `point` y se ve todo el piso; con null vuelve al jugador. */
      setFocus(point: Point | null): void {
        focus = point;
        showFloor();
      },
      /** Vuelve a construir un piso después de modificar el edificio. */
      async rebuild(id: string): Promise<void> {
        const next = await buildFloor(building.floors.get(id)!, boards());
        const previous = floors.get(id)!;
        floors.set(id, next);
        scene.add(next.root);
        scene.remove(previous.root);
        previous.dispose();
        previous.layer?.dispose();
        previous.interior.dispose();
        previous.fader.dispose();
        previous.shade.dispose();
        showFloor();
      },
      /** Oculta un objeto mientras se arrastra su copia. */
      setObjectShown(id: string, shown: boolean): void {
        const object = floors.get(player.floor)!.root.children.find(({ name }) => name === id);
        object?.traverse((child) => child.layers.set(shown ? 0 : 1));
      },
      boxOf(id: string): Box3 | null {
        const object = floors.get(player.floor)!.root.children.find(({ name }) => name === id);
        return object ? new Box3().setFromObject(object) : null;
      },
      groundAt(clientX: number, clientY: number): Point {
        aim(clientX, clientY);
        const { x, z } = raycaster.ray.intersectPlane(ground, new Vector3())!;
        return { x, z };
      },
      pick(clientX: number, clientY: number): Hit | null {
        aim(clientX, clientY);
        const { root } = floors.get(player.floor)!;
        const hit = raycaster.intersectObjects(root.children, true)[0];
        if (!hit) return null;
        const nodes: string[] = [];
        let object = hit.object;
        for (; object.parent && object.parent !== root; object = object.parent) nodes.push(object.name);
        return { id: object.name, nodes, x: hit.point.x, z: hit.point.z };
      },
    },
  };
}
