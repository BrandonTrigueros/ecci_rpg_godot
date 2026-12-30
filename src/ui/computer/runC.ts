import type { RunResult } from '../../game/cProgram.ts';
import type { RunRequest } from './cWorker.ts';

const HARD_LIMIT_MS = 15_000;

let worker: Worker | null = null;
let nextId = 0;

/** Ejecuta un programa de C en segundo plano, una vez por entrada, sin poder congelar el juego. */
export function runC(code: string, inputs: readonly string[]): Promise<RunResult[]> {
  const active = (worker ??= new Worker(new URL('./cWorker.ts', import.meta.url), { type: 'module' }));
  const id = nextId++;
  return new Promise((resolve) => {
    const finish = (results: RunResult[]) => {
      clearTimeout(timer);
      active.removeEventListener('message', receive);
      active.removeEventListener('error', fail);
      resolve(results);
    };
    const discard = (error: string) => {
      active.terminate();
      if (worker === active) worker = null;
      finish([{ output: '', error }]);
    };
    const receive = ({ data }: MessageEvent<{ id: number; results: RunResult[] }>) => {
      if (data.id === id) finish(data.results);
    };
    const fail = () => discard('El compilador se cerró de forma inesperada.');
    const timer = setTimeout(() => discard('El programa tardó demasiado y se detuvo.'), HARD_LIMIT_MS);
    active.addEventListener('message', receive);
    active.addEventListener('error', fail);
    active.postMessage({ id, code, inputs } satisfies RunRequest);
  });
}
