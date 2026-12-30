import { button, h } from '../ui/dom.ts';
import { partBoxes } from '../world/placement.ts';
import type { FloorId, FurnitureDef, ModelId, RoomDef, SignDef, SignId, WallFeatureId } from '../world/types.ts';
import { CATALOG, FLOORS, modelName, partName, SIGNS } from './catalog.ts';
import type { Brush, Editor, Selection } from './editor.ts';

const SNAPS = { Libre: 0.01, Fino: 0.05, 'Media celda': 0.5 };

/** Panel lateral del editor: paleta, jerarquía y propiedades de la selección. */
export class EditorPanel {
  private readonly editor: Editor;
  private readonly root = h('aside', { className: 'editor-panel' });
  private readonly message = h('output');
  private readonly inspector = h('div', { className: 'inspector' });
  private readonly tree = h('div', { className: 'tree' });
  private readonly palette = h('div', { className: 'palette' });
  private readonly history = h('div', { className: 'row' });
  private group = 'Paredes';

  constructor(editor: Editor) {
    this.editor = editor;
    this.root.hidden = true;
    const snap = h('select', { onchange: () => { editor.snap = Number(snap.value); } },
      ...Object.entries(SNAPS).map(([name, value]) => h('option', { value: String(value), selected: value === editor.snap }, name)));
    this.root.append(
      h('header', {}, h('strong', {}, 'Editor de mapa'), button('Cerrar (F2)', () => editor.toggle())),
      this.history,
      h('label', {}, 'Ajuste', snap),
      this.message,
      this.inspector,
      h('div', { className: 'editor-body' },
        h('details', { open: true }, h('summary', {}, 'Añadir'), this.palette),
        h('details', { open: true }, h('summary', {}, 'Jerarquía'), this.tree)),
      h('footer', {}, 'WASD: cámara · Rueda: zoom · R: girar 90° · Mayús+R: 15° · Supr: borrar · Ctrl+D: duplicar'),
    );
    document.body.append(this.root);
  }

  partsOf(model: ModelId): string[] {
    return Object.keys(partBoxes(model).pieces);
  }

  setVisible(visible: boolean): void {
    this.root.hidden = !visible;
  }

  say(text: string, error = false): void {
    this.message.textContent = text;
    this.message.classList.toggle('bad', error);
  }

  render(): void {
    if (this.root.hidden) return;
    const { editor } = this;
    this.history.replaceChildren(
      button('Deshacer', () => void editor.undo()), button('Rehacer', () => void editor.redo()),
      button(editor.dirty ? 'Guardar *' : 'Guardar', () => void editor.save(), 'primary'),
    );
    this.renderPalette();
    this.renderTree();
    this.inspector.replaceChildren(...this.inspect(editor.selection));
  }

  private renderPalette(): void {
    const tabs = [...Object.keys(CATALOG).slice(0, 1), 'Suelo', 'Carteles', ...Object.keys(CATALOG).slice(1)].map((name) => {
      const tab = button(name, () => {
        this.group = name;
        this.renderPalette();
      });
      tab.setAttribute('aria-pressed', String(name === this.group));
      return tab;
    });
    this.palette.replaceChildren(h('div', { className: 'tabs' }, ...tabs), h('div', { className: 'models' }, ...this.paletteItems()));
    if (this.group !== 'Suelo') return;
    const fence = h('input', { type: 'checkbox', checked: this.editor.fence, onchange: () => { this.editor.fence = fence.checked; } });
    this.palette.append(h('label', { className: 'check' }, fence, 'Rodear de paredes el suelo nuevo'));
  }

  private paletteItems(): HTMLElement[] {
    const item = (brush: Brush, name: string, src: string | null) => {
      const entry = h('button', { type: 'button', onclick: () => this.editor.pickBrush(brush) }, name);
      if (src) entry.prepend(h('img', { src, alt: '', loading: 'lazy' }));
      entry.setAttribute('aria-pressed', String(JSON.stringify(this.editor.brush) === JSON.stringify(brush)));
      return entry;
    };
    if (this.group === 'Suelo') {
      return [
        ...Object.entries(FLOORS).map(([floor, name]) => item({ kind: 'floor', floor: floor as FloorId }, name, `/floors/${floor}_1.png`)),
        item({ kind: 'floor', floor: null }, 'Quitar suelo', null),
      ];
    }
    if (this.group === 'Carteles') {
      return [
        item({ kind: 'sign', sign: null }, 'Texto propio', null),
        ...Object.entries(SIGNS).map(([sign, name]) => item({ kind: 'sign', sign: sign as SignId }, name, `/signs/${sign}.png`)),
      ];
    }
    return Object.entries(CATALOG[this.group]!).map(([model, name]) => item({ kind: 'model', model: model as ModelId }, name, `/props/${model}.png`));
  }

  /** Habitación > mueble > pieza. Solo se despliega la rama seleccionada. */
  private renderTree(): void {
    const { editor } = this;
    const { selection } = editor;
    const node = (label: string, target: Selection) => {
      const entry = button(label, () => editor.select(target));
      entry.setAttribute('aria-pressed', String(selection?.target === target.target && selection.part === target.part));
      return entry;
    };
    this.tree.replaceChildren(...editor.floor.rooms.map((room) => {
      const branch = h('div', {}, node(room.name, { kind: 'room', target: room.id, part: null }));
      const open = selection && (selection.target === room.id || selection.target.startsWith(`${room.id}/`));
      if (!open) return branch;
      const children = h('div', { className: 'branch' });
      for (const { model, at } of room.northWall ?? []) {
        children.append(node(`${modelName(model)} (muro)`, { kind: 'wall', target: `${room.id}/${model}@${at}`, part: null }));
      }
      for (const sign of room.signs ?? []) {
        children.append(node(`Cartel: ${sign.sign ? SIGNS[sign.sign] : sign.text}`, { kind: 'sign', target: `${room.id}/sign/${sign.id}`, part: null }));
      }
      for (const item of room.furniture) {
        const target = `${room.id}/${item.id}`;
        children.append(node(`${modelName(item.model)} · ${item.id}`, { kind: 'furniture', target, part: null }));
        if (selection.target !== target) continue;
        const parts = this.partsOf(item.model).filter((part) => !item.parts?.[part]?.hidden);
        children.append(h('div', { className: 'branch' }, ...parts.map((part) => node(partName(part), { kind: 'furniture', target, part }))));
      }
      branch.append(children);
      return branch;
    }));
    this.tree.querySelector('[aria-pressed="true"]')?.scrollIntoView({ block: 'nearest' });
  }

  private inspect(selection: Selection | null): HTMLElement[] {
    if (!selection) return [h('p', {}, 'Haz clic en algo para elegirlo. Un segundo clic elige la pieza que tocas, como la laptop de un escritorio.')];
    if (selection.kind === 'room') return this.inspectRoom(selection.target);
    if (selection.kind === 'door') return this.inspectDoor(selection.target);
    if (selection.kind === 'wall') return this.inspectWall(selection.target);
    if (selection.kind === 'sign') return this.inspectSign(selection.target);
    const found = this.editor.furnitureOf(selection.target);
    return found ? this.inspectFurniture(found.item, selection.part) : [];
  }

  private inspectFurniture(item: FurnitureDef, part: string | null): HTMLElement[] {
    const { editor } = this;
    const rotation = (part ? item.parts?.[part]?.rotation : item.rotation) ?? 0;
    const angle = h('input', { type: 'number', min: '0', max: '359', step: '5', value: String(rotation), onchange: () => void editor.setRotation(Number(angle.value)) });
    const rows: HTMLElement[] = [
      h('h4', {}, part ? `${partName(part)} de ${modelName(item.model)}` : modelName(item.model)),
      h('div', { className: 'row' }, h('label', {}, 'Giro', angle), button('+90°', () => void editor.turn(90)), button('+15°', () => void editor.turn(15))),
      h('div', { className: 'row' }, ...(part ? [] : [button('Duplicar', () => editor.duplicate())]), button('Eliminar', () => void editor.remove(), 'bad')),
    ];
    if (!part && item.parts) {
      rows.push(button('Restaurar sus piezas', () => void editor.change((floor) => {
        for (const room of floor.rooms) for (const other of room.furniture) if (`${room.id}/${other.id}` === editor.selection?.target) delete other.parts;
      })));
    }
    return rows;
  }

  private inspectRoom(id: string): HTMLElement[] {
    const { editor } = this;
    const room = editor.floor.rooms.find((candidate) => candidate.id === id);
    if (!room) return [];
    const edit = (change: (target: RoomDef) => void) =>
      void editor.change((floor) => change(floor.rooms.find((candidate) => candidate.id === id)!));
    const name = h('input', { type: 'text', value: room.name, maxLength: 40, onchange: () => edit((target) => { target.name = name.value.trim() || room.name; }) });
    const size = (axis: 0 | 1) => {
      const input = h('input', { type: 'number', min: '2', max: '120', value: String(room.size[axis]), onchange: () =>
        edit((target) => { target.size = axis === 0 ? [Number(input.value), target.size[1]] : [target.size[0], Number(input.value)]; }) });
      return input;
    };
    const floor = h('select', { onchange: () => edit((target) => { target.floor = floor.value as FloorId; }) },
      ...Object.entries(FLOORS).map(([value, label]) => h('option', { value, selected: value === room.floor }, label)));
    const visible = h('input', { type: 'checkbox', checked: room.visible ?? false, onchange: () => edit((target) => { target.visible = visible.checked; }) });
    const restore = (key: 'walls' | 'tiles', label: string) => (room[key] ? [button(label, () => edit((target) => { delete target[key]; }))] : []);
    return [
      h('h4', {}, 'Habitación'), h('label', {}, 'Nombre', name),
      h('div', { className: 'row' }, h('label', {}, 'Ancho', size(0)), h('label', {}, 'Fondo', size(1))),
      h('label', {}, 'Suelo', floor), h('label', { className: 'check' }, visible, 'Siempre visible desde fuera'),
      h('div', { className: 'row' },
        ...restore('walls', 'Restaurar sus paredes'), ...restore('tiles', 'Restaurar su suelo'),
        button('Eliminar habitación', () => void editor.removeRoom(id), 'bad')),
    ];
  }

  private inspectDoor(id: string): HTMLElement[] {
    const { editor } = this;
    if (!editor.floor.connections.some((candidate) => candidate.id === id)) return [];
    return [
      h('h4', {}, 'Puerta'), h('p', {}, 'Arrástrala a lo largo del muro para moverla; sus carteles la acompañan. Al eliminarla queda el paso abierto.'),
      button('Eliminar', () => void editor.remove(), 'bad'),
    ];
  }

  private inspectSign(target: string): HTMLElement[] {
    const { editor } = this;
    const found = editor.signOf(target);
    if (!found) return [];
    const { room, sign } = found;
    const edit = (change: (next: SignDef) => void) => void editor.change((floor) => {
      change(floor.rooms.find(({ id }) => id === room.id)!.signs!.find(({ id }) => id === sign.id)!);
    });
    const kind = h('select', { onchange: () => edit((next) => {
      delete next.sign;
      delete next.text;
      if (kind.value) next.sign = kind.value as SignId;
      else next.text = sign.sign ? SIGNS[sign.sign] : (sign.text ?? 'NUEVO');
    }) }, ...[['', 'Texto propio'], ...Object.entries(SIGNS)].map(([value, name]) => h('option', { value, selected: value === (sign.sign ?? '') }, name!)));
    const text = h('input', { type: 'text', value: sign.text ?? '', maxLength: 24, onchange: () => edit((next) => { next.text = text.value.trim() || 'NUEVO'; }) });
    return [
      h('h4', {}, 'Cartel'), h('label', {}, 'Dibujo', kind), ...(sign.sign ? [] : [h('label', {}, 'Texto', text)]),
      h('p', {}, 'Arrástralo para moverlo; cerca de una pared se pega a ella.'), button('Eliminar', () => void editor.remove(), 'bad'),
    ];
  }

  private inspectWall(target: string): HTMLElement[] {
    const { editor } = this;
    const tools = h('div', { className: 'row' },
      button('Girar 90°', () => void editor.turn(90)), button('Duplicar', () => editor.duplicate()), button('Eliminar', () => void editor.remove(), 'bad'));
    const found = editor.featureOf(target);
    if (found) {
      return [h('h4', {}, `${modelName(found.feature.model)} en el muro`), h('p', {}, 'Arrástrala a lo largo del muro. Al eliminarla vuelve la pared lisa; elimínala otra vez para abrir el hueco.'), tools];
    }
    if (!editor.isPlain(target)) return [];
    const plain = (['wall_1x1', 'lowWall_1x1', 'sideWall_1x1'] as const).map((model) => button(modelName(model), () => void editor.replaceWall(target, model)));
    const features = editor.featuresFor(target).map(({ model, room, at }) => button(modelName(model), () => void editor.change((floor) => {
      const owner = floor.rooms.find(({ id }) => id === room)!;
      owner.northWall = [...(owner.northWall ?? []), { model: model as WallFeatureId, at }];
    })));
    return [
      h('h4', {}, 'Pared'), tools, h('p', {}, 'Arrástrala para moverla. Cambiar este tramo por:'),
      h('div', { className: 'tabs' }, ...plain, ...features, button('Original', () => void editor.replaceWall(target))),
    ];
  }
}
