export interface Control {
  key: string;
  label: string;
  options: readonly { label: string; value: number }[];
}

export interface Outcome {
  readings: readonly { label: string; value: string }[];
  /** Energía de la salida, de 0 a más de 1 si se quema. */
  glow: number;
  solved: boolean;
  message: string;
  curve?: { points: readonly number[]; target: readonly [x: number, y: number]; xLabel: string; yLabel: string };
  table?: readonly (readonly number[])[];
}

export interface Circuit {
  id: string;
  title: string;
  reward: number;
  theory: string;
  goal: string;
  drawing: 'led' | 'divider' | 'parallel' | 'rc' | 'filter' | 'adder';
  controls: readonly Control[];
  evaluate(values: Readonly<Record<string, number>>): Outcome;
}

const PREFIXES = [[1e6, 'M'], [1e3, 'k'], [1, ''], [1e-3, 'm'], [1e-6, 'µ'], [1e-9, 'n']] as const;

export function units(value: number, unit: string): string {
  if (value === 0) return `0 ${unit}`;
  const [scale, prefix] = PREFIXES.find(([size]) => Math.abs(value) >= size * 0.9995) ?? PREFIXES.at(-1)!;
  return `${Number((value / scale).toPrecision(3))} ${prefix}${unit}`;
}

const choices = (unit: string, values: readonly number[]) => values.map((value) => ({ value, label: units(value, unit) }));
const within = (value: number, target: number, tolerance: number) => Math.abs(value - target) <= target * tolerance;
const sample = (count: number, f: (t: number) => number) => Array.from({ length: count }, (_, i) => f(i / (count - 1)));

const GATES: readonly { label: string; run: (a: number, b: number) => number }[] = [
  { label: 'AND', run: (a, b) => a & b },
  { label: 'OR', run: (a, b) => a | b },
  { label: 'XOR', run: (a, b) => a ^ b },
  { label: 'NAND', run: (a, b) => 1 - (a & b) },
  { label: 'NOR', run: (a, b) => 1 - (a | b) },
];
const gates = GATES.map(({ label }, value) => ({ label, value }));

export const CIRCUITS: readonly Circuit[] = [
  {
    id: 'led', title: '1. Encender un LED', reward: 500, drawing: 'led',
    theory: 'Ley de Ohm: V = I · R. El LED se queda con unos 2 V; el resto cae en la resistencia, así que I = (Vfuente − Vled) / R.',
    goal: 'Con una fuente de 9 V, haz pasar entre 15 mA y 20 mA por el LED. Más de 20 mA lo queman.',
    controls: [{ key: 'r', label: 'R', options: choices('Ω', [100, 220, 330, 390, 470, 680, 1000]) }],
    evaluate({ r = 1 }) {
      const current = (9 - 2) / r;
      const solved = current >= 0.015 && current <= 0.02;
      return {
        readings: [{ label: 'Corriente', value: units(current, 'A') }, { label: 'Voltaje en R', value: units(7, 'V') }],
        glow: current / 0.02, solved,
        message: solved ? 'Brilla perfecto y dentro de su límite.' : current > 0.02 ? '¡Se quemó! Demasiada corriente: sube R.' : 'Brilla muy poco: baja R.',
      };
    },
  },
  {
    id: 'divisor', title: '2. Divisor de tensión', reward: 700, drawing: 'divider',
    theory: 'Dos resistencias en serie reparten el voltaje según su valor: Vsalida = Vfuente · R2 / (R1 + R2).',
    goal: 'Un sensor necesita 3.3 V (±5 %) a partir de 12 V, gastando menos de 2 mA.',
    controls: ['R1', 'R2'].map((label) => ({ key: label.toLowerCase(), label, options: choices('Ω', [470, 1000, 1500, 2200, 3900, 5600, 10000, 22000]) })),
    evaluate({ r1 = 1, r2 = 1 }) {
      const output = (12 * r2) / (r1 + r2);
      const current = 12 / (r1 + r2);
      const accurate = within(output, 3.3, 0.05);
      const solved = accurate && current < 0.002;
      return {
        readings: [{ label: 'Vsalida', value: units(output, 'V') }, { label: 'Corriente', value: units(current, 'A') }],
        glow: Math.min(output / 3.3, 1.4), solved,
        message: solved ? 'El sensor enciende y casi no gasta.' : accurate ? 'El voltaje está bien, pero gasta demasiado: usa valores más grandes con la misma proporción.' : output > 3.3 ? 'Demasiado voltaje: R2 debe ser menor respecto a R1.' : 'Falta voltaje: R2 debe ser mayor respecto a R1.',
      };
    },
  },
  {
    id: 'paralelo', title: '3. Resistencias en paralelo', reward: 800, drawing: 'parallel',
    theory: 'En paralelo todas reciben el mismo voltaje y las corrientes se suman (ley de corrientes de Kirchhoff). 1/Req = 1/R1 + 1/R2.',
    goal: 'Con 5 V, la fuente debe entregar entre 7 mA y 7.5 mA en total, sin pasar de 5.1 mA en ninguna rama.',
    controls: ['R1', 'R2'].map((label) => ({ key: label.toLowerCase(), label, options: choices('Ω', [470, 680, 1000, 1500, 2200, 3300, 4700]) })),
    evaluate({ r1 = 1, r2 = 1 }) {
      const [i1, i2] = [5 / r1, 5 / r2];
      const total = i1 + i2;
      const overload = Math.max(i1, i2) > 0.0051;
      const solved = !overload && total >= 0.007 && total <= 0.0075;
      return {
        readings: [
          { label: 'I1', value: units(i1, 'A') }, { label: 'I2', value: units(i2, 'A') },
          { label: 'I total', value: units(total, 'A') }, { label: 'Req', value: units((r1 * r2) / (r1 + r2), 'Ω') },
        ],
        glow: total / 0.0073, solved,
        message: solved ? 'Kirchhoff estaría orgulloso.' : overload ? 'Una rama lleva demasiada corriente: sube su resistencia.' : total > 0.0075 ? 'Demasiada corriente total.' : 'Falta corriente total.',
      };
    },
  },
  {
    id: 'rc', title: '4. Carga de un capacitor', reward: 1000, drawing: 'rc',
    theory: 'Un capacitor se carga como V(t) = Vf · (1 − e^(−t/τ)), con τ = R · C. Al pasar un τ llega al 63.2 %.',
    goal: 'Diseña un retardo: con 5 V, el capacitor debe llegar a 3.16 V al cabo de 1 s (±10 %).',
    controls: [
      { key: 'r', label: 'R', options: choices('Ω', [1000, 4700, 10000, 47000, 100000]) },
      { key: 'c', label: 'C', options: choices('F', [1e-6, 4.7e-6, 22e-6, 100e-6, 470e-6]) },
    ],
    evaluate({ r = 1, c = 1 }) {
      const tau = r * c;
      const solved = within(tau, 1, 0.1);
      return {
        readings: [{ label: 'τ', value: units(tau, 's') }, { label: 'V en 1 s', value: units(5 * (1 - Math.exp(-1 / tau)), 'V') }],
        glow: 1 - Math.exp(-1 / tau), solved,
        message: solved ? 'El retardo es de un segundo.' : tau > 1.1 ? 'Carga muy lento: reduce R o C.' : 'Carga muy rápido: aumenta R o C.',
        curve: { points: sample(80, (t) => 1 - Math.exp((-t * 3) / tau)), target: [1 / 3, 0.632], xLabel: '3 s', yLabel: '5 V' },
      };
    },
  },
  {
    id: 'filtro', title: '5. Filtro pasa bajos', reward: 1200, drawing: 'filter',
    theory: 'Un RC deja pasar las frecuencias bajas. En la frecuencia de corte fc = 1 / (2π · R · C) la salida baja al 70.7 % (−3 dB).',
    goal: 'Quita el pitido de un audio: coloca la frecuencia de corte en 1 kHz (±10 %).',
    controls: [
      { key: 'r', label: 'R', options: choices('Ω', [470, 1000, 1500, 3300, 10000]) },
      { key: 'c', label: 'C', options: choices('F', [1e-9, 10e-9, 47e-9, 100e-9, 1e-6]) },
    ],
    evaluate({ r = 1, c = 1 }) {
      const cutoff = 1 / (2 * Math.PI * r * c);
      const solved = within(cutoff, 1000, 0.1);
      const gain = (f: number) => 1 / Math.hypot(1, f / cutoff);
      return {
        readings: [{ label: 'fc', value: units(cutoff, 'Hz') }, { label: 'Ganancia a 10 kHz', value: `${Math.round(gain(10000) * 100)} %` }],
        glow: solved ? 1 : 0.4, solved,
        message: solved ? 'El pitido desapareció y la voz se oye clara.' : cutoff > 1100 ? 'El pitido sigue pasando: baja fc aumentando R o C.' : 'También cortaste la voz: sube fc reduciendo R o C.',
        curve: { points: sample(80, (t) => gain(10 ** (1 + t * 4))), target: [0.5, 0.707], xLabel: '100 kHz (log)', yLabel: '100 %' },
      };
    },
  },
  {
    id: 'sumador', title: '6. Medio sumador', reward: 1200, drawing: 'adder',
    theory: 'Sumar dos bits da un resultado y un acarreo: 1 + 1 = 10 en binario. Cada salida es una compuerta lógica distinta.',
    goal: 'Elige las compuertas para que Suma y Acarreo sean correctos en los cuatro casos.',
    controls: [{ key: 's', label: 'Suma', options: gates }, { key: 'c', label: 'Acarreo', options: gates }],
    evaluate({ s = 0, c = 0 }) {
      const inputs = [[0, 0], [0, 1], [1, 0], [1, 1]] as const;
      const table = inputs.map(([a, b]) => [a, b, GATES[s]!.run(a, b), GATES[c]!.run(a, b)]);
      const right = table.filter(([a, b, sum, carry]) => a! + b! === carry! * 2 + sum!).length;
      return {
        readings: [{ label: 'Casos correctos', value: `${right} de 4` }],
        glow: right / 4, solved: right === 4, table,
        message: right === 4 ? 'Así suma un procesador, bit por bit.' : 'Compara cada fila: A + B debe ser igual a Acarreo·2 + Suma.',
      };
    },
  },
];
