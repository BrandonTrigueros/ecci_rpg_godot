import type { RunResult } from './cProgram.ts';
import type { SkillId, Task } from './tasks.ts';

export const PASSING_GRADE = 70;
const WEIGHTS = { output: 60, implementation: 30, presentation: 10 };
/** Crédito de una salida con los datos correctos pero con texto o decimales de más. */
const FORMAT_CREDIT = 0.85;

export type Verdict = 'right' | 'format' | 'wrong';

export interface Review {
  grade: number;
  output: number;
  implementation: number;
  presentation: number;
  cases: { input: string; expected: string; received: string; verdict: Verdict }[];
  skills: { label: string; met: boolean }[];
  comment: string;
}

const withoutComments = (code: string) => code.replace(/\/\*[\s\S]*?\*\/|\/\/.*$/gm, ' ');
const withoutTexts = (code: string) => code.replace(/"(?:\\.|[^"\\\n])*"/g, '""');

/** Funciones del programa con su cuerpo, buscando la llave que las cierra. */
function functions(code: string): { name: string; body: string }[] {
  return [...code.matchAll(/\b(\w+)\s*\([^;{}()]*\)\s*\{/g)]
    .filter(([, name]) => !['if', 'for', 'while', 'switch'].includes(name!))
    .map((match) => {
      const start = match.index + match[0].length;
      let depth = 1;
      let end = start;
      for (; end < code.length && depth > 0; end++) depth += code[end] === '{' ? 1 : code[end] === '}' ? -1 : 0;
      return { name: match[1]!, body: code.slice(start, end) };
    });
}

const loops = (code: string) => (code.match(/\b(for|while)\b/g) ?? []).length;

/** Lo que la profesora busca en el código, sin exigir una forma concreta de escribirlo. */
const SKILLS: Record<SkillId, { label: string; met: (code: string) => boolean }> = {
  prints: { label: 'Muestra el resultado con printf', met: (code) => /\bprintf\s*\(/.test(code) },
  reads: { label: 'Lee los datos con scanf', met: (code) => /\bscanf\s*\(/.test(code) },
  decimals: { label: 'Divide con decimales', met: (code) => /\d\.\d|\(\s*(float|double)\s*\)|\b(float|double)\s+\w+/.test(code) },
  loops: { label: 'Usa un ciclo', met: (code) => loops(code) > 0 },
  decides: { label: 'Decide con if', met: (code) => /\bif\s*\(|\?[^:]+:/.test(code) },
  modulo: { label: 'Comprueba divisores con %', met: (code) => /[\w)\]]\s*%\s*[\w(]/.test(code) },
  recursion: { label: 'La función se llama a sí misma', met: (code) => functions(code).some(({ name, body }) => new RegExp(`\\b${name}\\s*\\(`).test(body)) },
  pointers: { label: 'Cambia los valores a través de punteros', met: (code) => (code.match(/(?:^|[;{}])\s*\*\s*\w+\s*=[^=]/gm) ?? []).length >= 2 },
  sorts: { label: 'Compara elementos y recorre el arreglo varias veces', met: (code) => loops(code) >= 3 && /\]\s*[<>]|[<>]=?\s*\w+\s*\[/.test(code) },
};

const tokens = (text: string): string[] =>
  text.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().match(/-?\d+(?:\.\d+)?|[a-z]+/g) ?? [];

function sameToken(a: string, b: string): boolean {
  if (a === b) return true;
  const [x, y] = [Number(a), Number(b)];
  return !Number.isNaN(x) && !Number.isNaN(y) && Math.abs(x - y) <= 0.0051;
}

/** Ignora espacios, saltos, mayúsculas, tildes y signos; el texto añadido resta un poco. */
export function compareOutput(received: string, expected: string, input: string): Verdict {
  const [got, wanted, given] = [tokens(received), tokens(expected), tokens(input)];
  if (got.length === wanted.length && got.every((token, i) => token === wanted[i])) return 'right';
  let found = 0;
  for (const token of got) {
    if (found < wanted.length && sameToken(token, wanted[found]!)) found++;
    // Un "no" o un número ajeno a la entrada cambian la respuesta: no son adorno.
    else if (token === 'no' || (/\d/.test(token) && !given.includes(token))) return 'wrong';
  }
  return found === wanted.length && found > 0 ? 'format' : 'wrong';
}

/** `results` sigue el orden de las pruebas y puede terminar antes si el programa falló. */
export function reviewTask(task: Task, code: string, quality: number, results: readonly RunResult[]): Review {
  const cases = [...task.tests, ...task.review].map(({ input, output }, i) => {
    const result = results[i];
    const failed = !result || result.error !== null;
    return {
      input, expected: output,
      received: result?.error ?? (result ? result.output.trim() || '(nada)' : 'No se llegó a ejecutar'),
      verdict: failed ? ('wrong' as const) : compareOutput(result.output, output, input),
    };
  });
  const credit = { right: 1, format: FORMAT_CREDIT, wrong: 0 };
  const passed = cases.reduce((total, { verdict }) => total + credit[verdict], 0) / cases.length;

  const source = withoutTexts(withoutComments(code));
  const skills = task.skills.map((id) => ({ label: SKILLS[id].label, met: SKILLS[id].met(source) }));
  const shown = skills.filter(({ met }) => met).length / skills.length;

  const crashed = results.find(({ error }) => error !== null)?.error;
  const output = Math.round(WEIGHTS.output * passed);
  // Un buen planteamiento que no llega a funcionar solo vale la mitad.
  const implementation = Math.round(WEIGHTS.implementation * shown * (passed > 0 ? 1 : 0.5));
  const presentation = Math.round((WEIGHTS.presentation * quality) / 100);
  const grade = output + implementation + presentation;
  return { grade, output, implementation, presentation, cases, skills, comment: comment(grade, crashed, cases, skills) };
}

function comment(grade: number, crashed: string | null | undefined, cases: Review['cases'], skills: Review['skills']): string {
  if (crashed) return `No me corrió: ${crashed}`;
  const missing = skills.find(({ met }) => !met);
  const wrong = cases.filter(({ verdict }) => verdict === 'wrong').length;
  if (wrong > 0) return `Fallan ${wrong} de ${cases.length} casos.${missing ? ` Además: "${missing.label}" es lo que faltó.` : ' Revisa los que marqué en rojo.'}`;
  if (missing) return `La salida está bien, pero esperaba otra solución: ${missing.label.toLowerCase()}.`;
  if (cases.some(({ verdict }) => verdict === 'format')) return 'Bien resuelta. Cuida el formato: imprime solo lo que se pide.';
  return grade >= 98 ? 'Impecable. Así se hace.' : 'Muy bien resuelta. La próxima, imprímela mejor.';
}
