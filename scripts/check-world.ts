// Valida sin navegador: el mapa, las puertas y que tareas y circuitos tengan solución.
import { runProgram } from '../src/game/cProgram.ts';
import { CIRCUITS } from '../src/game/circuits.ts';
import { isBlocked } from '../src/game/collision.ts';
import { CHARACTER_IDS } from '../src/game/characters.ts';
import { Brain, Fight, STEP } from '../src/game/fight.ts';
import { updateTraffic } from '../src/game/traffic.ts';
import { PASSING_GRADE, reviewTask } from '../src/game/grading.ts';
import { roomAt } from '../src/game/location.ts';
import { Player } from '../src/game/player.ts';
import { TASKS } from '../src/game/tasks.ts';
import { allConflicts, entrances, unreachable } from '../src/game/validate.ts';
import { updateWalkers } from '../src/game/walkers.ts';
import { WEB_PAGES } from '../src/game/webPages.ts';
import { university } from '../src/maps/university.ts';
import { compileBuilding } from '../src/world/compile.ts';
import { overlaps } from '../src/world/rect.ts';
import type { World } from '../src/world/types.ts';

const building = compileBuilding(university);
const errors: string[] = [];
/** Decisiones de diseño posibles desde el editor: se avisan, pero no impiden compilar. */
const warnings: string[] = [];

for (const [floor, world] of building.floors) {
  const ids = world.placements.map(({ id }) => id);
  errors.push(...ids.filter((id, i) => ids.indexOf(id) !== i).map((id) => `ID repetido: ${id}`));
  errors.push(...allConflicts(world));
  for (const start of entrances(building, floor)) {
    if (isBlocked(start.x, start.z, world.colliders)) errors.push(`Llegada bloqueada en ${world.name}: ${start.x}, ${start.z}`);
    warnings.push(...unreachable(world, start).filter((id) => id !== 'bus').map((id) => `No se puede llegar a ${id}`));
    const player = new Player(building);
    player.goTo(start);
    if (player.portal) errors.push(`Se aparece dentro del portal ${player.portal.id}`);
  }
  checkDoorways(floor, world);
  checkWalkers(world);
  console.log(`${world.name}: ${world.rooms.length} habitaciones, ${world.placements.length} objetos, ${world.colliders.length} colisiones.`);
}
checkStairs();
checkTraffic();
checkFights();
checkCircuits();
checkTasks();

/** Cruza cada apertura en ambos sentidos con el movimiento real del jugador. */
function checkDoorways(floor: string, world: World): void {
  for (const { id, rooms, minX, maxX, minZ, maxZ } of world.doorways) {
    if (id.startsWith('gap:') || world.rooms.some((room) => rooms.includes(room.id) && room.closed)) continue;
    const [x, z] = [(minX + maxX) / 2, (minZ + maxZ) / 2];
    const [dx, dz] = minZ === maxZ ? [0, 1] : [1, 0];
    for (const sign of [1, -1]) {
      const player = new Player(building);
      player.goTo({ floor, x: x - dx * sign * 1.3, z: z - dz * sign * 1.3, facing: 'up' });
      const origin = roomAt(world, player)?.id;
      for (let t = 0; t < 0.65; t += 1 / 60) player.update({ x: dx * sign, z: dz * sign }, 1 / 60);
      const reached = roomAt(world, player)?.id;
      if (reached === origin || !rooms.includes(reached ?? '')) warnings.push(`${id}: no se puede salir de ${origin}`);
    }
  }
}

/** Quien camina debe completar su vuelta sin atravesar nada y detenerse al conversar. */
function checkWalkers(world: World): void {
  for (const npc of world.npcs.filter(({ route }) => route.length > 1)) {
    const pending = new Set(npc.route);
    for (let t = 0; t < 120; t += 1 / 60) {
      updateWalkers(world, { x: -999, z: -999 }, 1 / 60);
      for (const point of pending) if (Math.hypot(point.x - npc.x, point.z - npc.z) < 0.05) pending.delete(point);
      if (world.colliders.some((collider) => overlaps(collider, npc.body))) {
        errors.push(`${npc.id} atraviesa algo en ${npc.x.toFixed(1)}, ${npc.z.toFixed(1)}`);
        break;
      }
    }
    if (pending.size > 0) errors.push(`${npc.id} no completa su recorrido`);
    npc.talking = true;
    const { x, z } = npc;
    updateWalkers(world, { x: -999, z: -999 }, 1);
    if (npc.x !== x || npc.z !== z) errors.push(`${npc.id} camina mientras conversa`);
    npc.talking = false;
  }
}

/** El cambio de piso debe ocurrir al final de la escalera, no al pisarla. */
function checkStairs(): void {
  const [first] = entrances(building, 'first').filter((location) => location !== building.spawn);
  const player = new Player(building);
  player.goTo(first!);
  const start = player.z;
  for (let t = 0; t < 4 && !player.portal; t += 1 / 60) player.update({ x: 0, z: 1 }, 1 / 60);
  if (!player.portal) errors.push('La escalera no lleva al segundo piso');
  else if (player.z - start < 4 || player.y < 1) errors.push('La escalera se activa antes de llegar arriba');
}

/** En medio de la calle atropellan; en el paso peatonal, los carros frenan. */
function checkTraffic(): void {
  for (const [floor, road, crossing] of [['food', { x: 56, z: 11.75 }, { x: 44, z: 13.5 }], ['campus', { x: 30, z: 17.75 }, { x: 14, z: 19.5 }]] as const) {
    const world = building.floors.get(floor)!;
    const hits = (spot: { x: number; z: number }, seconds: number) => {
      let count = 0;
      for (let t = 0; t < seconds; t += 1 / 60) if (updateTraffic(world, spot, 1 / 60)) count++;
      return count;
    };
    if (hits(road, 40) === 0) errors.push(`${floor}: ningún carro atropella en media calle`);
    hits({ x: -999, z: -999 }, 5);
    for (const { minX, maxX, minZ, maxZ } of world.traffic!.crossings) {
      if (crossing.x > minX && crossing.x < maxX && crossing.z > minZ && crossing.z < maxZ && hits(crossing, 1) + hits(crossing, 40) > 1) errors.push(`${floor}: atropellan en el paso peatonal`);
    }
  }
}

/** Peleas completas entre máquinas: todas deben terminar y ninguna ser injusta. */
function checkFights(): void {
  const summary: string[] = [];
  for (const hero of CHARACTER_IDS) {
    for (const enemy of ['piedrero', 'rebelde'] as const) {
      let wins = 0;
      let seconds = 0;
      const bouts = 20;
      for (let bout = 0; bout < bouts; bout++) {
        const fight = new Fight(hero, enemy, ['bin_1x1', 'cone_1x1', 'chair_1x1']);
        const brains = [new Brain(0.5), new Brain(0.5)];
        let time = 0;
        for (; fight.phase !== 'over' && time < 900; time += STEP) {
          fight.fighters.forEach((fighter, i) => brains[i]!.update(fight, fighter));
          fight.step();
          fight.events = [];
          if (fight.fighters.some(({ x, y, hp }) => ![x, y, hp].every(Number.isFinite) || Math.abs(x) > 7.01 || y < 0)) {
            errors.push(`Pelea ${hero}-${enemy}: posición imposible`);
            return;
          }
        }
        if (fight.phase !== 'over') errors.push(`Pelea ${hero}-${enemy}: no termina`);
        if (fight.winner === fight.fighters[0]) wins++;
        seconds += time / bouts;
      }
      summary.push(`${hero}-${enemy} ${wins}/${bouts} en ${Math.round(seconds)} s`);
    }
  }
  console.log(`Peleas: ${summary.join(', ')}`);
}

function checkCircuits(): void {
  for (const { id, controls, evaluate } of CIRCUITS) {
    let combinations: Record<string, number>[] = [{}];
    for (const { key, options } of controls) combinations = combinations.flatMap((c) => options.map(({ value }) => ({ ...c, [key]: value })));
    const solutions = combinations.filter((values) => evaluate(values).solved).length;
    if (solutions === 0) errors.push(`Circuito ${id}: sin solución`);
    if (solutions === combinations.length) errors.push(`Circuito ${id}: cualquier respuesta sirve`);
  }
}

function checkTasks(): void {
  const main = (body: string) => `#include <stdio.h>\nint main() {\n${body}\nreturn 0;\n}`;
  const swap = 'int t; ';
  const solutions: Record<string, string> = {
    hola: main('printf("Hola, ECCI!\\n");'),
    promedio: main('int a, b, c; scanf("%d %d %d", &a, &b, &c); printf("%.2f\\n", (a + b + c) / 3.0);'),
    fizzbuzz: main('int n; scanf("%d", &n); for (int i = 1; i <= n; i++) { if (i % 15 == 0) printf("FizzBuzz\\n"); else if (i % 3 == 0) printf("Fizz\\n"); else if (i % 5 == 0) printf("Buzz\\n"); else printf("%d\\n", i); }'),
    primo: 'int esPrimo(int n) { if (n < 2) return 0; for (int i = 2; i * i <= n; i++) { if (n % i == 0) return 0; } return 1; }',
    factorial: 'int factorial(int n) { if (n == 0) return 1; return n * factorial(n - 1); }',
    intercambio: `void intercambiar(int *a, int *b) { ${swap}t = *a; *a = *b; *b = t; }`,
    ordenar: 'for (int i = 0; i < n; i++) { for (int j = 0; j < n - 1; j++) { if (v[j] > v[j + 1]) { int t = v[j]; v[j] = v[j + 1]; v[j + 1] = t; } } }',
  };
  /** Soluciones correctas con otro formato, y trampas o errores que no deben aprobar. */
  const variants: { id: string; code: string; min: number; max: number }[] = [
    { id: 'hola', code: main('printf("hola ecci");'), min: 95, max: 100 },
    { id: 'promedio', code: main('float a, b, c; scanf("%f %f %f", &a, &b, &c); printf("El promedio es: %.3f\\n", (a + b + c) / 3);'), min: 85, max: 95 },
    { id: 'promedio', code: main('int a, b, c; scanf("%d %d %d", &a, &b, &c); printf("%d\\n", (a + b + c) / 3);'), min: 0, max: 69 },
    { id: 'primo', code: main('int n; int d = 0; scanf("%d", &n); for (int i = 1; i <= n; i++) if (n % i == 0) d++; if (d == 2) printf("%d es primo\\n", n); else printf("%d no es primo\\n", n);'), min: 85, max: 95 },
    { id: 'primo', code: main('printf("primo\\n");'), min: 0, max: 69 },
    { id: 'factorial', code: main('int n; int r = 1; scanf("%d", &n); for (int i = 2; i <= n; i++) r = r * i; printf("%d\\n", r);'), min: 70, max: 89 },
    { id: 'ordenar', code: main('printf("1 2 7 9\\n");'), min: 0, max: 69 },
  ];
  const grade = (id: string, code: string) => {
    const task = TASKS.find((candidate) => candidate.id === id)!;
    return reviewTask(task, code, 100, [...task.tests, ...task.review].map(({ input }) => runProgram(code, input)));
  };

  for (const { id, starter, theory } of TASKS) {
    const solution = solutions[id]!;
    // Las tareas con función se resuelven sobre su plantilla real, como haría el jugador.
    const code = solution.startsWith('#include') ? solution
      : id === 'ordenar' ? starter.replace('// Ordena v aqui', solution)
        : starter.replace(/^(int|void) (esPrimo|factorial|intercambiar)\([^)]*\) \{[^}]*\}/m, solution);
    const best = grade(id, code);
    if (best.grade !== 100) errors.push(`Tarea ${id}: la solución de referencia saca ${best.grade}: ${best.comment}`);
    const blank = grade(id, starter).grade;
    if (blank >= PASSING_GRADE) errors.push(`Tarea ${id}: la plantilla sin resolver saca ${blank}`);
    if (!WEB_PAGES.some(({ url }) => url === theory)) errors.push(`Tarea ${id}: falta la página ${theory}`);
  }
  for (const { id, code, min, max } of variants) {
    const result = grade(id, code);
    if (result.grade < min || result.grade > max) errors.push(`Tarea ${id}: esta variante saca ${result.grade} y se esperaba ${min}-${max}: ${code}`);
  }
}

for (const warning of new Set(warnings)) console.warn(`Aviso: ${warning}`);
if (errors.length > 0) {
  console.error(errors.map((error) => `x ${error}`).join('\n'));
  process.exit(1);
}
console.log(`Mapa, ${TASKS.length} tareas y ${CIRCUITS.length} circuitos OK`);
