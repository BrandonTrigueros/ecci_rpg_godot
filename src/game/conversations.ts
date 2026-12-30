import type { PersonId } from './characters.ts';
import type { Action } from './interactions.ts';

/** Lo que dice cada persona; en cada conversación toca la siguiente entrada. */
export const TALK: Record<PersonId, readonly (readonly string[])[]> = {
  player: [
    ['¿Ya hiciste la de punteros?', 'Yo la entendí cuando dibujé las cajitas en la pizarra.'],
    ['Si te falta plata, los bancos de circuitos del 105 pagan bien.'],
  ],
  marquito: [
    ['Llevo una hora con este divisor de tensión.', 'La proporción estaba bien, pero gastaba demasiada corriente.'],
    ['El ascensor lleva dañado desde que entré a la carrera.', 'Creo que es parte del plan de estudios.'],
  ],
  red: [
    ['Compila en mi máquina.', '...Era un punto y coma.'],
    ['Si el compilador señala una línea, mira también la de arriba.'],
  ],
  purple: [
    ['Este es el cuarto de TI, pero todo el mundo viene a llorar.', 'Dejaron la mesa de pañuelos y ya nadie la quitó.'],
    ['Los de TI no te juzgan. Ellos también han llorado aquí.'],
  ],
  vendedora: [
    ['Con café se piensa mejor.', 'Y se camina más rápido, dicen.'],
    ['Las hojas se acaban siempre el día de entrega.'],
    ['Lo que aparece botado termina en esos estantes.', 'Las raquetas de ping pong también las guardo yo: pídemelas prestadas.'],
  ],
  guarda: [
    ['Buenas. La escuela cierra tarde, pero no tan tarde.'],
    ['En el 102 guardan todas las sillas del edificio.', 'No me preguntes por qué.'],
  ],
  soporte: [
    ['¿Ya probaste a apagarlo y encenderlo?'],
    ['La impresora huele el miedo. Mantén la presión en la zona verde.'],
    ['Las tareas impresas se le entregan a la profesora.', 'Anda dando vueltas por el Laboratorio 101.'],
    ['Bienvenido al cuarto de TI.', 'Si vienes a llorar, los pañuelos están en la mesa. Si es por la red, haz fila.'],
  ],
  lucy: [
    ['¡Bienvenido al Jardín, mi amor!', 'El pinto sale desde las siete. El chifrijo, hasta que se acabe el chicharrón.'],
    ['El tren pasa por ahí enfrente. Mire a los dos lados.'],
  ],
  subway: [['¿Pan blanco o integral? ¿Tostado? ¿Todos los vegetales?', 'Perdón, ya lo digo dormido.'], ['A mediodía la fila llega hasta la calle.']],
  chou: [['El teriyaki sale en cinco minutos. O en diez. Pero sale.'], ['Arriba hay más campo para sentarse, si encuentra silla.']],
  ped1: [['Tengo que leer tres novelas para mañana.', '¿Ustedes también leen, o solo compilan?'], ['Cruza por el paso peatonal. Aquí nadie frena.']],
  ped2: [['Voy a pintar un mural. Otro.'], ['El azul del Jardín de Lucy lo hizo un amigo mío.']],
  ped3: [['Antes esta calle era más tranquila.'], ['Los de la U siempre andan corriendo.']],
  ped4: [['Me faltan cuarenta exámenes por calificar.', 'Venía por un café y ya llevo dos horas aquí.']],
  ped5: [['En el campus hay perezosos. En serio, mira hacia arriba.'], ['El bus interno te deja al frente de la ECCI.']],
  piedrero: [['Mañana paso otra vez, compa.']],
  rebelde: [['Un día voy a pasar Progra 1. Y ahí sí van a ver.']],
  profesora: [
    ['Cuando tengas una tarea impresa, tráemela y la reviso.', 'No busco una copia exacta: me importa que funcione y que esté bien pensada.'],
    ['¿Atascado? La red de la escuela tiene la teoría de cada tarea.', 'Ábrela en el navegador de cualquier computadora.'],
    ['Pruebo los programas con más casos de los que ves en el enunciado.', 'Si escribes la respuesta a mano, me doy cuenta.'],
  ],
};

/** Comentarios del propio personaje al mirar objetos sencillos. */
export const THOUGHTS: Partial<Record<Action, readonly string[]>> = {
  books: ['"El lenguaje de programación C". Tiene café en todas las páginas.', '"Análisis de circuitos". Alguien subrayó el libro entero.', '"Cálculo I". Mejor lo dejo donde estaba.'],
  server: ['Las luces parpadean. Eso es bueno, creo.', 'Un papel dice: "NO APAGAR. En serio."'],
  locker: ['Está cerrado. No recuerdo la combinación.', 'Adentro hay una sudadera y un cuaderno del semestre pasado.'],
  sofa: ['Cinco minutos y sigo.', 'De aquí no me levanta nadie. Bueno, la entrega de mañana sí.'],
  toilet: ['Ocupado con asuntos importantes.'],
  robot: ['El robot mueve un brazo. ¿Me saludó?'],
  lift: ['Fuera de servicio. Toca usar las escaleras.'],
  notes: ['Apuntes con flechas por todas partes. "Repasar esto" está subrayado tres veces.'],
  bag: ['Alguien dejó su bulto. Mejor no lo toco.'],
  puff: ['Me hundí. Que alguien me ayude a salir.', 'Dos minutos aquí equivalen a ocho horas de sueño. Está comprobado.'],
  lost: [
    'Un paraguas, tres botellas y una calculadora sin tapa.',
    'Un suéter de la ECCI. Lleva aquí más tiempo que yo en la carrera.',
    'Una caja que dice "USB". Está llena de tapas de USB.',
    'Las raquetas de ping pong no están aquí. Las presta la vendedora.',
  ],
  dishes: ['Lavo mi taza. Las otras ya tienen vida propia.', 'Un cartel: "Tu mamá no trabaja aquí. Tu compilador tampoco."'],
  study: ['Un capítulo más y descanso.', 'Aquí hay silencio. Hasta que alguien mete un gol en el futbolín.', 'Alguien dejó resuelta la práctica. Con lapicero. Valiente.'],
  table: ['Hay migas de empanada. Buena señal.', 'Alguien marcó la mesa con post-its: "Reservado para el proyecto".'],
  works: ['Bloqueado: en construcción. Fecha de entrega: "pronto".', 'Se oye un taladro, pero nunca he visto a nadie trabajando.'],
};
