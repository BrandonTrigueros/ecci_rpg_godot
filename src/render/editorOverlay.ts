import { type Box3, BoxGeometry, EdgesGeometry, Group, LineBasicMaterial, LineSegments, MathUtils, type Object3D } from 'three';
import { rotate } from '../world/geometry.ts';
import { partBoxes } from '../world/placement.ts';
import type { Placement, Rect, SignPlacement } from '../world/types.ts';
import { createSign, instantiate } from './environment.ts';

const COLORS = { selected: 0xffd27a, valid: 0x7dff9b, invalid: 0xff5a4d };
export type OutlineState = keyof typeof COLORS;

/** Contornos de selección y modelo fantasma que sigue al puntero en el editor. */
export class EditorOverlay {
  readonly group = new Group();
  private readonly outline = new LineSegments(new EdgesGeometry(), new LineBasicMaterial({ depthTest: false }));
  private ghost: Object3D | null = null;
  /** Distingue el último fantasma pedido de los que aún se están cargando. */
  private request = 0;

  constructor() {
    this.outline.renderOrder = 10;
    this.outline.visible = false;
    this.group.add(this.outline);
  }

  clear(): void {
    this.request++;
    this.outline.visible = false;
    if (this.ghost) this.group.remove(this.ghost);
    this.ghost = null;
  }

  outlinePlacement({ model, x, z, rotation, height, scale, parts }: Placement, part: string | null, state: OutlineState): void {
    const { base, pieces } = partBoxes(model);
    const piece = part ? pieces[part] : undefined;
    if (!piece) {
      this.outlineBox(base, height, state);
      this.outline.scale.set(...scale);
      this.outline.position.set(x, 0, z);
      this.outline.rotation.y = MathUtils.degToRad(rotation);
      return;
    }

    const [minX, minZ, maxX, maxZ] = piece;
    const { offset = [0, 0], rotation: turn = 0 } = parts[part!] ?? {};
    const [halfX, halfZ] = [(maxX - minX) / 2, (maxZ - minZ) / 2];
    const [dx, dz] = rotate((minX + maxX) / 2 + offset[0], (minZ + maxZ) / 2 + offset[1], rotation);
    this.outlineBox({ minX: -halfX, maxX: halfX, minZ: -halfZ, maxZ: halfZ }, height, state);
    this.outline.position.set(x + dx, 0, z + dz);
    this.outline.rotation.y = MathUtils.degToRad(rotation + turn);
  }

  outlineRoom(room: Rect): void {
    this.outlineBox(room, 0.1, 'selected');
  }

  /** Zona del suelo o hilera de muros que se está trazando. */
  outlineArea(area: Rect, height: number, state: OutlineState): void {
    this.outlineBox(area, height, state);
  }

  outlineObject({ min, max }: Box3, state: OutlineState): void {
    this.outlineBox({ minX: min.x, maxX: max.x, minZ: min.z, maxZ: max.z }, max.y - min.y, state);
    this.outline.position.y = min.y;
  }

  showGhost(placement: Placement): Promise<void> {
    return this.show(instantiate(placement));
  }

  showSign(sign: SignPlacement): Promise<void> {
    return this.show(createSign(sign).then(({ object }) => object));
  }

  private async show(loading: Promise<Object3D>): Promise<void> {
    const request = ++this.request;
    const ghost = await loading;
    if (request !== this.request) return;
    if (this.ghost) this.group.remove(this.ghost);
    this.ghost = ghost;
    this.group.add(ghost);
  }

  private outlineBox({ minX, minZ, maxX, maxZ }: Rect, height: number, state: OutlineState): void {
    const box = new BoxGeometry(maxX - minX, height, maxZ - minZ);
    box.translate((minX + maxX) / 2, height / 2, (minZ + maxZ) / 2);
    this.outline.geometry.dispose();
    this.outline.geometry = new EdgesGeometry(box);
    this.outline.material.color.set(COLORS[state]);
    this.outline.position.set(0, 0, 0);
    this.outline.rotation.y = 0;
    this.outline.scale.set(1, 1, 1);
    this.outline.visible = true;
    box.dispose();
  }
}
