/** Reglas del combate, sin dibujo. Distancias en metros y tiempos en segundos; avanza en pasos fijos. */
export const STEP = 1 / 60;
export const ARENA = 7;
export const MAX_HP = 100;
export const MAX_METER = 100;
const GRAVITY = 26;
const WALK = 3.4;
const JUMP = 9.6;
const BODY = 0.42;
const ROUND_SECONDS = 75;
const ROUNDS_TO_WIN = 2;
const BUFFER = 0.16;

export type FighterId = 'player' | 'marquito' | 'red' | 'purple' | 'piedrero' | 'rebelde';
export type Button = 'light' | 'heavy' | 'special' | 'super' | 'grab' | 'dash';
export type PoseName =
  | 'jab' | 'cross' | 'hook' | 'kick' | 'sweep' | 'lowJab' | 'airKick' | 'airPunch' | 'uppercut' | 'rush' | 'throw' | 'cast' | 'drink' | 'sabotage' | 'swing' | 'burst';

export interface Move {
  name: string;
  pose: PoseName;
  startup: number;
  active: number;
  recovery: number;
  damage: number;
  reach: number;
  /** Alturas que alcanza el golpe. */
  height: readonly [number, number];
  knock: readonly [x: number, y: number];
  stun: number;
  /** Avance durante el arranque y el golpe. */
  lunge?: number;
  /** Derriba al rival. */
  fells?: boolean;
  /** Se bloquea solo agachado. */
  low?: boolean;
  meter?: number;
  /** Lo que ocurre al empezar la parte activa. */
  effect?: (fight: Fight, self: Fighter) => void;
}

export type ShotKind = 'smoke' | 'bottle' | 'alpaca' | 'alpacaDrop' | 'stone' | 'book' | 'prop';
export interface Shot {
  id: number;
  kind: ShotKind;
  owner: Fighter;
  x: number;
  y: number;
  vx: number;
  vy: number;
  gravity: number;
  radius: number;
  damage: number;
  knock: readonly [number, number];
  stun: number;
  fells: boolean;
  life: number;
  /** Radio de la explosión al chocar. */
  blast: number;
  prop?: Prop;
}

export interface Cloud { id: number; owner: Fighter; x: number; radius: number; life: number }
export interface Prop { id: number; model: string; x: number; uses: number; weight: number; holder: Fighter | null }

export type FightEvent =
  | { type: 'hit'; x: number; y: number; power: number; blocked: boolean }
  | { type: 'blast'; x: number; y: number; radius: number; color: string }
  | { type: 'puff' | 'dust' | 'wall'; x: number; y: number }
  | { type: 'call'; text: string; fighter: Fighter }
  | { type: 'announce'; text: string };

export interface Input {
  x: number;
  up: boolean;
  down: boolean;
}

export type State = 'idle' | 'walk' | 'crouch' | 'jump' | 'dash' | 'move' | 'block' | 'hit' | 'fall' | 'down' | 'rise' | 'ko' | 'win';

export interface Fighter {
  id: FighterId;
  x: number;
  y: number;
  vx: number;
  vy: number;
  dir: 1 | -1;
  hp: number;
  meter: number;
  wins: number;
  state: State;
  time: number;
  stun: number;
  move: Move | null;
  /** El golpe actual ya tocó al rival. */
  landed: boolean;
  fired: boolean;
  chain: number;
  combo: number;
  comboTime: number;
  input: Input;
  buffered: { button: Button; time: number } | null;
  /** Segundos que quedan de cada estado. */
  fast: number;
  slow: number;
  invulnerable: number;
  power: number;
  sabotaged: boolean;
  held: Prop | null;
}

const strike = (name: string, pose: PoseName, startup: number, active: number, recovery: number, damage: number, reach: number, extra: Partial<Move> = {}): Move =>
  ({ name, pose, startup, active, recovery, damage, reach, height: [0.7, 1.7], knock: [2.6, 0], stun: 0.3, ...extra });

const LIGHTS = [
  strike('Jab', 'jab', 0.07, 0.05, 0.12, 4, 1.15),
  strike('Directo', 'cross', 0.08, 0.05, 0.14, 5, 1.25, { lunge: 2 }),
  strike('Gancho', 'hook', 0.1, 0.06, 0.2, 7, 1.15, { lunge: 2.5, knock: [4, 0], stun: 0.38 }),
];
const HEAVY = strike('Patada', 'kick', 0.15, 0.07, 0.24, 11, 1.5, { lunge: 2.2, knock: [5.5, 0], stun: 0.42 });
const LAUNCHER = strike('Gancho al aire', 'uppercut', 0.11, 0.08, 0.32, 10, 1.1, { knock: [2.2, 9], height: [0.6, 2.6], stun: 0.6, fells: true });
const SWEEP = strike('Barrida', 'sweep', 0.13, 0.07, 0.28, 8, 1.4, { height: [0, 0.6], knock: [2.4, 3.4], fells: true, low: true });
const LOW = strike('Golpe bajo', 'lowJab', 0.07, 0.05, 0.13, 4, 1.15, { height: [0.2, 1.1] });
const AIR_LIGHT = strike('Golpe aéreo', 'airPunch', 0.06, 0.2, 0.1, 6, 1.05, { height: [-0.8, 1.2] });
const AIR_HEAVY = strike('Patada aérea', 'airKick', 0.1, 0.22, 0.12, 10, 1.25, { height: [-1, 1], knock: [4.5, 0], stun: 0.45 });
const SWING = strike('¡Con lo que haya!', 'swing', 0.17, 0.08, 0.28, 16, 1.7, { lunge: 2, knock: [6.5, 3.5], fells: true });
const TOSS: Move = strike('Lanzar', 'throw', 0.14, 0.04, 0.2, 0, 0, { effect: (fight, self) => fight.tossProp(self) });
const PUNCH_ONLY = strike('Puñetazo con rencor', 'hook', 0.12, 0.08, 0.2, 13, 1.35, { lunge: 5, knock: [6, 0], stun: 0.45 });

interface Kit { special: Move; forward: Move; down: Move; super: Move }

const cast = (name: string, pose: PoseName, startup: number, recovery: number, effect: NonNullable<Move['effect']>, meter = 0): Move =>
  strike(name, pose, startup, 0.05, recovery, 0, 0, { effect, meter });

export const KITS: Record<FighterId, Kit> = {
  player: {
    special: cast('Botellazo Rooster', 'throw', 0.2, 0.26, (f, s) => f.shoot(s, 'bottle', { vx: 6.5, vy: 4.4, gravity: 14, damage: 12, blast: 1.3, knock: [4.5, 5], fells: true })),
    forward: strike('Subidón', 'rush', 0.12, 0.18, 0.26, 12, 1.2, { lunge: 11, knock: [6, 0], stun: 0.45 }),
    down: cast('Trago de Rooster', 'drink', 0.45, 0.15, (_f, s) => { s.fast = 6; }),
    super: cast('Explosión de cafeína', 'burst', 0.4, 0.5, (f, s) => { s.fast = 8; f.explode(s, s.x + s.dir * 0.6, 1, 3.4, 34, '#ffcf4a'); }, MAX_METER),
  },
  purple: {
    special: cast('Bocanada', 'cast', 0.22, 0.24, (f, s) => f.shoot(s, 'smoke', { vx: 4.4, damage: 10, radius: 0.5, life: 2.2 })),
    forward: strike('Calada voladora', 'airKick', 0.14, 0.2, 0.26, 12, 1.35, { lunge: 9, knock: [5.5, 3], fells: true }),
    down: cast('Cortina de humo', 'cast', 0.25, 0.2, (f, s) => { f.cloud(s, s.x, 1.8, 5); s.hp = Math.min(MAX_HP, s.hp + 4); }),
    super: cast('Hotbox', 'burst', 0.4, 0.4, (f, s) => { f.cloud(s, 0, ARENA + 2, 6); f.explode(s, s.x + s.dir * 1.2, 1, 3, 22, '#b9d8b0'); }, MAX_METER),
  },
  marquito: {
    special: cast('Autosabotaje', 'sabotage', 0.5, 0.25, (f, s) => f.sabotage(s)),
    forward: strike('Embestida torpe', 'rush', 0.16, 0.16, 0.34, 11, 1.1, { lunge: 9, knock: [5, 2], fells: true }),
    down: cast('Autosabotaje', 'sabotage', 0.5, 0.25, (f, s) => f.sabotage(s)),
    super: strike('Crisis existencial', 'burst', 0.3, 0.3, 0.45, 32, 1.9, { lunge: 9, knock: [9, 7], fells: true, height: [0, 2.6], meter: MAX_METER }),
  },
  red: {
    special: cast('¡Ataca, alpaca!', 'cast', 0.24, 0.24, (f, s) => f.shoot(s, 'alpaca', { x: s.x - s.dir * 1.6, y: 0.6, vx: 8.5, damage: 12, radius: 0.6, knock: [5.5, 4], fells: true })),
    forward: strike('Escupitajo de alpaca', 'rush', 0.13, 0.14, 0.26, 11, 1.5, { lunge: 7, knock: [5, 0], stun: 0.5 }),
    down: cast('Alpaca del cielo', 'cast', 0.28, 0.24, (f, s) => f.shoot(s, 'alpacaDrop', { x: f.rival(s).x, y: 6.5, vx: 0, vy: -2, gravity: 16, damage: 13, radius: 0.7, knock: [2, 6], fells: true, blast: 1 })),
    super: cast('Estampida andina', 'burst', 0.4, 0.6, (f, s) => {
      for (let i = 0; i < 6; i++) f.shoot(s, 'alpaca', { x: s.x - s.dir * (2 + i * 1.5), y: 0.6, vx: 11, damage: 7, radius: 0.6, knock: [4, 3], stun: 0.45 });
    }, MAX_METER),
  },
  piedrero: {
    special: cast('¡Tome, pues!', 'throw', 0.26, 0.3, (f, s) => f.shoot(s, 'stone', { vx: 7.5, vy: 2.6, gravity: 9, damage: 9, radius: 0.25 })),
    forward: strike('¿Una monedita?', 'rush', 0.22, 0.14, 0.34, 11, 1.2, { lunge: 8, knock: [4, 0], stun: 0.5 }),
    down: cast('Reserva secreta', 'drink', 0.6, 0.2, (_f, s) => { s.hp = Math.min(MAX_HP, s.hp + 6); }),
    super: cast('Lluvia de piedras', 'burst', 0.45, 0.5, (f, s) => {
      for (let i = 0; i < 6; i++) f.shoot(s, 'stone', { y: 5 + i * 0.9, x: s.x + s.dir * (1.4 + i * 0.9), vx: 0, vy: -2, gravity: 14, damage: 7, radius: 0.35 });
    }, MAX_METER),
  },
  rebelde: {
    special: cast('Libro de Cálculo', 'throw', 0.22, 0.28, (f, s) => f.shoot(s, 'book', { vx: 8.5, vy: 1.4, gravity: 5, damage: 9, radius: 0.3 })),
    forward: strike('Choque de matrícula', 'airKick', 0.18, 0.18, 0.3, 12, 1.3, { lunge: 9, knock: [5.5, 3], fells: true }),
    down: cast('Segundo aire', 'drink', 0.5, 0.2, (_f, s) => { s.fast = 5; }),
    super: strike('Novatada', 'burst', 0.35, 0.3, 0.5, 30, 1.8, { lunge: 9, knock: [8, 7], fells: true, height: [0, 2.6], meter: MAX_METER }),
  },
};

const createFighter = (id: FighterId): Fighter => ({
  id, x: 0, y: 0, vx: 0, vy: 0, dir: 1, hp: MAX_HP, meter: 0, wins: 0, state: 'idle', time: 0, stun: 0, move: null, landed: false, fired: false, chain: 0, combo: 0, comboTime: 0,
  input: { x: 0, up: false, down: false }, buffered: null, fast: 0, slow: 0, invulnerable: 0, power: 1, sabotaged: false, held: null,
});

export class Fight {
  readonly fighters: readonly [Fighter, Fighter];
  shots: Shot[] = [];
  clouds: Cloud[] = [];
  props: Prop[] = [];
  events: FightEvent[] = [];
  phase: 'intro' | 'fight' | 'round-end' | 'over' = 'intro';
  phaseTime = 0;
  clock = ROUND_SECONDS;
  round = 1;
  /** Pausa breve al impactar. */
  freeze = 0;
  winner: Fighter | null = null;
  private nextId = 1;
  private readonly propModels: readonly string[];

  constructor(left: FighterId, right: FighterId, propModels: readonly string[]) {
    this.fighters = [createFighter(left), createFighter(right)];
    this.propModels = propModels;
    this.startRound();
  }

  rival = (self: Fighter): Fighter => (self === this.fighters[0] ? this.fighters[1] : this.fighters[0]);

  press(self: Fighter, button: Button): void {
    self.buffered = { button, time: BUFFER };
  }

  step(): void {
    if (this.freeze > 0) {
      this.freeze -= STEP;
      return;
    }
    this.phaseTime += STEP;
    if (this.phase === 'intro' && this.phaseTime > 1.5) {
      this.setPhase('fight');
      this.events.push({ type: 'announce', text: '¡A pelear!' });
    }
    if (this.phase === 'fight') {
      this.clock = Math.max(0, this.clock - STEP);
      if (this.clock === 0) this.endRound();
    }
    if (this.phase === 'round-end' && this.phaseTime > 2.8) {
      if (this.winner) this.setPhase('over');
      else {
        this.round++;
        this.startRound();
      }
    }
    for (const fighter of this.fighters) this.updateFighter(fighter);
    this.separate();
    this.updateShots();
    for (const cloud of this.clouds) {
      cloud.life -= STEP;
      const enemy = this.rival(cloud.owner);
      if (Math.abs(enemy.x - cloud.x) < cloud.radius) enemy.slow = Math.max(enemy.slow, 0.2);
    }
    this.clouds = this.clouds.filter(({ life }) => life > 0);
  }

  // --- Efectos que usan los movimientos ---

  shoot(owner: Fighter, kind: ShotKind, options: Partial<Shot>): void {
    this.shots.push({
      id: this.nextId++, kind, owner, x: owner.x + owner.dir * 0.7, y: owner.y + 1.2, vy: 0, gravity: 0, radius: 0.35, damage: 8, stun: 0.4, fells: false, life: 3, blast: 0,
      ...options, vx: (options.vx ?? 0) * owner.dir, knock: options.knock ?? [3.5, 0],
    });
  }

  cloud(owner: Fighter, x: number, radius: number, life: number): void {
    this.clouds.push({ id: this.nextId++, owner, x, radius, life });
  }

  explode(owner: Fighter, x: number, y: number, radius: number, damage: number, color: string): void {
    this.events.push({ type: 'blast', x, y, radius, color });
    const enemy = this.rival(owner);
    if (Math.hypot(enemy.x - x, (enemy.y + 0.9 - y) * 0.6) < radius) {
      this.hurt(owner, enemy, { damage, knock: [6, 7], stun: 0.6, fells: true, low: false }, Math.sign(enemy.x - x) || owner.dir);
    }
  }

  /** Pierde vida y el resto de especiales a cambio de pegar mucho más fuerte. */
  sabotage(self: Fighter): void {
    self.hp = Math.max(1, self.hp - 22);
    self.sabotaged = true;
    self.power = 1.6;
    self.meter = Math.min(MAX_METER, self.meter + 40);
    this.events.push({ type: 'hit', x: self.x, y: 1.5, power: 12, blocked: false }, { type: 'call', text: 'Ahora solo pega', fighter: self });
  }

  tossProp(self: Fighter): void {
    const prop = self.held;
    if (!prop) return;
    self.held = null;
    prop.holder = null;
    this.props = this.props.filter((other) => other !== prop);
    this.shoot(self, 'prop', { vx: 9 - prop.weight * 2, vy: 2.6, gravity: 11, y: 1.7, damage: 12 + prop.weight * 6, radius: 0.45, knock: [6, 4.5], fells: true, prop });
  }

  // --- Ronda ---

  private setPhase(phase: Fight['phase']): void {
    this.phase = phase;
    this.phaseTime = 0;
  }

  private startRound(): void {
    this.fighters.forEach((fighter, i) => {
      const { id, wins, meter } = fighter;
      Object.assign(fighter, createFighter(id), { wins, meter, x: i ? 2.2 : -2.2, dir: i ? -1 : 1 });
    });
    this.shots = [];
    this.clouds = [];
    this.props = this.propModels.map((model, i) => ({
      id: this.nextId++, model, holder: null, uses: 3, weight: /cone|bag/.test(model) ? 0.3 : 0.8, x: -5.4 + (i * 10.8) / Math.max(1, this.propModels.length - 1),
    }));
    this.clock = ROUND_SECONDS;
    this.setPhase('intro');
    this.events.push({ type: 'announce', text: `Ronda ${this.round}` });
  }

  private endRound(): void {
    const [a, b] = this.fighters;
    const best = a.hp === b.hp ? null : a.hp > b.hp ? a : b;
    if (best) {
      best.wins++;
      if (best.wins >= ROUNDS_TO_WIN) this.winner = best;
      if (best.y === 0 && best.state !== 'move') this.enter(best, 'win');
    }
    this.events.push({ type: 'announce', text: best ? (this.rival(best).hp <= 0 ? '¡K.O.!' : 'Tiempo') : 'Empate' });
    this.setPhase('round-end');
  }

  // --- Personajes ---

  private enter(self: Fighter, state: State): void {
    if (self.state !== state) self.time = 0;
    self.state = state;
    if (state !== 'move') self.move = null;
  }

  private start(self: Fighter, move: Move): void {
    if (move.meter) self.meter -= move.meter;
    const special = move.effect || move.meter || Object.values(KITS[self.id]).includes(move);
    if (special) this.events.push({ type: 'call', text: move.name, fighter: self });
    if (move.meter) this.freeze = 0.35;
    Object.assign(self, { state: 'move', move, time: 0, landed: false, fired: false, buffered: null });
    if (self.y === 0) self.vx = 0;
  }

  /** Movimiento que corresponde a un botón, o null si ahora no se puede. */
  private choose(self: Fighter, button: Button): Move | null {
    const kit = KITS[self.id];
    const { x, down } = self.input;
    const airborne = self.y > 0;
    if (button === 'light') return airborne ? AIR_LIGHT : down ? LOW : LIGHTS[self.chain % LIGHTS.length]!;
    if (button === 'heavy') return airborne ? AIR_HEAVY : self.held ? SWING : down ? SWEEP : x === self.dir ? LAUNCHER : HEAVY;
    if (airborne) return null;
    if (button === 'super') return self.meter >= MAX_METER ? kit.super : null;
    if (button === 'grab') return self.held ? TOSS : null;
    if (button !== 'special') return null;
    if (self.sabotaged) return PUNCH_ONLY;
    const move = down ? kit.down : x === self.dir ? kit.forward : kit.special;
    const crowded = this.shots.filter(({ owner }) => owner === self).length >= 2;
    return move.effect && move.pose !== 'drink' && crowded ? null : move;
  }

  private updateFighter(self: Fighter): void {
    const enemy = this.rival(self);
    const rate = (self.fast > 0 ? 1.3 : 1) * (self.slow > 0 ? 0.55 : 1);
    const dt = STEP * rate;
    self.time += dt;
    self.fast = Math.max(0, self.fast - STEP);
    self.slow = Math.max(0, self.slow - STEP);
    self.invulnerable = Math.max(0, self.invulnerable - STEP);
    self.comboTime -= STEP;
    if (self.comboTime <= 0) self.combo = 0;
    if (self.buffered && (self.buffered.time -= STEP) <= 0) self.buffered = null;
    if (self.held) self.held.x = self.x;

    const active = this.phase === 'fight' && self.hp > 0;
    const { x, up, down } = active ? self.input : { x: 0, up: false, down: false };

    if (self.y > 0 || self.vy > 0) {
      self.vy -= GRAVITY * STEP;
      self.y += self.vy * STEP;
      if (self.y <= 0) this.land(self);
    }

    switch (self.state) {
      case 'idle': case 'walk': case 'crouch': case 'block': {
        if (enemy.state !== 'ko') self.dir = enemy.x >= self.x ? 1 : -1;
        if (active && this.act(self)) break;
        if (up) {
          self.vy = JUMP;
          self.y = 0.01;
          self.vx = x * WALK * 1.25;
          this.enter(self, 'jump');
          this.events.push({ type: 'dust', x: self.x, y: 0 });
        } else if (down) {
          self.vx = 0;
          this.enter(self, 'crouch');
        } else {
          self.vx = x * WALK * (x === self.dir ? 1 : 0.8) * rate;
          this.enter(self, x ? 'walk' : 'idle');
        }
        break;
      }
      case 'jump':
        if (active) this.act(self);
        break;
      case 'dash':
        self.vx *= 0.93;
        if (self.time > 0.24) this.enter(self, 'idle');
        else if (active && self.time > 0.1) this.act(self);
        break;
      case 'move': this.updateMove(self, dt, active); break;
      case 'hit':
        self.vx *= 0.9;
        self.stun -= STEP;
        if (self.stun <= 0) this.enter(self, 'idle');
        break;
      case 'down':
        self.vx *= 0.85;
        if (self.hp <= 0) this.enter(self, 'ko');
        else if (self.time > 0.45) {
          this.enter(self, 'rise');
          self.invulnerable = 0.6;
        }
        break;
      case 'rise':
        self.vx = 0;
        if (self.time > 0.3) this.enter(self, 'idle');
        break;
      case 'ko': case 'win': self.vx *= 0.85; break;
      case 'fall': break;
    }
    if (self.state === 'block') self.vx = 0;
    self.x += self.vx * STEP;
    const edge = Math.sign(self.x) * ARENA;
    if (Math.abs(self.x) > ARENA) {
      // Salir despedido contra el borde hace daño y rebota.
      if (self.state === 'fall' && Math.abs(self.vx) > 4) {
        this.events.push({ type: 'wall', x: edge, y: self.y + 1 });
        self.hp = Math.max(self.hp > 0 ? 1 : 0, self.hp - 5);
        self.vx *= -0.35;
      }
      self.x = edge;
    }
  }

  private land(self: Fighter): void {
    self.y = 0;
    self.vy = 0;
    this.events.push({ type: 'dust', x: self.x, y: 0 });
    if (self.state === 'fall') this.enter(self, 'down');
    else if (self.state === 'jump' || self.state === 'move') {
      self.vx = 0;
      this.enter(self, 'idle');
    }
  }

  /** Consume el botón guardado si se puede; así los combos no piden precisión de fotogramas. */
  private act(self: Fighter): boolean {
    const button = self.buffered?.button;
    if (!button) return false;
    if (button === 'dash' && self.y === 0) {
      self.buffered = null;
      self.vx = (self.input.x || self.dir) * 9.5;
      this.enter(self, 'dash');
      if (self.input.x === -self.dir) self.invulnerable = 0.14;
      this.events.push({ type: 'dust', x: self.x, y: 0 });
      return true;
    }
    if (button === 'grab' && !self.held && self.y === 0) {
      self.buffered = null;
      const prop = this.props.find((other) => !other.holder && Math.abs(other.x - self.x) < 1.1);
      if (prop) {
        prop.holder = self;
        self.held = prop;
      }
      return false;
    }
    const move = this.choose(self, button);
    if (!move) return false;
    this.start(self, move);
    return true;
  }

  private updateMove(self: Fighter, _dt: number, active: boolean): void {
    const move = self.move!;
    const { startup, active: window, recovery } = move;
    const hitting = self.time >= startup && self.time < startup + window;
    if (self.y === 0) self.vx = move.lunge && self.time < startup + window ? self.dir * move.lunge * (self.time < startup * 0.5 ? 0.2 : 1) : self.vx * 0.8;
    if (hitting && !self.fired) {
      self.fired = true;
      move.effect?.(this, self);
    }
    if (hitting && !self.landed && move.damage > 0) this.tryHit(self, move);
    // Un golpe que conecta se puede encadenar con el siguiente.
    if (active && self.landed && self.time > startup + 0.03 && self.buffered) {
      const { button } = self.buffered;
      const light = LIGHTS.includes(move) || move === LOW;
      const chains = button === 'light' ? light && self.chain < 2 : button === 'heavy' ? light : button === 'special' || button === 'super' ? light || move === HEAVY || move === SWEEP : false;
      if (chains) {
        if (button === 'light') self.chain++;
        const next = this.choose(self, button);
        if (next && next !== move) {
          this.start(self, next);
          return;
        }
      }
    }
    if (self.time >= startup + window + recovery) {
      self.chain = 0;
      this.enter(self, self.y > 0 ? 'jump' : 'idle');
    }
  }

  private tryHit(self: Fighter, move: Move): void {
    const enemy = this.rival(self);
    const ahead = (enemy.x - self.x) * self.dir;
    const [low, high] = move.height;
    const tall = enemy.state === 'crouch' ? 1.05 : 1.75;
    if (ahead < -0.3 || ahead > move.reach + BODY || self.y + low > enemy.y + tall || self.y + high < enemy.y) return;
    if (!this.hurt(self, enemy, move, self.dir)) return;
    self.landed = true;
    if (move === SWING && self.held && --self.held.uses <= 0) {
      const broken = self.held;
      this.props = this.props.filter((prop) => prop !== broken);
      self.held = null;
    }
  }

  /** Aplica un golpe; devuelve false si atravesó al rival. */
  private hurt(from: Fighter, to: Fighter, { damage, knock, stun, fells, low }: Pick<Move, 'damage' | 'knock' | 'stun' | 'fells' | 'low'>, direction: number): boolean {
    if (to.invulnerable > 0 || to.state === 'down' || to.state === 'rise' || to.state === 'ko' || this.phase !== 'fight') return false;
    const free = to.state === 'idle' || to.state === 'walk' || to.state === 'crouch' || to.state === 'block' || (to.state === 'hit' && to.stun < 0);
    const guarding = free && to.y === 0 && to.input.x === -to.dir && (!low || to.input.down);
    const y = Math.min(to.y + (low ? 0.4 : 1.25), 2.4);
    const power = damage * from.power;
    this.events.push({ type: 'hit', x: to.x - direction * 0.3, y, power, blocked: guarding });
    this.freeze = guarding ? 0.04 : Math.min(0.05 + power * 0.004, 0.16);
    from.meter = Math.min(MAX_METER, from.meter + (guarding ? 3 : 4 + damage * 0.7));
    to.meter = Math.min(MAX_METER, to.meter + damage * 0.5);
    if (guarding) {
      to.hp = Math.max(1, to.hp - power * 0.12);
      to.vx = direction * 3.2;
      to.stun = 0.18;
      this.enter(to, 'hit');
      return true;
    }
    from.combo++;
    from.comboTime = 1.1;
    // Los combos largos pierden fuerza para que siempre haya respuesta.
    to.hp = Math.max(0, to.hp - power * Math.max(0.4, 1 - (from.combo - 1) * 0.09));
    if (to.held) {
      to.held.holder = null;
      to.held = null;
    }
    to.move = null;
    to.chain = 0;
    to.buffered = null;
    if (from.x !== to.x) to.dir = from.x > to.x ? 1 : -1;
    if (fells || to.y > 0 || to.hp <= 0) {
      to.vx = direction * knock[0];
      to.vy = Math.max(knock[1], 4);
      to.y = Math.max(to.y, 0.01);
      to.time = 0;
      this.enter(to, 'fall');
    } else {
      to.vx = direction * knock[0];
      to.stun = stun;
      to.time = 0;
      this.enter(to, 'hit');
    }
    if (to.hp <= 0) {
      this.freeze = 0.3;
      this.endRound();
    }
    return true;
  }

  private separate(): void {
    const [a, b] = this.fighters;
    if (Math.abs(a.y - b.y) > 1.2 || [a, b].some(({ state }) => state === 'down' || state === 'ko' || state === 'fall')) return;
    const gap = b.x - a.x;
    const overlap = BODY * 2 - Math.abs(gap);
    if (overlap <= 0) return;
    const push = ((gap >= 0 ? 1 : -1) * overlap) / 2;
    a.x = Math.max(-ARENA, Math.min(ARENA, a.x - push));
    b.x = Math.max(-ARENA, Math.min(ARENA, b.x + push));
  }

  private updateShots(): void {
    const gone = new Set<Shot>();
    for (const shot of this.shots) {
      shot.life -= STEP;
      shot.vy -= shot.gravity * STEP;
      shot.x += shot.vx * STEP;
      shot.y += shot.vy * STEP;
      const enemy = this.rival(shot.owner);
      const tall = enemy.state === 'crouch' ? 1.05 : 1.75;
      const reachesY = shot.y + shot.radius > enemy.y && shot.y - shot.radius < enemy.y + tall;
      const touched = Math.abs(shot.x - enemy.x) < shot.radius + BODY && reachesY
        && this.hurt(shot.owner, enemy, { ...shot, low: false }, Math.sign(shot.vx) || shot.owner.dir);
      const crashed = shot.y < shot.radius * 0.5 && shot.vy < 0;
      if (touched || crashed) {
        gone.add(shot);
        if (shot.blast > 0) {
          this.events.push({ type: 'blast', x: shot.x, y: Math.max(shot.y, 0.4), radius: shot.blast, color: shot.kind === 'bottle' ? '#ffcf4a' : '#e8d8b8' });
          if (!touched && Math.abs(enemy.x - shot.x) < shot.blast + BODY && enemy.y < 1) this.hurt(shot.owner, enemy, { ...shot, low: false }, Math.sign(enemy.x - shot.x) || 1);
        } else this.events.push({ type: shot.kind === 'smoke' ? 'puff' : 'dust', x: shot.x, y: Math.max(shot.y, 0) });
      }
      if (shot.life <= 0 || Math.abs(shot.x) > ARENA + 5) gone.add(shot);
    }
    for (const shot of this.shots) {
      if (shot.kind === 'alpaca' || gone.has(shot)) continue;
      const rival = this.shots.find((other) => other.owner !== shot.owner && !gone.has(other) && Math.hypot(other.x - shot.x, other.y - shot.y) < other.radius + shot.radius);
      if (rival) {
        gone.add(shot);
        this.events.push({ type: 'puff', x: shot.x, y: shot.y });
      }
    }
    if (gone.size > 0) this.shots = this.shots.filter((shot) => !gone.has(shot));
  }
}

/** Rival controlado por la máquina; `skill` va de 0 a 1. */
export class Brain {
  private wait = 0;
  private plan: Input = { x: 0, up: false, down: false };
  private readonly skill: number;

  constructor(skill: number) {
    this.skill = skill;
  }

  update(fight: Fight, self: Fighter): void {
    const enemy = fight.rival(self);
    const distance = Math.abs(enemy.x - self.x);
    const threat = (enemy.state === 'move' && distance < 2.4) || fight.shots.some((shot) => shot.owner === enemy && Math.abs(shot.x - self.x) < 2.2);
    this.wait -= STEP;
    if (self.landed && self.move && !self.buffered && Math.random() < 0.05 + this.skill * 0.12) fight.press(self, Math.random() < 0.55 ? 'light' : Math.random() < 0.6 ? 'heavy' : 'special');
    if (this.wait <= 0) {
      this.wait = 0.16 + Math.random() * (0.5 - this.skill * 0.3);
      this.plan = { x: 0, up: false, down: false };
      const roll = Math.random();
      if (threat && roll < 0.25 + this.skill * 0.5) {
        this.plan.x = -self.dir;
        this.plan.down = enemy.input.down;
      } else if (self.meter >= MAX_METER && distance < 2.2 && roll < 0.6) fight.press(self, 'super');
      else if (self.held) fight.press(self, distance < 1.8 ? 'heavy' : 'grab');
      else if (distance > 3.2) {
        this.plan.x = roll < 0.65 ? self.dir : 0;
        if (roll > 0.72) fight.press(self, 'special');
        else if (roll > 0.6) fight.press(self, 'dash');
        else if (roll < 0.12) fight.press(self, 'grab');
      } else if (distance > 1.5) {
        this.plan.x = roll < 0.6 ? self.dir : roll < 0.75 ? -self.dir : 0;
        this.plan.up = roll > 0.9;
        if (roll < 0.22) fight.press(self, 'special');
        else if (roll > 0.78) fight.press(self, 'heavy');
      } else {
        this.plan.down = roll > 0.8;
        this.plan.x = roll < 0.15 ? -self.dir : 0;
        if (roll > 0.15 && roll < 0.35 + this.skill * 0.5) fight.press(self, roll < 0.45 ? 'light' : 'heavy');
      }
    }
    self.input = this.plan;
  }
}
