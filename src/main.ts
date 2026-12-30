import { createInput } from './game/input.ts';
import { nearbyInteraction } from './game/interactions.ts';
import { roomAt } from './game/location.ts';
import { Player } from './game/player.ts';
import { Progress } from './game/progress.ts';
import { moveAndSlide } from './game/collision.ts';
import { callBus, dismissBus, updateTraffic } from './game/traffic.ts';
import { updateWalkers, towards } from './game/walkers.ts';
import { type CameraMode, type Graphics, loadCameraMode, loadGraphics, saveCameraMode, saveGraphics } from './game/settings.ts';
import { university } from './maps/university.ts';
import { createView } from './render/view.ts';
import { createActions } from './ui/actions.ts';
import { Dialogue } from './ui/dialogue.ts';
import { Hud } from './ui/hud.ts';
import { createMouseLook } from './ui/mouseLook.ts';
import { createOptionsMenu } from './ui/optionsMenu.ts';
import { ScreenHost } from './ui/screen.ts';
import { money } from './game/items.ts';
import { compileBuilding } from './world/compile.ts';
import type { Location } from './world/types.ts';

const MAX_FRAME_SECONDS = 0.1;
const FADE_SECONDS = 0.3;
const TUMBLE_SECONDS = 0.7;
const CLINIC_COST = 500;
const NOWHERE = { x: -9999, z: -9999 };
/** Giro con las flechas, en radianes por segundo. */
const TURN_SPEED = 2.4;

async function start(hud: Hud): Promise<void> {
  const canvas = document.querySelector<HTMLCanvasElement>('#game')!;
  const building = compileBuilding(university);
  const progress = new Progress();
  let player = new Player(building, progress.state.character);
  let travel: { to: Location; remaining: number; then?: () => void } | null = null;
  let riding = false;
  let crash: { vx: number; vz: number; time: number } | null = null;
  const readInput = createInput();
  const view = await createView(canvas, building, player, () => progress.state.boards);

  const screens = new ScreenHost();
  const dialogue = new Dialogue();
  const editor = import.meta.env.DEV
    ? new (await import('./editor/editor.ts')).Editor(canvas, university, building, view, () => player)
    : null;
  const busy = () => travel !== null || riding || crash !== null || dialogue.isOpen() || screens.isOpen() || editor?.isActive() === true;

  let cameraMode = loadCameraMode();
  const setCameraMode = (mode: CameraMode) => {
    cameraMode = mode;
    view.setMode(mode);
    hud.setCameraMode(mode);
  };
  setCameraMode(cameraMode);
  let graphics: Graphics = 'classic';
  const setGraphics = async (next: Graphics) => {
    await view.setGraphics(next);
    graphics = next;
  };
  if (loadGraphics() === 'real') setGraphics('real').catch((error: unknown) => console.error('No se pudo activar el modo realista.', error));

  const menu = createOptionsMenu({
    currentCharacter: () => player.character,
    startGame: (character) => {
      progress.restart(character);
      player = new Player(building, character);
      view.setPlayer(player);
    },
    resetGame: () => {
      progress.reset();
      player = new Player(building, player.character);
      view.setPlayer(player);
      for (const id of building.floors.keys()) void view.editing.rebuild(id);
    },
    cameraMode: () => cameraMode,
    setCameraMode: (mode) => {
      setCameraMode(mode);
      saveCameraMode(mode);
    },
    graphics: () => graphics,
    setGraphics: async (next) => {
      await setGraphics(next);
      saveGraphics(next);
    },
    canOpen: () => !busy(),
  });
  const paused = () => busy() || menu.isOpen();
  const mouseLook = createMouseLook(canvas, view.turn, menu.open);
  const interactionAhead = () => nearbyInteraction(player.world, player, view.look ?? undefined);

  const rideBus = async (stop: { x: number; z: number }) => {
    const { world } = player;
    const to = world.portals.find(({ id }) => id === 'bus')?.to;
    if (!to) return;
    riding = true;
    await callBus(world, stop);
    travel = { to, remaining: FADE_SECONDS, then: () => dismissBus(world) };
    riding = false;
    hud.setFade(true);
  };

  /** Tras un atropello se despierta en la parada de bus del mismo lugar. */
  const recover = () => {
    const away = player.world.portals.find(({ id }) => id === 'bus')!.to;
    const back = building.floors.get(away.floor)!.portals.find(({ id }) => id === 'bus')!.to;
    crash = null;
    travel = {
      to: back,
      remaining: FADE_SECONDS,
      then: () => {
        const paid = Math.min(CLINIC_COST, progress.state.money);
        progress.update((state) => { state.money -= paid; });
        void dialogue.talk(player.character, ['Me atropellaron... ¿quién me trajo hasta la parada?', `Curitas y suero: ${money(paid)}. La próxima cruzo por el paso peatonal.`]);
      },
    };
    hud.setFade(true);
  };

  const actions = createActions({
    progress, dialogue, screens,
    rideBus: (stop) => void rideBus(stop),
    player: () => player,
    onDrawing: (boardId, dataUrl) => void view.setDrawing(boardId, dataUrl),
  });

  window.addEventListener('keydown', (event) => {
    if (event.repeat || event.ctrlKey || event.metaKey || event.altKey) return;
    if (event.code === 'F2' && editor && (editor.isActive() || !paused())) {
      event.preventDefault();
      editor.toggle();
      return;
    }
    if (paused()) return;
    if (event.code === 'KeyI') void actions.openBackpack();
    if (event.code !== 'KeyE') return;
    const interaction = interactionAhead();
    if (!interaction) return;
    event.preventDefault();
    void actions.run(interaction);
  });

  /** Mueve al jugador; en primera persona, los ejes dependen de hacia dónde mira. */
  const walk = (dt: number) => {
    const axes = readInput(view.look !== null);
    if (!view.look) {
      player.update(axes, dt);
      return;
    }
    view.turn(axes.turn * TURN_SPEED * dt, 0);
    const { x, z } = view.look;
    player.update({ x: -x * axes.z - z * axes.x, z: -z * axes.z + x * axes.x }, dt);
    player.facing = towards(x, z);
  };

  const update = (dt: number) => {
    if (travel) {
      travel.remaining -= dt;
      if (travel.remaining > 0) return;
      player.goTo(travel.to);
      const { then } = travel;
      travel = null;
      view.setPlayer(player);
      hud.setFade(false);
      then?.();
      return;
    }
    if (crash) {
      crash.time += dt;
      player.tumble = Math.min(crash.time / TUMBLE_SECONDS, 1);
      moveAndSlide(player, crash.vx * dt, crash.vz * dt, player.world.colliders);
      if (crash.time >= TUMBLE_SECONDS) recover();
      return;
    }
    if (paused()) return;
    walk(dt);
    const { portal } = player;
    if (!portal) return;
    travel = { to: portal.to, remaining: FADE_SECONDS };
    hud.setFade(true);
  };

  let last = performance.now();
  const frame = (now: number) => {
    const dt = Math.min(Math.max(now - last, 0) / 1000, MAX_FRAME_SECONDS);
    last = now;
    update(dt);
    // Cambiar de piso no suelta el ratón.
    mouseLook.setActive(cameraMode === 'first' && (travel !== null || crash !== null || !paused()));
    // Las conversaciones detienen al jugador, pero no al resto de la escuela.
    if (!screens.isOpen() && !menu.isOpen() && !editor?.isActive()) {
      updateWalkers(player.world, player, dt);
      const car = updateTraffic(player.world, paused() ? NOWHERE : player, dt);
      if (car) crash = { vx: Math.cos(car.heading) * car.speed * 0.7, vz: Math.sin(car.heading) * car.speed * 0.7, time: 0 };
    }
    if (editor?.isActive()) editor.update(dt);
    const room = roomAt(player.world, player);
    hud.setLocation(room && `${player.world.name} · ${room.name}`);
    const boost = player.boostLeft > 0 ? ` · Energía ${Math.ceil(player.boostLeft)} s` : '';
    hud.setStatus(money(progress.state.money) + boost);
    // La pantalla abierta tapa el juego: no hace falta dibujarlo.
    if (!screens.isOpen()) view.render(dt);
    const interaction = paused() ? null : interactionAhead();
    hud.setPrompt(interaction?.label ?? null, view.promptPosition());
    requestAnimationFrame(frame);
  };
  requestAnimationFrame(frame);
  hud.ready();

  if (import.meta.env.DEV) {
    const rpg = {
      building, progress, editor, view,
      get player() {
        return player;
      },
    };
    Object.assign(window, { rpg });
  }
}

const hud = new Hud();
start(hud).catch((error: unknown) => {
  console.error(error);
  hud.fail('No se pudo cargar el juego. Revisa la consola.');
});
