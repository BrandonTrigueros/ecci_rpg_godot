/** Los bloques que empiezan con `$ ` son código; los que empiezan con `> `, enlaces a otra página. */
export interface WebPage {
  url: string;
  title: string;
  blocks: readonly string[];
}

export const HOME = 'inicio.ecci';

export const WEB_PAGES: readonly WebPage[] = [
  {
    url: HOME, title: 'Portal ECCI',
    blocks: [
      'Bienvenido a la red de la escuela. Escribe una dirección o busca un tema arriba.',
      '> tareas.ecci', '> c.ecci', '> numeros.ecci', '> ciclos.ecci', '> primos.ecci', '> recursion.ecci', '> punteros.ecci', '> burbuja.ecci',
      '> circuitos.ecci', '> filtros.ecci', '> logica.ecci', '> impresora.ecci', '> tienda.ecci',
    ],
  },
  {
    url: 'c.ecci', title: 'Manual rápido de C',
    blocks: [
      'Todo programa empieza en main y termina con return 0.',
      '$ #include <stdio.h>\n\nint main() {\n  printf("Hola\\n");\n  return 0;\n}',
      'Leer un entero: scanf necesita la dirección de la variable, por eso lleva &.',
      '$ int n;\nscanf("%d", &n);',
      'Formatos de printf: %d entero, %.2f decimal con dos cifras, %c carácter, %s texto.',
      'División: entre enteros se descarta la parte decimal. Divide entre 2.0 para conservarla.',
      '$ printf("%.2f\\n", (7 + 8) / 2.0);',
      'Repetir con for y decidir con if. El operador % da el residuo.',
      '$ for (int i = 1; i <= 10; i++) {\n  if (i % 2 == 0) printf("%d es par\\n", i);\n}',
      'Recursión: una función que se llama a sí misma necesita un caso base que la detenga.',
      '> numeros.ecci', '> ciclos.ecci',
    ],
  },
  {
    url: 'numeros.ecci', title: 'Números y decimales',
    blocks: [
      'Un int guarda enteros; un float o un double, decimales.',
      'Si divides dos enteros, C tira los decimales: 7 / 2 vale 3. Basta con que uno de los dos sea decimal.',
      '$ int suma = 15;\nprintf("%.2f\\n", suma / 2.0);   // 7.50',
      '%.2f redondea a dos decimales al imprimir. El valor de la variable no cambia.',
      'Para leer varios números en una sola instrucción, repite el formato y las direcciones.',
      '$ int x, y;\nscanf("%d %d", &x, &y);',
    ],
  },
  {
    url: 'ciclos.ecci', title: 'Ciclos y decisiones',
    blocks: [
      'for repite un bloque llevando la cuenta: inicio, condición para seguir y paso.',
      '$ for (int i = 1; i <= 3; i++) {\n  printf("vuelta %d\\n", i);\n}',
      'a % b es el residuo de dividir a entre b. Si da 0, a es múltiplo de b.',
      'if, else if y else se prueban de arriba hacia abajo y solo se ejecuta el primero que se cumpla.',
      '$ if (n % 14 == 0) printf("de 2 y de 7\\n");\nelse if (n % 2 == 0) printf("solo de 2\\n");\nelse printf("%d\\n", n);',
      'Por eso el caso más exigente va primero: si lo pones al final, otro se le adelanta.',
    ],
  },
  {
    url: 'primos.ecci', title: 'Divisores y primos',
    blocks: [
      'Un primo tiene exactamente dos divisores: 1 y él mismo. Por eso el 1 no es primo.',
      'Para saber si n es primo, busca algún divisor entre 2 y n - 1. En cuanto aparece uno, ya sabes la respuesta.',
      'No hace falta llegar tan lejos: si n = a · b, uno de los dos no pasa de la raíz de n. Basta probar mientras i · i <= n.',
      'return termina la función en el acto, incluso dentro de un ciclo.',
      '$ int tienePar(int a, int b) {\n  if (a % 2 == 0) return 1;\n  if (b % 2 == 0) return 1;\n  return 0;\n}',
    ],
  },
  {
    url: 'recursion.ecci', title: 'Recursión',
    blocks: [
      'Una función recursiva se llama a sí misma con un problema más pequeño.',
      'Siempre necesita un caso base que responda sin llamarse. Sin él no termina nunca.',
      'Ejemplo: sumar los números de 1 a n es n más la suma de 1 a n - 1.',
      '$ int suma(int n) {\n  if (n == 0) return 0;\n  return n + suma(n - 1);\n}',
      'Para seguirla a mano, escribe suma(3) = 3 + suma(2) = 3 + 2 + suma(1)... hasta llegar al caso base.',
    ],
  },
  {
    url: 'burbuja.ecci', title: 'Ordenamiento burbuja',
    blocks: [
      'Compara cada elemento con su vecino y, si están al revés, intercámbialos. En cada pasada el mayor sube hasta el final.',
      '5 1 4 -> 1 5 4 -> 1 4 5: una pasada deja el 5 en su sitio.',
      'Con n elementos bastan n pasadas: necesitas un ciclo dentro de otro.',
      'Cuidado con el borde: si comparas v[j] con v[j + 1], j solo puede llegar a n - 2.',
      'Para intercambiar hace falta una variable auxiliar que guarde uno de los dos valores.',
      '> punteros.ecci',
    ],
  },
  {
    url: 'punteros.ecci', title: 'Punteros y arreglos',
    blocks: [
      'Un puntero guarda la dirección de otra variable. & obtiene la dirección y * accede al valor.',
      '$ int x = 5;\nint *p = &x;\n*p = 9;   // ahora x vale 9',
      'Una función solo puede cambiar variables ajenas si recibe sus direcciones.',
      'Los arreglos empiezan en 0. Para llenar uno, lee en una variable y luego copia.',
      '$ int v[5], x;\nfor (int i = 0; i < 5; i++) {\n  scanf("%d", &x);\n  v[i] = x;\n}',
      'Para que una función cambie dos variables ajenas, guarda una en un auxiliar antes de pisarla.',
      '> burbuja.ecci',
    ],
  },
  {
    url: 'circuitos.ecci', title: 'Circuitos básicos',
    blocks: [
      'Ley de Ohm: V = I · R. Con voltaje en volts y resistencia en ohms, la corriente sale en amperes.',
      'Serie: la corriente es la misma y las resistencias se suman.',
      'Paralelo: el voltaje es el mismo y las corrientes se suman. 1/Req = 1/R1 + 1/R2.',
      'Divisor de tensión: Vsalida = Vfuente · R2 / (R1 + R2). Solo importa la proporción entre R1 y R2, pero valores grandes gastan menos corriente.',
      'Un LED necesita siempre una resistencia: sin ella la corriente crece hasta quemarlo.',
      '> filtros.ecci', '> logica.ecci',
    ],
  },
  {
    url: 'filtros.ecci', title: 'Capacitores y filtros',
    blocks: [
      'La constante de tiempo es τ = R · C. Tras un τ el capacitor llega al 63.2 % y tras cinco se considera cargado.',
      'Ejemplo: 10 kΩ y 100 µF dan τ = 10 000 · 0.0001 = 1 s.',
      'El mismo circuito filtra señales: fc = 1 / (2π · R · C). Por encima de fc la señal se va apagando.',
    ],
  },
  {
    url: 'logica.ecci', title: 'Compuertas lógicas',
    blocks: [
      'AND da 1 solo si ambas entradas son 1. OR da 1 si al menos una lo es. XOR da 1 si son distintas.',
      'NAND y NOR son AND y OR negadas. Con solo compuertas NAND se puede construir cualquier circuito.',
      'Al sumar 1 + 1 en binario el resultado es 0 y se lleva 1.',
    ],
  },
  {
    url: 'impresora.ecci', title: 'Guía de la impresora',
    blocks: [
      'Primero detén la hoja cuando esté centrada. Después mantén la presión del rodillo dentro de la zona verde.',
      'Si la calidad es muy baja, la hoja se atasca y se pierde.',
      'La profesora recibe las tareas impresas en el Laboratorio 101. La calidad de la impresión vale 10 puntos de la nota.',
    ],
  },
];
