import { isBlocked } from '../game/collision.ts';
import type { Player } from '../game/player.ts';
import { allConflicts, entrances, unreachable } from '../game/validate.ts';
import { compileBuilding } from '../world/compile.ts';
import { floorAt } from '../world/ground.ts';
import type { Building, BuildingDef, FloorDef } from '../world/types.ts';

const HISTORY_LIMIT = 100;

export interface EditResult {
  ok: boolean;
  message: string;
}

/** Mapa en edición: solo acepta cambios válidos y permite deshacerlos y guardarlos. */
export class MapDocument {
  private def: BuildingDef;
  private saved: string;
  private readonly past: string[] = [];
  private readonly future: string[] = [];
  private readonly building: Building;

  constructor(def: BuildingDef, building: Building) {
    this.def = def;
    this.building = building;
    this.saved = JSON.stringify(def);
  }

  get dirty(): boolean {
    return JSON.stringify(this.def) !== this.saved;
  }

  floor(id: string): FloorDef {
    return this.def.floors[id]!;
  }

  /** Aplica `change` a una copia y la adopta solo si el mapa resultante es válido. */
  edit(player: Player, change: (floor: FloorDef) => void): EditResult {
    const draft = structuredClone(this.def);
    try {
      change(draft.floors[player.floor]!);
    } catch (error) {
      return { ok: false, message: error instanceof Error ? error.message : String(error) };
    }
    const before = JSON.stringify(this.def);
    const result = this.adopt(draft, player);
    if (result.ok) {
      this.past.push(before);
      if (this.past.length > HISTORY_LIMIT) this.past.shift();
      this.future.length = 0;
    }
    return result;
  }

  undo(player: Player): EditResult {
    return this.travel(this.past, this.future, player, 'No hay nada que deshacer.');
  }

  redo(player: Player): EditResult {
    return this.travel(this.future, this.past, player, 'No hay nada que rehacer.');
  }

  async save(): Promise<EditResult> {
    const snapshot = JSON.stringify(this.def);
    try {
      const response = await fetch('/__maps', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(this.def.floors),
      });
      if (!response.ok) return { ok: false, message: `No se guardó: ${await response.text()}` };
    } catch {
      return { ok: false, message: 'No se guardó: el servidor de desarrollo no responde.' };
    }
    this.saved = snapshot;
    return { ok: true, message: 'Guardado en src/maps.' };
  }

  private travel(from: string[], to: string[], player: Player, empty: string): EditResult {
    const target = from.at(-1);
    if (!target) return { ok: false, message: empty };
    const current = JSON.stringify(this.def);
    const result = this.adopt(JSON.parse(target) as BuildingDef, player);
    if (result.ok) {
      from.pop();
      to.push(current);
    }
    return result;
  }

  private adopt(draft: BuildingDef, player: Player): EditResult {
    let next: Building;
    try {
      next = compileBuilding(draft);
    } catch (error) {
      return { ok: false, message: error instanceof Error ? error.message : String(error) };
    }
    const world = next.floors.get(player.floor)!;
    const [conflict] = allConflicts(world);
    if (conflict) return { ok: false, message: conflict };
    if (isBlocked(player.x, player.z, world.colliders) || floorAt(world, player.x, player.z) === null) {
      return { ok: false, message: 'Tu personaje está en ese lugar.' };
    }

    this.def = draft;
    Object.assign(this.building, next);
    const cut = unreachable(world, entrances(next, player.floor)[0]!);
    return { ok: true, message: cut.length > 0 ? `Aviso: no se puede llegar a ${cut.slice(0, 3).join(', ')}` : '' };
  }
}
