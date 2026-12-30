import { MathUtils, PerspectiveCamera, Vector3, type WebGLRenderer } from 'three';
import type { Point } from '../game/collision.ts';
import type { Player } from '../game/player.ts';
import type { Facing } from '../world/types.ts';

export const CAMERA_OFFSET = new Vector3(0, 15, 13.229);
export const PIXELS_PER_CELL = 32;
const TARGET_CELLS_HIGH = 11;
const FOLLOW_RATE = 8;
/** Alto interno aproximado: la imagen se dibuja así y se amplía por un factor entero. */
const TARGET_PIXELS_HIGH = 720;

const EYE_HEIGHT = 1.12;
const MAX_PITCH = 1.35;
const YAW: Record<Facing, number> = { up: 0, left: Math.PI / 2, down: Math.PI, right: -Math.PI / 2 };

/** Los ojos del personaje. */
export class FirstPersonCamera {
  // El plano cercano es mínimo: al pegarse a un muro quedan pocos centímetros.
  readonly camera = new PerspectiveCamera(68, 1, 0.04, 70);
  private yaw = 0;
  private pitch = 0;

  constructor() {
    this.camera.rotation.order = 'YXZ';
  }

  /** Hacia dónde mira, en el plano del suelo. */
  get direction(): Point {
    return { x: -Math.sin(this.yaw), z: -Math.cos(this.yaw) };
  }

  face(facing: Facing): void {
    this.yaw = YAW[facing];
    this.pitch = 0;
  }

  turn(right: number, down: number): void {
    this.yaw -= right;
    this.pitch = MathUtils.clamp(this.pitch - down, -MAX_PITCH, MAX_PITCH);
  }

  resize(aspect: number): void {
    this.camera.aspect = aspect;
    this.camera.updateProjectionMatrix();
  }

  update({ x, y, z, tumble }: Player): void {
    this.camera.position.set(x, y + EYE_HEIGHT * (1 - tumble * 0.75) + Math.sin(tumble * Math.PI) * 0.9, z);
    this.camera.rotation.set(this.pitch, this.yaw, tumble * 1.3);
    this.camera.updateMatrixWorld();
  }
}

/** Cámara en perspectiva con ángulo fijo; a la altura del jugador cada texel ocupa píxeles enteros. */
export class FollowCamera {
  readonly camera = new PerspectiveCamera(30, 1, 1, 60);
  private readonly target = new Vector3();

  constructor(x: number, z: number) {
    this.target.set(x, 0, z);
    this.camera.position.copy(CAMERA_OFFSET);
    this.camera.lookAt(0, 0, 0);
  }

  /** Devuelve la resolución interna a la que hay que dibujar. */
  resize(renderer: WebGLRenderer): [width: number, height: number] {
    renderer.setPixelRatio(window.devicePixelRatio);
    renderer.setSize(window.innerWidth, window.innerHeight);
    const { width, height } = renderer.domElement;
    const factor = Math.max(1, Math.round(height / TARGET_PIXELS_HIGH));
    const pixelsHigh = Math.ceil(height / factor);
    const pixelsPerCell = PIXELS_PER_CELL * Math.max(1, Math.round(pixelsHigh / (TARGET_CELLS_HIGH * PIXELS_PER_CELL)));
    const cellsHigh = pixelsHigh / pixelsPerCell;
    this.camera.fov = MathUtils.radToDeg(2 * Math.atan(cellsHigh / 2 / CAMERA_OFFSET.length()));
    this.camera.aspect = width / height;
    this.camera.updateProjectionMatrix();
    return [Math.ceil(width / factor), pixelsHigh];
  }

  setZoom(zoom: number): void {
    this.camera.zoom = zoom;
    this.camera.updateProjectionMatrix();
  }

  /** Centra la cámara al instante, sin seguimiento suave. */
  jumpTo(x: number, z: number): void {
    this.target.set(x, 0, z);
  }

  update(x: number, z: number, dt: number): void {
    const blend = 1 - Math.exp(-FOLLOW_RATE * dt);
    this.target.x += (x - this.target.x) * blend;
    this.target.z += (z - this.target.z) * blend;

    this.camera.position.copy(this.target).add(CAMERA_OFFSET);
    this.camera.updateMatrixWorld();
  }
}
