import { conflictsOf } from '../game/validate.ts';
import { roomAt } from '../game/location.ts';
import type { Point } from '../game/collision.ts';
import type { Player } from '../game/player.ts';
import type { Hit, View } from '../render/view.ts';
import { placeFurniture } from '../world/compile.ts';
import { rotate } from '../world/geometry.ts';
import { createPlacement, nominalSize } from '../world/placement.ts';
import type {
  Building, BuildingDef, FloorDef, FloorId, FurnitureDef, ModelId, Placement, Rect, Room, SignDef, SignId, SignPlacement, WallFeatureId,
} from '../world/types.ts';
import { hKey, VISUAL_HALF } from '../world/walls.ts';
import { CATALOG } from './catalog.ts';
import { type EditResult, MapDocument } from './document.ts';
import { EditorPanel } from './panel.ts';
import {
  addDoor, addPiece, addWalls, edgeOf, freeId, isHorizontal, isPlainWall, nearestRoom, paintFloor, type Piece, removePlacement, removeRoom,
  roomDef, setWall,
} from './structure.ts';

/** `target` es el ID de un objeto del mundo o, con `kind: 'room'`, de una habitación. */
export interface Selection {
  kind: 'room' | 'furniture' | 'wall' | 'door' | 'sign';
  target: string;
  part: string | null;
}

/** Lo que se coloca al hacer clic; `floor` null quita suelo y `sign` null es un cartel con texto propio. */
export type Brush =
  | { kind: 'model'; model: ModelId }
  | { kind: 'floor'; floor: FloorId | null }
  | { kind: 'sign'; sign: SignId | null };

interface Drag {
  placement: Placement;
  part: string | null;
  grab: Point;
  /** Último destino válido o no; null si todavía no se movió. */
  result: { placement: Placement; valid: boolean } | null;
}

interface SignDrag {
  sign: SignPlacement;
  grab: Point;
  result: SignPlacement | null;
}

const PAN_SPEED = 16;
const WALL_SNAP = 0.8;
const DOOR: ModelId = 'door_2x2';
const PAN_KEYS: Readonly<Record<string, readonly [number, number]>> = {
  KeyW: [0, -1], ArrowUp: [0, -1], KeyS: [0, 1], ArrowDown: [0, 1], KeyA: [-1, 0], ArrowLeft: [-1, 0], KeyD: [1, 0], ArrowRight: [1, 0],
};
const isFeature = (model: ModelId): model is WallFeatureId => model.startsWith('wall_') && model !== 'wall_1x1';
const round = (value: number) => Math.round(value * 1000) / 1000;

/** Editor de mapas dentro del juego (F2). Solo existe en desarrollo. */
export class Editor {
  snap = 0.05;
  selection: Selection | null = null;
  brush: Brush | null = null;
  /** Rodear de paredes el suelo que se añada fuera de las salas. */
  fence = true;
  private brushRotation = 0;
  private active = false;
  private drag: Drag | null = null;
  private signDrag: SignDrag | null = null;
  /** Punto donde empezó el trazo de suelo o de pared. */
  private strokeStart: Point | null = null;
  private focus: Point = { x: 0, z: 0 };
  private zoom = 1;
  private readonly held = new Set<string>();
  private readonly document: MapDocument;
  private readonly panel: EditorPanel;
  private readonly canvas: HTMLCanvasElement;
  private readonly building: Building;
  private readonly view: View;
  private readonly player: () => Player;

  constructor(canvas: HTMLCanvasElement, def: BuildingDef, building: Building, view: View, player: () => Player) {
    this.canvas = canvas;
    this.building = building;
    this.view = view;
    this.player = player;
    this.document = new MapDocument(def, building);
    this.panel = new EditorPanel(this);
    canvas.addEventListener('pointerdown', (event) => this.onPointerDown(event));
    canvas.addEventListener('pointermove', (event) => this.onPointerMove(event));
    canvas.addEventListener('pointerup', (event) => void this.onPointerUp(event));
    canvas.addEventListener('wheel', (event) => this.onWheel(event), { passive: true });
    window.addEventListener('keydown', (event) => this.onKeyDown(event));
    window.addEventListener('keyup', ({ code }) => this.held.delete(code));
    window.addEventListener('blur', () => this.held.clear());
    window.addEventListener('beforeunload', (event) => { if (this.document.dirty) event.preventDefault(); });
  }

  isActive(): boolean {
    return this.active;
  }

  get dirty(): boolean {
    return this.document.dirty;
  }

  get floor(): FloorDef {
    return this.document.floor(this.player().floor);
  }

  private get world() {
    return this.building.floors.get(this.player().floor)!;
  }

  toggle(): void {
    this.active = !this.active;
    this.held.clear();
    this.cancel();
    const { x, z } = this.player();
    this.focus = { x, z };
    this.zoom = 1;
    this.view.editing.setZoom(1);
    this.view.editing.setFocus(this.active ? this.focus : null);
    document.body.classList.toggle('editing', this.active);
    this.panel.setVisible(this.active);
    this.refresh();
  }

  /** Mueve la cámara mientras se edita. */
  update(dt: number): void {
    for (const code of this.held) {
      const [x, z] = PAN_KEYS[code]!;
      this.focus.x += (x * PAN_SPEED * dt) / this.zoom;
      this.focus.z += (z * PAN_SPEED * dt) / this.zoom;
    }
  }

  // --- Acciones del panel ---

  select(selection: Selection | null): void {
    this.brush = null;
    this.selection = selection;
    this.refresh();
  }

  pickBrush(brush: Brush): void {
    this.selection = null;
    this.brush = JSON.stringify(this.brush) === JSON.stringify(brush) ? null : brush;
    this.brushRotation = 0;
    this.refresh();
    this.panel.say(this.brush ? this.brushHint(this.brush) : '');
  }

  private brushHint(brush: Brush): string {
    if (brush.kind === 'floor') return 'Arrastra para marcar el área. Esc termina.';
    if (brush.kind === 'sign') return 'Haz clic junto a una pared para colgarlo. Esc termina.';
    if (isPlainWall(brush.model)) return 'Haz clic, o arrastra para levantar varias seguidas. R cambia la dirección, Esc termina.';
    if (brush.model === DOOR) return 'Haz clic sobre una pared: se abre el hueco solo. R cambia la dirección, Esc termina.';
    return 'Haz clic en el mapa para colocarlo. R lo gira, Esc termina.';
  }

  signOf(id: string): { room: FloorDef['rooms'][number]; sign: SignDef } | null {
    for (const room of this.floor.rooms) {
      const sign = room.signs?.find((candidate) => `${room.id}/sign/${candidate.id}` === id);
      if (sign) return { room, sign };
    }
    return null;
  }

  isPlain(id: string): boolean {
    const placement = this.placementOf(id);
    return placement !== undefined && placement.kind === 'wall' && isPlainWall(placement.model);
  }

  /** Cambia un tramo del contorno; sin modelo recupera el original. */
  async replaceWall(id: string, model?: ModelId): Promise<void> {
    await this.change((floor) => setWall(floor, this.world, id, model));
  }

  async removeRoom(id: string): Promise<void> {
    if (await this.change((floor) => removeRoom(floor, id))) this.select(null);
  }

  furnitureOf(id: string): { room: FloorDef['rooms'][number]; item: FurnitureDef } | null {
    for (const room of this.floor.rooms) {
      const item = room.furniture.find((candidate) => `${room.id}/${candidate.id}` === id);
      if (item) return { room, item };
    }
    return null;
  }

  featureOf(id: string) {
    for (const room of this.floor.rooms) {
      const feature = room.northWall?.find(({ model, at }) => `${room.id}/${model}@${at}` === id);
      if (feature) return { room, feature };
    }
    return null;
  }

  /** Módulos que caben en el muro norte a partir de un tramo liso. */
  featuresFor(id: string): { model: ModelId; room: string; at: number }[] {
    const wall = this.placementOf(id);
    const room = wall && this.world.rooms.find((r) => r.minZ === wall.z && wall.x > r.minX && wall.x < r.maxX);
    if (!wall || !room || wall.model !== 'wall_1x1') return [];
    const free = (x: number) => x < room.maxX && this.placementOf(hKey(x, room.minZ)) !== undefined;
    const start = wall.x - 0.5;
    return (Object.keys(CATALOG.Paredes!) as ModelId[]).filter(isFeature).flatMap((model) => {
      const [width] = nominalSize(model);
      const fits = Array.from({ length: width }, (_, i) => start + i).every(free);
      return fits ? [{ model, room: room.id, at: start - room.minX }] : [];
    });
  }

  async change(change: (floor: FloorDef) => void): Promise<boolean> {
    return this.settle(this.document.edit(this.player(), change));
  }

  async undo(): Promise<void> {
    await this.settle(this.document.undo(this.player()));
  }

  async redo(): Promise<void> {
    await this.settle(this.document.redo(this.player()));
  }

  async save(): Promise<void> {
    const { ok, message } = await this.document.save();
    this.panel.render();
    this.panel.say(message, !ok);
  }

  /** Gira la selección, o el modelo que se está por colocar. */
  async turn(degrees: number): Promise<void> {
    if (this.brush) {
      this.brushRotation = (this.brushRotation + degrees + 360) % 360;
      return;
    }
    const { selection } = this;
    const placement = selection && this.placementOf(selection.target);
    if (!selection || !placement) return;
    if (selection.kind === 'door') {
      this.panel.say('Esta puerta une dos salas y no gira. Bórrala y coloca otra desde la paleta.', true);
      return;
    }
    if (!selection.part && (selection.kind === 'wall' || isPlainWall(placement.model))) {
      await this.turnWall(placement, degrees);
      return;
    }
    await this.editFurniture(selection, (item, part) => {
      const target = part ?? item;
      target.rotation = ((target.rotation ?? 0) + degrees + 360) % 360;
    });
  }

  /** Un muro gira sobre su extremo para seguir en la cuadrícula; con otros ángulos, sobre su centro. */
  private async turnWall(before: Placement, degrees: number): Promise<void> {
    const { model, x, z } = before;
    const horizontal = isHorizontal(model, before.rotation);
    if (degrees % 180 !== 90 || horizontal === null) {
      await this.relocate(before, [{ model, x, z, rotation: (before.rotation + degrees + 360) % 360 }]);
      return;
    }
    const half = nominalSize(model)[0] / 2;
    const first = horizontal ? 1 : -1;
    // Si un mueble estorba, prueba el otro lado y el otro extremo.
    const turns = [[-first, first], [-first, -first], [first, first], [first, -first]] as const;
    const rotation = before.rotation % 180 === 0 ? 90 : 0;
    await this.relocate(before, turns.map(([dx, dz]) => ({ model, x: x + dx * half, z: z + dz * half, rotation })));
  }

  /** Quita un muro de su sitio y lo pone en el primero que sea válido. */
  private async relocate(before: Placement, options: readonly Piece[]): Promise<boolean> {
    let next = before.id;
    const attempt = (piece: Piece) => this.document.edit(this.player(), (floor) => {
      removePlacement(floor, this.world, before, true);
      const key = edgeOf(piece);
      const occupied = key && this.world.placements.some((item) => item.id !== before.id && edgeOf(item) === key);
      if (occupied) throw new Error('Ahí ya hay otra pared.');
      next = addPiece(floor, this.world, piece, nearestRoom(this.world, piece.x, piece.z).id);
    });
    let result: EditResult = { ok: false, message: '' };
    for (const piece of options) {
      result = attempt(piece);
      if (result.ok) break;
    }
    const done = await this.settle(result);
    if (done) this.selectPlacement(next);
    return done;
  }

  private selectPlacement(id: string): void {
    const placement = this.placementOf(id);
    this.select(placement ? { kind: placement.kind, target: id, part: null } : null);
  }

  async setRotation(degrees: number): Promise<void> {
    if (this.selection?.kind !== 'furniture' || !Number.isFinite(degrees)) return;
    await this.editFurniture(this.selection, (item, part) => {
      (part ?? item).rotation = ((degrees % 360) + 360) % 360;
    });
  }

  async remove(): Promise<void> {
    const { selection } = this;
    if (!selection) return;
    if (selection.kind === 'furniture' && selection.part) {
      await this.editFurniture(selection, (_, part) => { part!.hidden = true; });
      return;
    }
    if (selection.kind === 'room') {
      this.panel.say('Para quitar la habitación entera usa su botón en el panel. Para quitar suelo, usa Suelo > Quitar suelo.', true);
      return;
    }
    const placement = this.placementOf(selection.target);
    const removed = await this.change((floor) => {
      if (placement) {
        removePlacement(floor, this.world, placement, false);
        return;
      }
      for (const room of floor.rooms) room.signs = room.signs?.filter(({ id }) => `${room.id}/sign/${id}` !== selection.target);
    });
    if (removed) this.select(null);
  }

  duplicate(): void {
    const placement = this.selection && this.placementOf(this.selection.target);
    if (!placement || placement.kind === 'door') return;
    const { model, rotation } = placement;
    this.pickBrush({ kind: 'model', model });
    this.brushRotation = rotation;
  }

  // --- Internos ---

  private async settle({ ok, message }: EditResult): Promise<boolean> {
    if (ok) await this.view.editing.rebuild(this.player().floor);
    this.refresh();
    this.panel.say(message, !ok);
    return ok;
  }

  private editFurniture(selection: Selection, change: (item: FurnitureDef, part: NonNullable<FurnitureDef['parts']>[string] | null) => void) {
    return this.change((floor) => {
      for (const room of floor.rooms) {
        const item = room.furniture.find(({ id }) => `${room.id}/${id}` === selection.target);
        if (!item) continue;
        if (!selection.part) {
          change(item, null);
          continue;
        }
        item.parts ??= {};
        change(item, (item.parts[selection.part] ??= {}));
      }
    });
  }

  private placementOf(id: string): Placement | undefined {
    return this.world.placements.find((placement) => placement.id === id);
  }

  private refresh(): void {
    const { overlay } = this.view.editing;
    overlay.clear();
    const { selection } = this;
    if (selection?.kind === 'room') {
      const room = this.world.rooms.find(({ id }) => id === selection.target);
      if (room) overlay.outlineRoom(room);
    } else if (selection?.kind === 'sign') {
      const box = this.view.editing.boxOf(selection.target);
      if (box) overlay.outlineObject(box, 'selected');
      else this.selection = null;
    } else if (selection) {
      const placement = this.placementOf(selection.target);
      if (placement) overlay.outlinePlacement(placement, selection.part, 'selected');
      else this.selection = null;
    }
    this.panel.render();
  }

  private cancel(): void {
    if (this.drag) this.view.editing.setObjectShown(this.drag.placement.id, true);
    if (this.signDrag) this.view.editing.setObjectShown(this.signDrag.sign.id, true);
    this.drag = null;
    this.signDrag = null;
    this.strokeStart = null;
    this.brush = null;
    this.selection = null;
  }

  private toSelection(hit: Hit): Selection | null {
    if (this.world.signs.some(({ id }) => id === hit.id)) return { kind: 'sign', target: hit.id, part: null };
    const placement = this.placementOf(hit.id);
    if (placement?.kind === 'furniture') {
      const { selection } = this;
      const parts = Object.keys(placement.parts).concat(hit.nodes);
      const known = hit.nodes.find((node) => parts.includes(node) && this.isPart(placement.model, node)) ?? null;
      // El primer clic elige el mueble entero; el segundo, la pieza que se toca.
      const same = selection?.target === placement.id;
      return { kind: 'furniture', target: placement.id, part: same ? known : null };
    }
    if (placement && !placement.id.startsWith('post:')) return { kind: placement.kind, target: placement.id, part: null };
    const room = roomAt(this.world, hit);
    return room ? { kind: 'room', target: room.id, part: null } : null;
  }

  private isPart(model: ModelId, node: string): boolean {
    return this.panel.partsOf(model).includes(node);
  }

  private onPointerDown(event: PointerEvent): void {
    if (!this.active || event.button !== 0) return;
    if (document.activeElement instanceof HTMLElement) document.activeElement.blur();
    if (this.brush) {
      const ground = this.view.editing.groundAt(event.clientX, event.clientY);
      if (this.isStroke(this.brush)) {
        this.canvas.setPointerCapture(event.pointerId);
        this.strokeStart = ground;
        this.previewBrush(this.brush, ground);
      } else void this.stamp(this.brush, ground);
      return;
    }
    const hit = this.view.editing.pick(event.clientX, event.clientY);
    // Conserva la pieza elegida en la jerarquía si se arrastra su propio mueble.
    const keep = hit && this.selection?.part && hit.id === this.selection.target && hit.nodes.includes(this.selection.part);
    if (!keep) this.select(hit && this.toSelection(hit));
    if (!this.selection || this.selection.kind === 'room') return;
    const grab = this.view.editing.groundAt(event.clientX, event.clientY);
    this.canvas.setPointerCapture(event.pointerId);
    const sign = this.world.signs.find(({ id }) => id === this.selection!.target);
    if (sign) this.signDrag = { sign, grab, result: null };
    const placement = this.placementOf(this.selection.target);
    if (placement) this.drag = { placement, part: this.selection.part, grab, result: null };
  }

  private onPointerMove(event: PointerEvent): void {
    if (!this.active) return;
    const { editing } = this.view;
    const ground = editing.groundAt(event.clientX, event.clientY);
    if (this.brush) {
      this.previewBrush(this.brush, ground);
      return;
    }
    const { drag, signDrag } = this;
    if (signDrag) {
      const { sign, grab } = signDrag;
      const delta = { x: ground.x - grab.x, z: ground.z - grab.z };
      if (!signDrag.result && Math.hypot(delta.x, delta.z) < 0.08) return;
      editing.setObjectShown(sign.id, false);
      signDrag.result = this.hang(sign, sign.x + delta.x, sign.z + delta.z);
      editing.overlay.clear();
      void editing.overlay.showSign(signDrag.result);
      return;
    }
    if (!drag) return;
    const delta = { x: ground.x - drag.grab.x, z: ground.z - drag.grab.z };
    if (!drag.result && Math.hypot(delta.x, delta.z) < 0.08) return;
    if (!drag.result) editing.setObjectShown(drag.placement.id, false);
    drag.result = this.moved(drag, delta);
    this.showPreview(drag.result.placement, drag.part, drag.result.valid);
  }

  private async onPointerUp(event: PointerEvent): Promise<void> {
    const { drag, signDrag, strokeStart, brush } = this;
    this.drag = null;
    this.signDrag = null;
    this.strokeStart = null;
    if (!this.active) return;
    if (brush && strokeStart) {
      await this.finishStroke(brush, strokeStart, this.view.editing.groundAt(event.clientX, event.clientY));
      return;
    }
    if (signDrag?.result) {
      await this.moveSign(signDrag.sign, signDrag.result);
      return;
    }
    if (!drag?.result) return;
    const before = drag.placement;
    const { placement } = drag.result;
    const restore = () => {
      this.view.editing.setObjectShown(before.id, true);
    };
    if (!drag.part && before.kind !== 'door' && isPlainWall(before.model)) {
      const still = placement.x === before.x && placement.z === before.z;
      if (still) this.refresh();
      if (still || !(await this.relocate(before, [placement]))) restore();
      return;
    }
    let next: string | null = placement.id;
    const done = await this.change((floor) => { next = this.commit(floor, drag, placement); });
    if (!done) {
      restore();
      return;
    }
    if (next && this.selection) this.select({ ...this.selection, target: next });
  }

  // --- Trazos y carteles ---

  private isStroke(brush: Brush): boolean {
    return brush.kind === 'floor' || (brush.kind === 'model' && isPlainWall(brush.model) && this.brushRotation % 90 === 0);
  }

  /** Celdas enteras entre dos puntos. */
  private areaBetween(a: Point, b: Point): Rect {
    return {
      minX: Math.floor(Math.min(a.x, b.x)), maxX: Math.floor(Math.max(a.x, b.x)) + 1,
      minZ: Math.floor(Math.min(a.z, b.z)), maxZ: Math.floor(Math.max(a.z, b.z)) + 1,
    };
  }

  /** Muros en línea recta entre dos puntos, sobre la cuadrícula. */
  private wallRow(model: ModelId, from: Point, to: Point): Piece[] {
    const { minX, maxX, minZ, maxZ } = this.areaBetween(from, to);
    const rotation = this.brushRotation % 180;
    if (isHorizontal(model, rotation)) {
      return Array.from({ length: maxX - minX }, (_, i) => ({ model, rotation, x: minX + i + 0.5, z: Math.round(from.z) }));
    }
    return Array.from({ length: maxZ - minZ }, (_, i) => ({ model, rotation, x: Math.round(from.x), z: minZ + i + 0.5 }));
  }

  private previewBrush(brush: Brush, ground: Point): void {
    const { overlay } = this.view.editing;
    const start = this.strokeStart ?? ground;
    if (brush.kind === 'floor') {
      overlay.clear();
      overlay.outlineArea(this.areaBetween(start, ground), 0.1, brush.floor ? 'valid' : 'invalid');
      return;
    }
    if (brush.kind === 'sign') {
      void overlay.showSign(this.hang(this.newSign(brush.sign), ground.x, ground.z));
      return;
    }
    if (this.isStroke(brush)) {
      const row = this.wallRow(brush.model, start, ground);
      if (row.length === 1) {
        this.showPreview(createPlacement({ id: 'preview', kind: 'furniture', ...row[0]! }), null, true);
        return;
      }
      const [first, last] = [row[0]!, row.at(-1)!];
      const [padX, padZ] = first.z === last.z ? [0.5, 0.2] : [0.2, 0.5];
      overlay.clear();
      overlay.outlineArea({ minX: first.x - padX, maxX: last.x + padX, minZ: first.z - padZ, maxZ: last.z + padZ }, 1, 'valid');
      return;
    }
    const preview = this.preview(brush.model, ground);
    this.showPreview(preview.placement, null, preview.valid);
  }

  private async finishStroke(brush: Brush, from: Point, to: Point): Promise<void> {
    await this.change((floor) => {
      if (brush.kind === 'floor') paintFloor(floor, this.world, this.areaBetween(from, to), brush.floor, this.fence && brush.floor !== null);
      else if (brush.kind === 'model') addWalls(floor, this.world, this.wallRow(brush.model, from, to));
    });
  }

  private newSign(sign: SignId | null): SignPlacement {
    return { id: 'preview', room: '', sign, text: sign ? null : 'NUEVO', x: 0, z: 0 };
  }

  /** Cuelga un cartel en un punto; cerca de una pared se pega a su cara. */
  private hang(sign: SignPlacement, x: number, z: number): SignPlacement {
    const line = Math.round(z - VISUAL_HALF);
    const isNear = Math.abs(z - VISUAL_HALF - line) < 0.4;
    const wall = isNear && this.world.placements.some(({ kind, footprint }) =>
      kind !== 'furniture' && footprint.some((r) => x >= r.minX - 0.5 && x <= r.maxX + 0.5 && line >= r.minZ && line <= r.maxZ));
    const step = (value: number) => round(Math.round(value / this.snap) * this.snap);
    return { ...sign, x: step(x), z: wall ? line + VISUAL_HALF : step(z), room: nearestRoom(this.world, x, z).id };
  }

  private async moveSign(before: SignPlacement, after: SignPlacement): Promise<void> {
    let next = before.id;
    const room = this.world.rooms.find(({ id }) => id === after.room)!;
    const done = await this.change((floor) => {
      const origin = roomDef(floor, before.room);
      const sign = origin.signs!.find(({ id }) => `${origin.id}/sign/${id}` === before.id)!;
      sign.at = [round(after.x - room.minX), round(after.z - room.minZ)];
      if (room.id === origin.id) return;
      const target = roomDef(floor, room.id);
      origin.signs = origin.signs!.filter((other) => other !== sign);
      sign.id = freeId(target.signs ?? [], sign.id);
      target.signs = [...(target.signs ?? []), sign];
      next = `${room.id}/sign/${sign.id}`;
    });
    if (done) this.select({ kind: 'sign', target: next, part: null });
    else this.view.editing.setObjectShown(before.id, true);
  }

  private moved({ placement, part }: Drag, delta: Point): { placement: Placement; valid: boolean } {
    const step = (value: number) => round(Math.round(value / this.snap) * this.snap);
    if (part) {
      const [dx, dz] = rotate(delta.x, delta.z, -placement.rotation);
      const { offset = [0, 0] } = placement.parts[part] ?? {};
      const parts = { ...placement.parts, [part]: { ...placement.parts[part], offset: [round(offset[0] + dx), round(offset[1] + dz)] as const } };
      const next = { ...placement, parts };
      return { placement: next, valid: conflictsOf(this.world, next).length === 0 };
    }
    const target = { x: placement.x + delta.x, z: placement.z + delta.z };
    const horizontal = isPlainWall(placement.model) ? isHorizontal(placement.model, placement.rotation) : null;
    if (placement.kind !== 'door' && horizontal !== null) {
      const next = horizontal
        ? { ...placement, x: Math.floor(target.x) + 0.5, z: Math.round(target.z) }
        : { ...placement, x: Math.round(target.x), z: Math.floor(target.z) + 0.5 };
      return { placement: next, valid: true };
    }
    if (placement.kind !== 'furniture') {
      const vertical = placement.rotation % 180 !== 0;
      const next = { ...placement, x: placement.x + (vertical ? 0 : Math.round(delta.x)), z: placement.z + (vertical ? Math.round(delta.z) : 0) };
      return { placement: next, valid: true };
    }
    const room = nearestRoom(this.world, target.x, target.z);
    const next = createPlacement({
      id: placement.id, kind: 'furniture', model: placement.model, room: room.id,
      x: room.minX + step(target.x - room.minX), z: room.minZ + step(target.z - room.minZ),
      rotation: placement.rotation, parts: placement.parts,
    });
    return { placement: next, valid: conflictsOf(this.world, next).length === 0 };
  }

  /** Escribe el resultado de un arrastre y devuelve el nuevo ID del objeto. */
  private commit(floor: FloorDef, { placement: before, part }: Drag, after: Placement): string {
    if (before.kind === 'door') {
      const connection = floor.connections.find(({ id }) => id === before.id)!;
      const shift = Math.round(after.x - before.x + after.z - before.z);
      connection.at += shift;
      connection.toAt += shift;
      this.shiftSigns(floor, before, shift);
      return before.id;
    }
    if (before.kind === 'wall') {
      const room = floor.rooms.find(({ id }) => id === before.room)!;
      const feature = room.northWall!.find(({ model, at }) => `${room.id}/${model}@${at}` === before.id)!;
      feature.at += Math.round(after.x - before.x);
      return `${room.id}/${feature.model}@${feature.at}`;
    }

    const origin = floor.rooms.find(({ id }) => id === before.room)!;
    const item = origin.furniture.find(({ id }) => `${origin.id}/${id}` === before.id)!;
    if (part) {
      item.parts = { ...item.parts, [part]: { ...item.parts?.[part], offset: after.parts[part]!.offset } };
      return before.id;
    }
    const room = this.world.rooms.find(({ id }) => id === after.room)!;
    item.at = [round(after.x - room.minX), round(after.z - room.minZ)];
    if (room.id === origin.id) return before.id;

    const target = floor.rooms.find(({ id }) => id === room.id)!;
    const portal = floor.portals.find(({ room: owner, stairs }) => owner === origin.id && stairs === item.id);
    origin.furniture.splice(origin.furniture.indexOf(item), 1);
    item.id = freeId(target.furniture, item.id);
    target.furniture.push(item);
    if (portal) Object.assign(portal, { room: target.id, stairs: item.id });
    return `${target.id}/${item.id}`;
  }

  /** Los carteles junto a una puerta la acompañan al moverla. */
  private shiftSigns(floor: FloorDef, { x, z, rotation }: Placement, shift: number): void {
    const vertical = rotation % 180 !== 0;
    const [reachX, reachZ] = vertical ? [2.3, 1.7] : [3.4, 0.8];
    for (const sign of this.world.signs) {
      if (Math.abs(sign.x - x) > reachX || Math.abs(sign.z - z) > reachZ) continue;
      const target = roomDef(floor, sign.room).signs!.find(({ id }) => `${sign.room}/sign/${id}` === sign.id)!;
      target.at = vertical ? [target.at[0], round(target.at[1] + shift)] : [round(target.at[0] + shift), target.at[1]];
    }
  }

  /** Dónde quedaría el modelo elegido en la paleta; las ventanas y pizarras se pegan al muro norte. */
  private preview(model: ModelId, { x, z }: Point): { placement: Placement; valid: boolean; room: Room; at: number | null } {
    const room = this.world.rooms.find((r) => x >= r.minX && x < r.maxX && z >= r.minZ - WALL_SNAP && z < r.minZ + WALL_SNAP) ?? nearestRoom(this.world, x, z);
    if (model === DOOR && this.brushRotation % 90 === 0) {
      const placement = createPlacement({ id: 'preview', kind: 'furniture', model, room: room.id, x: Math.round(x), z: Math.round(z), rotation: this.brushRotation % 180 });
      return { placement, valid: true, room, at: null };
    }
    if (isFeature(model) && this.brushRotation === 0 && x >= room.minX && x < room.maxX && Math.abs(z - room.minZ) <= WALL_SNAP) {
      const [width] = nominalSize(model);
      const at = Math.min(Math.max(Math.round(x - room.minX - width / 2), 0), room.maxX - room.minX - width);
      const placement = createPlacement({ id: 'preview', kind: 'wall', model, room: room.id, x: room.minX + at + width / 2, z: room.minZ });
      return { placement, valid: true, room, at };
    }
    const step = (value: number) => round(Math.round(value / this.snap) * this.snap);
    const placement = placeFurniture(room, { id: 'preview', model, at: [step(x - room.minX), step(z - room.minZ)], rotation: this.brushRotation });
    return { placement, valid: conflictsOf(this.world, placement).length === 0, room, at: null };
  }

  private async stamp(brush: Brush, ground: Point): Promise<void> {
    if (brush.kind === 'sign') {
      const { x, z, room: roomId, sign, text } = this.hang(this.newSign(brush.sign), ground.x, ground.z);
      const room = this.world.rooms.find(({ id }) => id === roomId)!;
      let target = '';
      const done = await this.change((floor) => {
        const owner = roomDef(floor, roomId);
        const next: SignDef = { id: freeId(owner.signs ?? [], sign ?? 'texto'), at: [round(x - room.minX), round(z - room.minZ)] };
        if (sign) next.sign = sign;
        else next.text = text!;
        owner.signs = [...(owner.signs ?? []), next];
        target = `${roomId}/sign/${next.id}`;
      });
      if (done) this.select({ kind: 'sign', target, part: null });
      return;
    }
    if (brush.kind !== 'model') return;
    const { model } = brush;
    const { room, at, placement } = this.preview(model, ground);
    await this.change((floor) => {
      if (at !== null && isFeature(model)) {
        const target = roomDef(floor, room.id);
        target.northWall = [...(target.northWall ?? []), { model, at }];
      } else if (model === DOOR && placement.rotation % 90 === 0) addDoor(floor, this.world, placement, room.id);
      else addPiece(floor, this.world, placement, room.id);
    });
  }

  private showPreview(placement: Placement, part: string | null, valid: boolean): void {
    const { overlay } = this.view.editing;
    void overlay.showGhost(placement);
    overlay.outlinePlacement(placement, part, valid ? 'valid' : 'invalid');
  }

  private onWheel({ deltaY }: WheelEvent): void {
    if (!this.active) return;
    this.zoom = Math.min(Math.max(this.zoom * (deltaY > 0 ? 0.87 : 1.15), 0.35), 2.5);
    this.view.editing.setZoom(this.zoom);
  }

  private onKeyDown(event: KeyboardEvent): void {
    if (!this.active) return;
    const command = event.ctrlKey || event.metaKey;
    if (command && event.code === 'KeyS') {
      event.preventDefault();
      void this.save();
      return;
    }
    if (event.target instanceof Element && event.target.closest('input, select')) return;
    if (command) {
      if (event.code === 'KeyZ') void (event.shiftKey ? this.redo() : this.undo());
      else if (event.code === 'KeyY') void this.redo();
      else if (event.code === 'KeyD') this.duplicate();
      else return;
      event.preventDefault();
    } else if (event.code in PAN_KEYS) {
      event.preventDefault();
      this.held.add(event.code);
    } else if (event.code === 'KeyR') void this.turn(event.shiftKey ? 15 : 90);
    else if (event.code === 'Delete' || event.code === 'Backspace') void this.remove();
    else if (event.code === 'Escape') {
      event.preventDefault();
      this.strokeStart = null;
      this.select(null);
      this.panel.say('');
    }
  }
}
