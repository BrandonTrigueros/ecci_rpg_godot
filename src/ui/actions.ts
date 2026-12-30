import { TALK, THOUGHTS } from '../game/conversations.ts';
import type { PersonId } from '../game/characters.ts';
import { reviewTask } from '../game/grading.ts';
import { boardKey, type Interaction } from '../game/interactions.ts';
import { ITEMS, type Item, type ItemId, menuOf, money } from '../game/items.ts';
import type { Player } from '../game/player.ts';
import type { Progress } from '../game/progress.ts';
import { TASKS } from '../game/tasks.ts';
import { towards } from '../game/walkers.ts';
import { createBench } from './bench.ts';
import { createComputer } from './computer/computer.ts';
import { runC } from './computer/runC.ts';
import { readFile } from './computer/textEditor.ts';
import type { Dialogue } from './dialogue.ts';
import { createArcade } from './games/arcade.ts';
import { createFoosball } from './games/foosball.ts';
import { createPingPong } from './games/pingpong.ts';
import { createFight } from './fight.ts';
import { createCoffeeMachine, createVending, createWaterCooler } from './machines.ts';
import { createMirror } from './mirror.ts';
import { createPrinter } from './printer.ts';
import { createReview } from './review.ts';
import type { ScreenHost } from './screen.ts';
import { createBackpack, createShop } from './shop.ts';
import { createWhiteboard } from './whiteboard.ts';

/** Impresiones que se ofrecen a la vez al entregar. */
const OFFERED = 4;
const WATER_BOOST = { speed: 1.12, seconds: 30 };
const BREW_BOOST = { speed: 1.2, seconds: 30 };
const HOT_EMPANADA_BOOST = { speed: 1.35, seconds: 90 };
const COIN = 100;
const PRIZE = { piedrero: 700, rebelde: 900 };
const DEFEAT_COST = 500;

const VENUES = {
  lucy: { title: 'El Jardín de Lucy', person: 'lucy', greeting: '¡Hola, mi amor! Hay pinto, casados y chifrijo.' },
  subway: { title: 'Subway UCR', person: 'subway', greeting: 'Bienvenido a Subway. ¿De qué lo quieres?' },
  chou: { title: 'Plaza Chou', person: 'chou', greeting: 'Pollo teriyaki recién hecho. ¿Uno?' },
} as const;
type VenueId = keyof typeof VENUES;

interface Dependencies {
  progress: Progress;
  dialogue: Dialogue;
  screens: ScreenHost;
  player: () => Player;
  onDrawing: (boardId: string, dataUrl: string) => void;
  /** Llama al bus interno y viaja en él. */
  rideBus: (stop: { x: number; z: number }) => void;
}

/** Decide qué ocurre al interactuar con cada persona u objeto. */
export function createActions({ progress, dialogue, screens, player, onDrawing, rideBus }: Dependencies) {
  const turns = new Map<string, number>();
  /** Recorre las variantes en orden para no repetir siempre la misma. */
  const next = <T>(key: string, options: readonly T[]): T => {
    const turn = turns.get(key) ?? 0;
    turns.set(key, turn + 1);
    return options[turn % options.length]!;
  };
  const chat = (person: PersonId) => dialogue.talk(person, next(person, TALK[person]));
  const think = (text: string) => dialogue.talk(player().character, [text]);

  const useItem = (id: ItemId): string => {
    const { name, boost }: Item = ITEMS[id];
    if (id === 'calculadora') return 'La calculadora se usa sola en los bancos de circuitos.';
    if (id === 'raquetas') return 'Se usan en la mesa de ping pong de la asocia. Luego se devuelven en la tienda.';
    if (!progress.consume(id)) return 'Ya no te queda.';
    if (!boost) return 'Un poco mejor.';
    player().speedUp(boost.speed, boost.seconds);
    return `${name}: caminas más rápido por ${boost.seconds} s.`;
  };

  const visitShop = async () => {
    const borrowed = progress.count('raquetas') > 0;
    const loan = borrowed ? 'Devolver las raquetas y la bolita' : 'Pedir prestadas las raquetas y la bolita';
    const choice = await dialogue.talk('vendedora', ['¡Pura vida! ¿Qué necesitas?'], ['Comprar', loan, 'Conversar', 'Nada, gracias']);
    if (choice === 0) await screens.open(() => createShop(progress));
    if (choice === 1) {
      progress.setLoan('raquetas', !borrowed);
      await dialogue.talk('vendedora', borrowed
        ? ['Dos raquetas y una bolita... completo. ¡Gracias!']
        : ['Aquí tienes: dos raquetas y una bolita.', 'La mesa está en la asocia, al final del pasillo. Me las devuelves, ¿sí?']);
    }
    if (choice === 2) await chat('vendedora');
  };

  const playPingPong = async () => {
    if (progress.count('raquetas') > 0) await screens.open(createPingPong);
    else await think('Hay mesa, pero no raquetas ni bolita. Las prestan en la tienda de este piso.');
  };

  const heatFood = async () => {
    if (progress.count('empanada') === 0) {
      await think('Huele a pescado de ayer. Si tuviera una empanada, la calentaría.');
      return;
    }
    const choice = await dialogue.talk(player().character, ['¿Caliento la empanada y me la como?'], ['Sí', 'Mejor después']);
    if (choice !== 0 || !progress.consume('empanada')) return;
    player().speedUp(HOT_EMPANADA_BOOST.speed, HOT_EMPANADA_BOOST.seconds);
    await think(`Calientita sabe mejor. Camino más rápido por ${HOT_EMPANADA_BOOST.seconds} s.`);
  };

  const brewCoffee = async () => {
    if (player().boostLeft > 0) {
      await think('Todavía me dura lo último que tomé.');
      return;
    }
    player().speedUp(BREW_BOOST.speed, BREW_BOOST.seconds);
    await think(`Café de la asocia: gratis y aguado. Camino más rápido por ${BREW_BOOST.seconds} s.`);
  };

  const visitProfessor = async () => {
    const offers = progress.state.prints
      .flatMap((print) => {
        const task = TASKS.find(({ file }) => file === print.file);
        return task ? [{ print, task }] : [];
      })
      .slice(0, OFFERED);
    if (offers.length === 0) {
      await chat('profesora');
      return;
    }
    const options = offers.map(({ print, task }) => `${task.title} (impresión ${print.quality} %)`);
    const choice = await dialogue.talk('profesora', ['¿Me traes algo? A ver, ¿cuál reviso?'], [...options, 'Todavía no']);
    const offer = offers[choice];
    if (!offer) return;

    const { print, task } = offer;
    const code = print.code ?? readFile(progress, print.file);
    const [results] = await Promise.all([
      runC(code, [...task.tests, ...task.review].map(({ input }) => input)),
      dialogue.talk('profesora', ['Déjame leerla con calma... y probarla con otros casos.']),
    ]);
    const review = reviewTask(task, code, print.quality, results);
    const payment = progress.handIn(print, task, review.grade);
    await screens.open(() => createReview(task, review, payment));
  };

  const visitVenue = async (venue: VenueId) => {
    const { person } = VENUES[venue];
    const choice = await dialogue.talk(person, ['¡Buenas! ¿Vas a pedir?'], ['Ver el menú', 'Conversar', 'Nada, gracias']);
    if (choice === 0) await screens.open(() => createShop(progress, { ...VENUES[venue], items: menuOf(venue) }));
    if (choice === 1) await chat(person);
  };

  const takeBus = async (stop: { x: number; z: number }) => {
    const place = player().floor === 'campus' ? 'la calle de comidas' : 'la ECCI';
    const choice = await dialogue.talk(player().character, [`Ahí viene el bus interno. ¿Voy a ${place}?`], ['Subir', 'Mejor camino']);
    if (choice === 0) rideBus(stop);
  };

  const fightWith = (enemy: keyof typeof PRIZE) => screens.open(() => createFight({
    hero: player().character,
    enemy,
    arena: player().floor === 'campus' ? 'campus' : player().floor === 'food' ? 'street' : 'school',
    skill: enemy === 'piedrero' ? 0.35 : 0.5,
    onEnd: (won) => {
      const amount = won ? PRIZE[enemy] : -Math.min(DEFEAT_COST, progress.state.money);
      progress.update((state) => { state.money += amount; });
      return won ? `Se le cayeron ${money(amount)} al huir.` : amount ? `Te quitó ${money(-amount)}.` : 'Ni plata llevabas. Se fue decepcionado.';
    },
    close: () => void screens.close(),
  }));

  const meetPiedrero = async () => {
    const choice = await dialogue.talk('piedrero', ['Compa, ¿me regala una monedita?', 'Es para el pase del bus. Se lo juro.'], [`Dar ${money(COIN)}`, 'No tengo', 'Pelear']);
    if (choice === 0) {
      const paid = progress.state.money >= COIN;
      if (paid) progress.update((state) => { state.money -= COIN; });
      await dialogue.talk('piedrero', [paid ? 'Dios se lo pague, mi rey.' : '¿Andas peor que yo? Tranquilo, compa.']);
      return;
    }
    if (choice === 1) {
      const angry = Math.random() < 0.5;
      await dialogue.talk('piedrero', [angry ? '¿Cómo que no? ¡Si te oí sonar las monedas!' : 'Bueno... otro día será.']);
      if (!angry) return;
    }
    if (choice > 0) await fightWith('piedrero');
  };

  const meetRebel = async () => {
    const choice = await dialogue.talk('rebelde', ['¡Este pasillo ahora es de la generación nueva!', 'Python es mejor que C. ¿Algún problema?'], ['Pelear', 'Ninguno, sigue tu camino']);
    if (choice === 0) await fightWith('rebelde');
    else await chat('rebelde');
  };

  const talkTo = async (person: PersonId) => {
    if (person === 'profesora') await visitProfessor();
    else if (person === 'vendedora') await visitShop();
    else if (person in VENUES) await visitVenue(person as VenueId);
    else if (person === 'piedrero') await meetPiedrero();
    else if (person === 'rebelde') await meetRebel();
    else await chat(person);
  };

  const drinkWater = (level: number) => {
    if (player().boostLeft === 0) player().speedUp(WATER_BOOST.speed, Math.round(WATER_BOOST.seconds * level));
  };

  return {
    openBackpack: () => screens.open(() => createBackpack(progress, useItem)),

    async run(interaction: Interaction): Promise<void> {
      if (interaction.kind === 'npc') {
        const { npc } = interaction;
        const { facing } = npc;
        npc.talking = true;
        npc.facing = towards(player().x - npc.x, player().z - npc.z);
        try {
          await talkTo(npc.person);
        } finally {
          npc.talking = false;
          npc.facing = facing;
        }
        return;
      }

      const { action, placement } = interaction;
      switch (action) {
        case 'computer': return screens.open(() => createComputer(progress, () => void screens.close()));
        case 'printer': return screens.open(() => createPrinter(progress));
        case 'circuits': return screens.open(() => createBench(progress));
        case 'mirror': return screens.open(() => createMirror(player().character));
        case 'shop': return visitShop();
        case 'drinks': return screens.open(() => createVending(progress, useItem));
        case 'coffee': return screens.open(() => createCoffeeMachine(progress, useItem));
        case 'water': return screens.open(() => createWaterCooler(drinkWater));
        case 'arcade': return screens.open(() => createArcade(progress));
        case 'foosball': return screens.open(createFoosball);
        case 'pingpong': return playPingPong();
        case 'brew': return brewCoffee();
        case 'microwave': return heatFood();
        case 'bus': return takeBus(placement);
        case 'lucy': case 'subway': case 'chou': return visitVenue(action);
        case 'board': {
          const key = boardKey(player().world, placement);
          return screens.open(() => createWhiteboard(progress.state.boards[key], (dataUrl) => {
            progress.update((state) => { state.boards[key] = dataUrl; });
            onDrawing(placement.id, dataUrl);
          }));
        }
        case 'tissues':
          progress.update((state) => { state.items.panuelos = progress.count('panuelos') + 1; });
          await think('Me llevo uno, por si acaso.');
          return;
        default:
          await think(next(action, THOUGHTS[action] ?? ['No hay nada interesante.']));
      }
    },
  };
}
