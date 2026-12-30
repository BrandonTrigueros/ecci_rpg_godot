import JSCPP from 'JSCPP';

export interface RunResult {
  output: string;
  error: string | null;
}

const TIME_LIMIT_MS = 3000;
const OUTPUT_LIMIT = 20_000;

/** Adapta C habitual a lo que admite el intérprete, sin cambiar el número de líneas. */
const prepare = (code: string): string =>
  code
    .normalize('NFD')
    .replace(/[^\x00-\x7f]/g, '')
    .replace(/\(\s*void\s*\)/g, '()')
    // El intérprete borra los espacios que siguen a una coma, incluso dentro de un texto.
    .replace(/"(?:\\.|[^"\\\n])*"/g, (text) => text.replace(/, +/g, (gap) => `,${'\\x20'.repeat(gap.length - 1)}`));

function explain(message: string): string {
  const parsing = /Parsing Failure:\s*line (\d+)/.exec(message);
  if (parsing) return `Error de sintaxis cerca de la línea ${parsing[1]}. Revisa también la anterior: puede faltar un ; o una llave.`;
  const place = /^(\d+):\d+ /.exec(message);
  const line = place ? `Línea ${place[1]}: ` : '';
  if (message.includes('Time limit')) return 'El programa tardó demasiado: ¿hay un bucle infinito?';
  if (message.includes('must return a value')) return 'Falta el return de una función (main termina con return 0;).';
  const missing = /variable (\w+) does not exist/.exec(message);
  if (missing) return `${line}"${missing[1]}" no está declarada.`;
  if (message.includes('overflow of Infinity')) return `${line}división entre cero.`;
  if (message.includes('Memory overflow')) return `${line}memoria fuera de rango. Para leer en un arreglo: scanf a una variable y luego v[i] = x;`;
  if (message.includes('struct')) return `${line}este compilador no admite struct.`;
  return message;
}

export function runProgram(code: string, input: string): RunResult {
  let output = '';
  const write = (text: string) => {
    output += text;
    if (output.length > OUTPUT_LIMIT) throw new Error('El programa imprimió demasiado texto.');
  };
  try {
    JSCPP.run(prepare(code), input, { stdio: { write }, maxTimeout: TIME_LIMIT_MS });
    return { output, error: null };
  } catch (error) {
    return { output, error: explain(error instanceof Error ? error.message : String(error)) };
  }
}
