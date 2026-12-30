import type { Fighter, FighterId, PoseName } from '../../game/fight.ts';

/** Píxeles del lienzo por cada píxel de la hoja original. */
const DENSITY = 2;
const FRAME = 32;
export const RIG_SIZE = 84;
const CANVAS = RIG_SIZE * DENSITY;
const GROUND = RIG_SIZE - 6;
const OUTLINE = '#12151f';
const SIDE_ROW = 2;
/** Fila de la hoja donde termina la cabeza y donde termina el torso. */
const NECK = 17;
const WAIST = 25;
const ARM = { upper: 5.5, lower: 6 };
const LEG = { upper: 6.5, lower: 7 };

/**
 * Ángulos en grados; 0 cuelga hacia abajo y positivo va hacia delante. El segundo de cada par es la articulación.
 * [torso, cabeza, brazo delantero x2, brazo trasero x2, pierna delantera x2, pierna trasera x2, giro del cuerpo]
 */
type Pose = readonly number[];
const IDLE: Pose = [8, 0, 42, 88, 18, 105, 26, -24, -20, -14, 0];

const POSES: Record<PoseName, readonly [windup: Pose, strike: Pose]> = {
  jab: [[4, 0, 10, 125, 24, 105, 26, -26, -22, -14, 0], [16, 4, 88, 4, 6, 118, 34, -34, -30, -4, 0]],
  cross: [[-2, 0, 50, 95, -30, 125, 24, -26, -20, -16, 0], [24, 6, 20, 110, 92, 0, 36, -40, -36, 0, 0]],
  hook: [[-8, -4, -45, 100, 30, 100, 20, -26, -20, -20, 0], [22, 8, 100, 40, -10, 100, 38, -40, -34, -2, 0]],
  kick: [[-6, 0, 40, 95, 10, 100, 60, -100, -10, -10, 0], [-26, 8, -10, 60, 30, 90, 98, -4, -8, -4, 0]],
  sweep: [[26, 0, 40, 80, 20, 80, 80, -120, -30, -60, 0], [30, -10, -30, 40, 60, 40, 84, 0, 20, -110, 0]],
  lowJab: [[26, -8, 10, 120, 30, 100, 70, -110, -20, -80, 0], [36, -12, 84, 4, 20, 110, 74, -112, -24, -76, 0]],
  airPunch: [[10, 0, -30, 110, 30, 100, 50, -80, 10, -70, 0], [30, 6, 60, 8, 0, 110, 40, -80, -10, -80, 0]],
  airKick: [[-4, 0, 40, 100, 20, 100, 70, -110, 20, -80, 0], [-22, 10, -30, 60, 20, 90, 82, -4, 30, -100, 10]],
  uppercut: [[34, -8, -20, 90, 40, 100, 50, -80, -10, -60, 0], [-14, -14, 165, 10, 10, 100, 14, -10, -24, -2, 0]],
  rush: [[-16, 0, -40, 110, 40, 100, 40, -60, -30, -10, 0], [38, -10, 86, 10, -40, 60, 50, -50, -52, -6, 0]],
  throw: [[-18, -4, 40, 80, -150, 40, 20, -20, -24, -10, 0], [28, 6, 10, 100, 92, 10, 42, -44, -38, 0, 0]],
  cast: [[-6, 0, 20, 120, 20, 120, 24, -24, -20, -16, 0], [18, 4, 84, 10, 78, 14, 34, -36, -32, -4, 0]],
  drink: [[0, 0, 50, 100, 10, 80, 18, -14, -14, -10, 0], [-18, -22, 118, 72, 10, 60, 16, -10, -16, -6, 0]],
  sabotage: [[-24, -10, 150, 60, 150, 60, 16, -10, -14, -8, 0], [52, 24, 40, 120, 40, 120, 40, -60, 10, -50, 0]],
  swing: [[-22, -4, -160, 20, -150, 20, 22, -22, -24, -10, 0], [36, 8, 74, 6, 66, 10, 44, -46, -40, 0, 0]],
  burst: [[36, 14, 20, 130, 20, 130, 60, -90, 0, -80, 0], [-16, -16, 130, 10, -120, -10, 34, -20, -34, -6, 0]],
};
const CROUCH: Pose = [24, -8, 46, 96, 24, 110, 74, -114, -20, -84, 0];
const GUARD: Pose = [-8, 6, 74, 86, 60, 96, 20, -28, -26, -16, 0];
const LOW_GUARD: Pose = [12, 0, 76, 88, 62, 96, 74, -114, -20, -84, 0];
const RISING: Pose = [6, -4, 60, 60, -20, 60, 50, -80, 4, -50, 0];
const FALLING: Pose = [12, 4, 90, 30, -60, 40, 30, -50, -16, -30, 0];
const DASH: Pose = [30, -8, -40, 90, 50, 90, 52, -50, -50, -20, 0];
const FLINCH: Pose = [-26, -18, 20, 40, -20, 50, 26, -10, -26, -20, 0];
const AIR_HURT: Pose = [-34, -20, 60, 20, 50, 20, 50, -30, 20, -40, -48];
const LYING: Pose = [-4, 0, 60, 10, -30, 10, 12, -14, -8, -4, -90];
const VICTORY: Pose = [-8, -10, 168, 8, 24, 100, 10, -4, -14, -4, 0];

interface Look { skin: string; sleeve: string; forearm: string; pants: string; shin: string; shoe: string }
const LOOKS: Record<FighterId, Look> = {
  player: { skin: '#eab48a', sleeve: '#e9edf2', forearm: '#eab48a', pants: '#7f9dc0', shin: '#7f9dc0', shoe: '#e9edf2' },
  marquito: { skin: '#e2ab84', sleeve: '#a9cfe8', forearm: '#e2ab84', pants: '#3a4150', shin: '#3a4150', shoe: '#e9edf2' },
  red: { skin: '#eab48a', sleeve: '#b3262f', forearm: '#b3262f', pants: '#2b2e3b', shin: '#2b2e3b', shoe: '#e9edf2' },
  purple: { skin: '#d99e74', sleeve: '#d99e74', forearm: '#d99e74', pants: '#2b2e3b', shin: '#2b2e3b', shoe: '#e9edf2' },
  piedrero: { skin: '#b98a66', sleeve: '#6b5f48', forearm: '#b98a66', pants: '#4a443c', shin: '#4a443c', shoe: '#6b4a34' },
  rebelde: { skin: '#d99e74', sleeve: '#d99e74', forearm: '#d99e74', pants: '#2b2e3b', shin: '#2b2e3b', shoe: '#d8483e' },
};

const mix = (a: Pose, b: Pose, t: number): number[] => a.map((value, i) => value + (b[i]! - value) * t);
const clamp = (t: number) => Math.min(Math.max(t, 0), 1);
const ease = (t: number) => 1 - (1 - clamp(t)) ** 3;
const rad = (degrees: number) => (degrees * Math.PI) / 180;

/** Pose que toca según lo que está haciendo; `clock` mueve la respiración. */
function targetPose(self: Fighter, clock: number): Pose {
  const { state, time, move, input, dir, vx, vy } = self;
  if (state === 'move' && move) {
    const [windup, strike] = POSES[move.pose];
    const { startup, active, recovery } = move;
    if (time < startup * 0.65) return mix(IDLE, windup, ease(time / (startup * 0.65)));
    if (time < startup) return mix(windup, strike, ease((time - startup * 0.65) / (startup * 0.35)));
    if (time < startup + active) return strike;
    return mix(strike, IDLE, clamp((time - startup - active) / recovery) ** 1.6);
  }
  const breath = Math.sin(clock * 4.2);
  switch (state) {
    case 'walk': {
      const phase = clock * 11 * Math.sign(vx * dir);
      const [s, c] = [Math.sin(phase), Math.cos(phase)];
      return [10 + c * 2, 0, 42 - s * 14, 86, 18 + s * 14, 100, 6 + s * 30, -22 - Math.max(0, c) * 34, 6 - s * 30, -22 - Math.max(0, -c) * 34, 0];
    }
    case 'crouch': return input.x === -dir ? LOW_GUARD : CROUCH;
    case 'jump': return vy > 0 ? RISING : FALLING;
    case 'dash': return DASH;
    case 'hit': return self.input.x === -dir && self.stun < 0.2 ? GUARD : mix(FLINCH, IDLE, clamp(time / 0.45) ** 2);
    case 'fall': return AIR_HURT;
    case 'down': case 'ko': return LYING;
    case 'rise': return mix(LYING, CROUCH, clamp(time / 0.24));
    case 'win': return mix(VICTORY, [-4, -4, 150, 30, 30, 95, 10, -4, -14, -4, 0], (breath + 1) / 2);
    default: return mix(IDLE, [12, 2, 36, 94, 12, 110, 30, -34, -22, -20, 0], (breath + 1) / 2);
  }
}

/** Muñeco articulado: cabeza y torso salen de la hoja del personaje y las extremidades se dibujan. */
export class Rig {
  readonly canvas = document.createElement('canvas');
  /** Mano delantera en metros desde los pies, para sostener objetos. */
  hand = { x: 0, y: 1, angle: 0 };
  private readonly context: CanvasRenderingContext2D;
  private readonly image: HTMLImageElement;
  private readonly look: Look;
  private pose: number[] = [...IDLE];
  private clock = Math.random() * 5;
  private trail: { x: number; y: number }[] = [];

  constructor(id: FighterId, image: HTMLImageElement) {
    this.canvas.width = this.canvas.height = CANVAS;
    this.context = this.canvas.getContext('2d')!;
    this.image = image;
    this.look = LOOKS[id];
  }

  draw(self: Fighter, dt: number, flash: boolean, metersPerPixel: number): void {
    this.clock += dt;
    // Los golpes siguen la pose casi al instante; el resto se suaviza.
    const rate = self.state === 'move' ? 48 : self.state === 'hit' || self.state === 'fall' ? 34 : 18;
    this.pose = mix(this.pose, targetPose(self, this.clock), 1 - Math.exp(-rate * dt));
    const [lean, tilt, armF, elbowF, armB, elbowB, legF, kneeF, legB, kneeB, roll] = this.pose as [number, number, number, number, number, number, number, number, number, number, number];

    const c = this.context;
    c.setTransform(1, 0, 0, 1, 0, 0);
    c.clearRect(0, 0, CANVAS, CANVAS);
    c.imageSmoothingEnabled = false;
    c.scale(DENSITY, DENSITY);

    const extent = (thigh: number, knee: number) => Math.cos(rad(thigh)) * LEG.upper + Math.cos(rad(thigh + knee)) * LEG.lower + 1.5;
    const standing = Math.max(extent(legF, kneeF), extent(legB, kneeB));
    const flat = Math.abs(Math.sin(rad(roll)));
    const hip = { x: RIG_SIZE / 2 - 2, y: GROUND - (standing * (1 - flat) + 4.5 * flat) };
    c.translate(hip.x, hip.y);
    c.rotate(rad(roll));

    const torso = WAIST - NECK + 1.5;
    const spine = rad(lean);
    const shoulder = { x: Math.sin(spine) * torso * 0.82, y: -Math.cos(spine) * torso * 0.82 };
    const neck = { x: Math.sin(spine) * torso, y: -Math.cos(spine) * torso };
    const { sleeve, forearm, skin, pants, shin, shoe } = this.look;

    const backHand = this.limb(shoulder.x - 1.5, shoulder.y + 0.5, armB, elbowB, ARM, 3, shade(sleeve), shade(forearm));
    this.dot(backHand.x, backHand.y, 3.4, shade(skin));
    this.foot(this.limb(-1.5, 0, legB, kneeB, LEG, 3.6, shade(pants), shade(shin)), shade(shoe), legB + kneeB);
    this.foot(this.limb(1.2, 0, legF, kneeF, LEG, 3.6, pants, shin), shoe, legF + kneeF);

    this.part(0, 0.8, spine, 9, NECK, 14, WAIST - NECK + 1, -7, -(WAIST - NECK + 1));
    this.part(neck.x, neck.y + 1.2, spine * 0.45 + rad(tilt), 4, 0, 24, NECK, -12, -NECK);
    if (self.id === 'purple') this.joint(neck.x, neck.y + 1.2, spine * 0.45 + rad(tilt));

    const frontHand = this.limb(shoulder.x + 0.8, shoulder.y + 0.5, armF, elbowF, ARM, 3, sleeve, forearm);
    this.dot(frontHand.x, frontHand.y, 3.8, skin);
    const { move } = self;
    if (self.id === 'player' && move && (move.pose === 'drink' || (move.pose === 'burst' && self.time < move.startup))) this.bottle(frontHand, rad(armF + elbowF));
    if (self.id === 'player' && move?.pose === 'throw' && !self.held && self.time < move.startup) this.bottle(backHand, rad(armB + elbowB));

    const [cos, sin] = [Math.cos(rad(roll)), Math.sin(rad(roll))];
    this.hand = {
      x: (hip.x + frontHand.x * cos - frontHand.y * sin - RIG_SIZE / 2) * metersPerPixel,
      y: (GROUND - hip.y - frontHand.x * sin - frontHand.y * cos) * metersPerPixel,
      angle: rad(armF + elbowF - 90),
    };
    this.drawTrail(self, frontHand, { x: Math.sin(rad(legF)) * LEG.upper + Math.sin(rad(legF + kneeF)) * LEG.lower, y: Math.cos(rad(legF)) * LEG.upper + Math.cos(rad(legF + kneeF)) * LEG.lower });

    if (!flash) return;
    c.setTransform(1, 0, 0, 1, 0, 0);
    c.globalCompositeOperation = 'source-atop';
    c.fillStyle = '#ffffffd0';
    c.fillRect(0, 0, CANVAS, CANVAS);
    c.globalCompositeOperation = 'source-over';
  }

  /** Estela clara detrás del puño o del pie que golpea. */
  private drawTrail(self: Fighter, hand: { x: number; y: number }, foot: { x: number; y: number }): void {
    const { move, time } = self;
    const swinging = self.state === 'move' && move && move.damage > 0 && time > move.startup * 0.6 && time < move.startup + move.active + 0.05;
    if (!swinging) {
      this.trail = [];
      return;
    }
    this.trail.push(/kick|sweep/i.test(move.pose) ? foot : hand);
    if (this.trail.length > 6) this.trail.shift();
    const c = this.context;
    c.lineCap = 'round';
    this.trail.slice(1).forEach((point, i) => {
      const from = this.trail[i]!;
      c.strokeStyle = `rgba(255, 244, 205, ${0.12 + i * 0.13})`;
      c.lineWidth = 2 + i * 0.8;
      c.beginPath();
      c.moveTo(from.x, from.y);
      c.lineTo(point.x, point.y);
      c.stroke();
    });
  }

  private part(x: number, y: number, angle: number, sx: number, sy: number, w: number, h: number, dx: number, dy: number): void {
    const c = this.context;
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    c.drawImage(this.image, FRAME + sx, SIDE_ROW * FRAME + sy, w, h, dx, dy, w, h);
    c.restore();
  }

  private limb(x: number, y: number, first: number, joint: number, { upper, lower }: { upper: number; lower: number }, width: number, colorA: string, colorB: string): { x: number; y: number } {
    const [a, b] = [rad(first), rad(first + joint)];
    const mid = { x: x + Math.sin(a) * upper, y: y + Math.cos(a) * upper };
    const end = { x: mid.x + Math.sin(b) * lower, y: mid.y + Math.cos(b) * lower };
    const c = this.context;
    c.lineCap = 'round';
    c.lineJoin = 'round';
    const line = (color: string, thick: number, from: { x: number; y: number }, to: { x: number; y: number }) => {
      c.strokeStyle = color;
      c.lineWidth = thick;
      c.beginPath();
      c.moveTo(from.x, from.y);
      c.lineTo(to.x, to.y);
      c.stroke();
    };
    line(OUTLINE, width + 1.6, { x, y }, mid);
    line(OUTLINE, width + 1.4, mid, end);
    line(colorA, width, { x, y }, mid);
    line(colorB, width - 0.2, mid, end);
    return end;
  }

  private joint(x: number, y: number, angle: number): void {
    const c = this.context;
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    for (const [color, left, top, w, h] of [[OUTLINE, 3.5, -4.5, 7, 2.5], ['#f6f1e2', 4, -4, 5, 1.5], ['#ff8a3c', 8.5, -4, 1.5, 1.5]] as const) {
      c.fillStyle = color;
      c.fillRect(left, top, w, h);
    }
    c.restore();
  }

  /** Botella Rooster agarrada por el medio. */
  private bottle({ x, y }: { x: number; y: number }, angle: number): void {
    const c = this.context;
    c.save();
    c.translate(x, y);
    c.rotate(Math.PI - angle - 0.5);
    for (const [color, left, top, w, h] of [[OUTLINE, -2.5, -8, 5, 12], ['#d62f2a', -2, -5, 4, 8.5], ['#ffd23c', -2, -2.5, 4, 2.5], ['#ffd23c', -1, -7.5, 2, 2.5]] as const) {
      c.fillStyle = color;
      c.fillRect(left, top, w, h);
    }
    c.restore();
  }

  private dot(x: number, y: number, size: number, color: string): void {
    const c = this.context;
    for (const [tone, d] of [[OUTLINE, size + 1.4], [color, size]] as const) {
      c.fillStyle = tone;
      c.beginPath();
      c.arc(x, y, d / 2, 0, Math.PI * 2);
      c.fill();
    }
  }

  private foot({ x, y }: { x: number; y: number }, color: string, angle: number): void {
    const c = this.context;
    c.save();
    c.translate(x, y);
    c.rotate(-rad(angle) * 0.75);
    c.fillStyle = OUTLINE;
    c.fillRect(-2.6, -1.4, 7, 4);
    c.fillStyle = color;
    c.fillRect(-1.9, -0.8, 5.6, 2.6);
    c.restore();
  }
}

/** Versión oscura para las extremidades del fondo. */
function shade(color: string): string {
  const value = parseInt(color.slice(1), 16);
  return `rgb(${[16, 8, 0].map((shift) => Math.round(((value >> shift) & 255) * 0.72)).join(', ')})`;
}
