import { CHARACTERS, type CharacterId } from './characters.ts';
import { PASSING_GRADE } from './grading.ts';
import { ITEMS, type ItemId } from './items.ts';
import type { Task } from './tasks.ts';

const STORAGE_KEY = 'ecci-rpg:1';
const STARTING_MONEY = 3000;
const SHEETS_PER_PACK = 5;

export interface Print {
  file: string;
  /** De 0 a 100. */
  quality: number;
  /** Lo que decía el archivo al imprimirlo; falta en partidas antiguas. */
  code?: string;
}

/** Beca de una tarea según su nota; sin aprobar no paga. */
const scholarship = (reward: number, grade: number) => (grade >= PASSING_GRADE ? Math.round((reward * grade) / 100) : 0);

export type RecordId = 'snake' | 'bricks';

interface Save {
  character: CharacterId;
  money: number;
  sheets: number;
  items: Partial<Record<ItemId, number>>;
  /** Archivos de la computadora: ruta y contenido. */
  files: Record<string, string>;
  /** Tareas aprobadas. */
  tasks: string[];
  /** Mejor nota de cada tarea entregada. */
  grades: Record<string, number>;
  circuits: string[];
  prints: Print[];
  /** Dibujos de las pizarras, como imágenes PNG en base64. */
  boards: Record<string, string>;
  /** Mejor puntaje en cada juego de la consola. */
  records: Partial<Record<RecordId, number>>;
}

const fresh = (character: CharacterId, boards: Save['boards'] = {}): Save => ({
  character, money: STARTING_MONEY, sheets: 2, items: {}, files: {}, tasks: [], grades: {}, circuits: [], prints: [], boards, records: {},
});

function load(): Save {
  try {
    const stored = JSON.parse(localStorage.getItem(STORAGE_KEY) ?? 'null') as Partial<Save> | null;
    if (!stored?.character || !(stored.character in CHARACTERS)) return fresh('player');
    return { ...fresh(stored.character), ...stored };
  } catch {
    return fresh('player');
  }
}

/** Avance de la partida; se guarda en el navegador con cada cambio. */
export class Progress {
  private save = load();

  get state(): Readonly<Save> {
    return this.save;
  }

  /** Partida nueva. Las pizarras son del edificio y se conservan. */
  restart(character: CharacterId): void {
    this.save = fresh(character, this.save.boards);
    this.persist();
  }

  /** Partida nueva desde cero, también sin dibujos en las pizarras. */
  reset(): void {
    this.save = fresh(this.save.character);
    this.persist();
  }

  update(change: (state: Save) => void): void {
    change(this.save);
    this.persist();
  }

  count(item: ItemId): number {
    return this.save.items[item] ?? 0;
  }

  buy(item: ItemId): boolean {
    const { price } = ITEMS[item];
    if (this.save.money < price) return false;
    this.update((state) => {
      state.money -= price;
      if (item === 'hojas') state.sheets += SHEETS_PER_PACK;
      else state.items[item] = this.count(item) + 1;
    });
    return true;
  }

  consume(item: ItemId): boolean {
    if (this.count(item) === 0) return false;
    this.update((state) => { state.items[item] = this.count(item) - 1; });
    return true;
  }

  /** Pide prestado o devuelve un objeto. */
  setLoan(item: ItemId, borrowed: boolean): void {
    this.update((state) => { state.items[item] = borrowed ? 1 : 0; });
  }

  /** Guarda el puntaje si supera el anterior y dice si fue récord. */
  score(game: RecordId, points: number): boolean {
    if (points <= (this.save.records[game] ?? 0)) return false;
    this.update((state) => { state.records[game] = points; });
    return true;
  }

  /** Marca un circuito como resuelto; solo la primera vez paga y devuelve true. */
  solveCircuit(id: string, reward: number): boolean {
    if (this.save.circuits.includes(id)) return false;
    this.update((state) => {
      state.circuits.push(id);
      state.money += reward;
    });
    return true;
  }

  /** Entrega una impresión con su nota; paga lo que mejore la anterior y devuelve el pago. */
  handIn(print: Print, { id, reward }: Task, grade: number): number {
    const best = this.save.grades[id];
    const approved = this.save.tasks.includes(id);
    // En partidas antiguas una tarea aprobada sin nota ya cobró la beca entera.
    const paid = best === undefined ? (approved ? reward : 0) : scholarship(reward, best);
    const payment = Math.max(scholarship(reward, grade) - paid, 0);
    this.update((state) => {
      state.prints = state.prints.filter((other) => other !== print);
      state.grades[id] = Math.max(best ?? 0, grade);
      state.money += payment;
      if (grade >= PASSING_GRADE && !approved) state.tasks.push(id);
    });
    return payment;
  }

  private persist(): void {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(this.save));
    } catch (error) {
      console.warn('No se pudo guardar la partida.', error);
    }
  }
}
