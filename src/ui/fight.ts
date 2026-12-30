import { PEOPLE } from '../game/characters.ts';
import { type Button, Brain, Fight, type Fighter, type FighterId, KITS, MAX_HP, MAX_METER, STEP } from '../game/fight.ts';
import { type ArenaId, ARENAS, createFightView } from '../render/fight/view.ts';
import { button, h } from './dom.ts';
import { Portrait } from './portrait.ts';
import type { Screen } from './screen.ts';

const BUTTONS: Readonly<Record<string, Button>> = {
  KeyJ: 'light', KeyK: 'heavy', KeyL: 'special', KeyI: 'super', KeyU: 'grab', ShiftLeft: 'dash', ShiftRight: 'dash', Space: 'dash',
};
const HELD = ['KeyA', 'KeyD', 'KeyW', 'KeyS', 'ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'];
const DOUBLE_TAP_MS = 230;
const MAX_FRAME = 0.1;

interface Options {
  hero: FighterId;
  enemy: FighterId;
  arena: ArenaId;
  /** De 0 a 1. */
  skill: number;
  /** Se llama una sola vez, al decidirse el combate. */
  onEnd: (won: boolean) => string;
  close: () => void;
}

function createBar(fighter: Fighter, side: 'left' | 'right') {
  const [life, lag, meter] = [h('i', { className: 'life' }), h('i', { className: 'lag' }), h('i', { className: 'meter' })];
  const [wins, combo, call] = [h('span', { className: 'wins' }), h('strong', { className: 'combo' }), h('em', { className: 'call' })];
  const portrait = new Portrait(fighter.id);
  const root = h('div', { className: `fight-side ${side}` }, portrait.canvas,
    h('div', { className: 'bars' },
      h('header', {}, h('strong', {}, PEOPLE[fighter.id].name), wins),
      h('div', { className: 'bar' }, lag, life),
      h('div', { className: 'bar thin' }, meter),
      call,
    ), combo);
  let callTime = 0;
  let lagging = MAX_HP;
  return {
    root,
    say(text: string): void {
      call.textContent = text;
      callTime = 1.4;
    },
    update(dt: number): void {
      lagging = fighter.hp > lagging ? fighter.hp : Math.max(fighter.hp, lagging - dt * (fighter.state === 'hit' || fighter.state === 'fall' ? 0 : 45));
      life.style.width = `${(fighter.hp / MAX_HP) * 100}%`;
      lag.style.width = `${(lagging / MAX_HP) * 100}%`;
      meter.style.width = `${(fighter.meter / MAX_METER) * 100}%`;
      root.classList.toggle('charged', fighter.meter >= MAX_METER);
      root.classList.toggle('danger', fighter.hp < MAX_HP * 0.25);
      wins.textContent = '●'.repeat(fighter.wins) + '○'.repeat(Math.max(0, 2 - fighter.wins));
      combo.textContent = fighter.combo > 1 ? `${fighter.combo} golpes` : '';
      if ((callTime -= dt) <= 0) call.textContent = '';
    },
  };
}

export function createFight({ hero, enemy, arena, skill, onEnd, close }: Options): Screen {
  const fight = new Fight(hero, enemy, ARENAS[arena].props);
  const [self, rival] = fight.fighters;
  const brain = new Brain(skill);
  const bars = [createBar(self, 'left'), createBar(rival, 'right')] as const;
  const clock = h('strong', { className: 'fight-clock' });
  const announcement = h('div', { className: 'fight-announce' });
  const result = h('div', { className: 'fight-result', hidden: true });
  const kit = KITS[hero];
  const help = h('div', { className: 'fight-help' },
    h('span', {}, 'A D moverse · W saltar · S agacharse · atrás: bloquear · Shift: impulso'),
    h('span', {}, `J golpe · K fuerte · L ${kit.special.name} · → L ${kit.forward.name} · ↓ L ${kit.down.name} · U agarrar/lanzar · I ${kit.super.name} (barra llena)`),
  );
  const loading = h('p', { className: 'fight-loading' }, 'Preparando la pelea...');
  const root = h('div', { className: 'fight' }, loading, h('div', { className: 'fight-hud' }, bars[0].root, clock, bars[1].root), announcement, help, result);

  const keys = new Set<string>();
  let lastTap = { code: '', at: 0 };
  const onKeyDown = (event: KeyboardEvent) => {
    if (event.ctrlKey || event.metaKey || event.altKey || fight.phase === 'over') return;
    const action = BUTTONS[event.code];
    if (!action && !HELD.includes(event.code)) return;
    event.preventDefault();
    if (event.repeat) return;
    if (action) {
      fight.press(self, action);
      return;
    }
    keys.add(event.code);
    if (/A$|D$|Left|Right/.test(event.code)) {
      if (lastTap.code === event.code && event.timeStamp - lastTap.at < DOUBLE_TAP_MS) {
        readInput();
        fight.press(self, 'dash');
      }
      lastTap = { code: event.code, at: event.timeStamp };
    }
  };
  const onKeyUp = (event: KeyboardEvent) => void keys.delete(event.code);
  const onBlur = () => keys.clear();
  const readInput = () => {
    const down = (...codes: string[]) => codes.some((code) => keys.has(code));
    self.input = { x: Number(down('KeyD', 'ArrowRight')) - Number(down('KeyA', 'ArrowLeft')), up: down('KeyW', 'ArrowUp'), down: down('KeyS', 'ArrowDown') };
  };
  window.addEventListener('keydown', onKeyDown);
  window.addEventListener('keyup', onKeyUp);
  window.addEventListener('blur', onBlur);

  let request = 0;
  let disposed = false;
  let view: Awaited<ReturnType<typeof createFightView>> | null = null;

  const finish = () => {
    const won = fight.winner === self;
    result.replaceChildren(h('h2', {}, won ? '¡Ganaste!' : 'Perdiste'), h('p', {}, onEnd(won)), button('Continuar', close, 'primary'));
    result.hidden = false;
    result.querySelector('button')!.focus();
  };

  const start = async () => {
    view = await createFightView(fight, arena);
    if (disposed) {
      view.dispose();
      return;
    }
    loading.replaceWith(view.canvas);
    let last = performance.now();
    let pending = 0;
    let announced = 1.4;
    let ended = false;
    const frame = (now: number) => {
      const dt = Math.min(Math.max(now - last, 0) / 1000, MAX_FRAME);
      last = now;
      pending += dt;
      while (pending >= STEP) {
        pending -= STEP;
        readInput();
        if (fight.phase === 'fight') brain.update(fight, rival);
        fight.step();
      }
      for (const event of fight.events) {
        if (event.type === 'announce') {
          announcement.textContent = event.text;
          announced = 1.4;
        }
        if (event.type === 'call') bars[event.fighter === self ? 0 : 1].say(event.text);
      }
      view!.render(dt);
      fight.events = [];
      if ((announced -= dt) <= 0) announcement.textContent = '';
      clock.textContent = String(Math.ceil(fight.clock));
      for (const bar of bars) bar.update(dt);
      if (fight.phase === 'over' && !ended) {
        ended = true;
        finish();
      }
      request = requestAnimationFrame(frame);
    };
    request = requestAnimationFrame(frame);
  };
  start().catch((error: unknown) => {
    console.error(error);
    loading.textContent = 'No se pudo preparar la pelea. Pulsa Esc para volver.';
  });

  if (import.meta.env.DEV) Object.assign(window, { fight });

  return {
    title: `${PEOPLE[hero].name} contra ${PEOPLE[enemy].name}`,
    content: root,
    dispose: () => {
      disposed = true;
      cancelAnimationFrame(request);
      window.removeEventListener('keydown', onKeyDown);
      window.removeEventListener('keyup', onKeyUp);
      window.removeEventListener('blur', onBlur);
      view?.dispose();
    },
  };
}
