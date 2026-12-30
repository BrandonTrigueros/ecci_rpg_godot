/** Habilidades que la profesora busca en el código; se comprueban en grading.ts. */
export type SkillId = 'prints' | 'reads' | 'decimals' | 'loops' | 'decides' | 'modulo' | 'recursion' | 'pointers' | 'sorts';

interface Test {
  input: string;
  output: string;
}

export interface Task {
  id: string;
  file: string;
  title: string;
  /** Página del navegador con la teoría. */
  theory: string;
  skills: readonly SkillId[];
  reward: number;
  statement: string;
  starter: string;
  tests: readonly Test[];
  /** Casos que solo usa la profesora al revisar. */
  review: readonly Test[];
}

const program = (statement: string, body: string): string =>
  `/*\n${statement.split('\n').map((line) => ` * ${line}`).join('\n')}\n */\n#include <stdio.h>\n\n${body}`;

const task = (data: Omit<Task, 'starter'>, body: string): Task => ({ ...data, starter: program(data.statement, body) });

/** Tareas de programación: cada una es un archivo de la carpeta "tareas" de la computadora. */
export const TASKS: readonly Task[] = [
  task(
    {
      id: 'hola', theory: 'c.ecci', skills: ['prints'], review: [],
      file: 'tareas/1_hola.c', title: 'Hola, ECCI', reward: 300,
      statement: 'Imprime exactamente: Hola, ECCI!',
      tests: [{ input: '', output: 'Hola, ECCI!' }],
    },
    'int main() {\n  // Escribe tu codigo aqui\n\n  return 0;\n}\n',
  ),
  task(
    {
      id: 'promedio', theory: 'numeros.ecci', skills: ['reads', 'decimals', 'prints'],
      review: [{ input: '0 0 100', output: '33.33' }, { input: '71 72 74', output: '72.33' }],
      file: 'tareas/2_promedio.c', title: 'Promedio del semestre', reward: 500,
      statement: 'Lee tres notas enteras e imprime su promedio\ncon dos decimales.\nEjemplo: 70 80 95  ->  81.67',
      tests: [{ input: '70 80 95', output: '81.67' }, { input: '100 100 100', output: '100.00' }, { input: '65 70 68', output: '67.67' }],
    },
    'int main() {\n  int a, b, c;\n  scanf("%d %d %d", &a, &b, &c);\n\n  // Cuidado: 5 / 2 es 2, pero 5 / 2.0 es 2.5\n\n  return 0;\n}\n',
  ),
  task(
    {
      id: 'fizzbuzz', theory: 'ciclos.ecci', skills: ['loops', 'modulo', 'decides'],
      review: [{ input: '3', output: '1\n2\nFizz' }, { input: '10', output: '1\n2\nFizz\n4\nBuzz\nFizz\n7\n8\nFizz\nBuzz' }],
      file: 'tareas/3_fizzbuzz.c', title: 'FizzBuzz', reward: 700,
      statement: 'Lee n e imprime los numeros de 1 a n, uno por linea.\nMultiplos de 3: Fizz. Multiplos de 5: Buzz.\nMultiplos de ambos: FizzBuzz.',
      tests: [{ input: '5', output: '1\n2\nFizz\n4\nBuzz' }, { input: '15', output: '1\n2\nFizz\n4\nBuzz\nFizz\n7\n8\nFizz\nBuzz\n11\nFizz\n13\n14\nFizzBuzz' }],
    },
    'int main() {\n  int n;\n  scanf("%d", &n);\n\n  for (int i = 1; i <= n; i++) {\n    printf("%d\\n", i);\n  }\n\n  return 0;\n}\n',
  ),
  task(
    {
      id: 'primo', theory: 'primos.ecci', skills: ['loops', 'modulo', 'decides'],
      review: [{ input: '13', output: 'primo' }, { input: '25', output: 'no es primo' }, { input: '91', output: 'no es primo' }],
      file: 'tareas/4_primo.c', title: 'Numeros primos', reward: 900,
      statement: 'Lee un entero n (n >= 1).\nImprime "primo" o "no es primo".\nRecuerda: 1 no es primo.',
      tests: [{ input: '7', output: 'primo' }, { input: '9', output: 'no es primo' }, { input: '1', output: 'no es primo' }, { input: '2', output: 'primo' }, { input: '97', output: 'primo' }],
    },
    'int esPrimo(int n) {\n  // Devuelve 1 si n es primo y 0 si no\n  return 0;\n}\n\nint main() {\n  int n;\n  scanf("%d", &n);\n\n  if (esPrimo(n)) printf("primo\\n");\n  else printf("no es primo\\n");\n\n  return 0;\n}\n',
  ),
  task(
    {
      id: 'factorial', theory: 'recursion.ecci', skills: ['recursion', 'decides'],
      review: [{ input: '1', output: '1' }, { input: '7', output: '5040' }],
      file: 'tareas/5_factorial.c', title: 'Factorial recursivo', reward: 900,
      statement: 'Completa la funcion recursiva factorial.\n0! = 1   y   n! = n * (n-1)!',
      tests: [{ input: '5', output: '120' }, { input: '0', output: '1' }, { input: '10', output: '3628800' }],
    },
    'int factorial(int n) {\n  // Caso base y caso recursivo\n  return 0;\n}\n\nint main() {\n  int n;\n  scanf("%d", &n);\n  printf("%d\\n", factorial(n));\n  return 0;\n}\n',
  ),
  task(
    {
      id: 'intercambio', theory: 'punteros.ecci', skills: ['pointers'],
      review: [{ input: '100 -5', output: '-5 100' }, { input: '1 2', output: '2 1' }],
      file: 'tareas/6_punteros.c', title: 'Punteros: intercambio', reward: 1100,
      statement: 'Completa intercambiar para que cambie los valores\nde dos variables usando punteros.\nEjemplo: 3 8  ->  8 3',
      tests: [{ input: '3 8', output: '8 3' }, { input: '-1 0', output: '0 -1' }],
    },
    'void intercambiar(int *a, int *b) {\n  // *a es el valor al que apunta a\n}\n\nint main() {\n  int x, y;\n  scanf("%d %d", &x, &y);\n  intercambiar(&x, &y);\n  printf("%d %d\\n", x, y);\n  return 0;\n}\n',
  ),
  task(
    {
      id: 'ordenar', theory: 'burbuja.ecci', skills: ['sorts'],
      review: [{ input: '5\n5 4 3 2 1', output: '1 2 3 4 5' }, { input: '3\n-1 -7 -4', output: '-7 -4 -1' }],
      file: 'tareas/7_burbuja.c', title: 'Ordenamiento burbuja', reward: 1500,
      statement: 'Lee n (maximo 20) y luego n enteros.\nImprimelos de menor a mayor separados por un espacio.\nEjemplo: 4  9 2 7 1  ->  1 2 7 9',
      tests: [{ input: '4\n9 2 7 1', output: '1 2 7 9' }, { input: '1\n5', output: '5' }, { input: '6\n3 3 -2 10 0 3', output: '-2 0 3 3 3 10' }],
    },
    'int main() {\n  int n, x;\n  int v[20];\n  scanf("%d", &n);\n  for (int i = 0; i < n; i++) {\n    scanf("%d", &x);\n    v[i] = x;\n  }\n\n  // Ordena v aqui\n\n  for (int i = 0; i < n; i++) printf("%d ", v[i]);\n  printf("\\n");\n  return 0;\n}\n',
  ),
];

const NOTES = `Notas para sobrevivir el semestre

- Las tareas estan en la carpeta "tareas". Usa Probar para ver si
  tu programa cumple con los ejemplos.
- Cuando funcione, imprimela y entregasela a la profesora: camina
  por el Laboratorio 101. Ella pone la nota y la beca depende de eso.
- Puedes volver a entregar una tarea para subir la nota.
- La impresora necesita hojas: se compran en la tienda del segundo piso.
- El navegador tiene la teoria de cada tarea y la de los circuitos.
`;

export const DEFAULT_FILES: Readonly<Record<string, string>> = {
  ...Object.fromEntries(TASKS.map(({ file, starter }) => [file, starter])),
  'documentos/notas.txt': NOTES,
};
