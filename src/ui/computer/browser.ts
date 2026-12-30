import { ITEMS, money, SHOP_ITEM_IDS } from '../../game/items.ts';
import type { Progress } from '../../game/progress.ts';
import { TASKS } from '../../game/tasks.ts';
import { HOME, WEB_PAGES, type WebPage } from '../../game/webPages.ts';
import { button, h } from '../dom.ts';

/** Páginas que dependen de la partida. */
function livePages({ state }: Progress): WebPage[] {
  return [
    {
      url: 'tareas.ecci', title: 'Tareas del curso',
      blocks: [
        `Aprobadas: ${TASKS.filter(({ id }) => state.tasks.includes(id)).length} de ${TASKS.length}. Se entregan impresas a la profesora, en el Laboratorio 101.`,
        'La nota: 60 puntos por la salida, 30 por la implementación y 10 por la impresión. Se aprueba con 70.',
        ...TASKS.flatMap(({ id, title, file, reward, theory }) => {
          const grade = state.grades[id];
          const status = grade !== undefined ? `nota ${grade}` : state.tasks.includes(id) ? 'aprobada' : 'pendiente';
          return [`${title} (${file}): ${status}. Beca de hasta ${money(reward)}. Teoría:`, `> ${theory}`];
        }),
      ],
    },
    {
      url: 'tienda.ecci', title: 'Tienda del segundo piso',
      blocks: ['Solo venta presencial. Sube las escaleras y sigue el pasillo.', ...SHOP_ITEM_IDS.map((id) => `${ITEMS[id].name}: ${money(ITEMS[id].price)}. ${ITEMS[id].description}`)],
    },
  ];
}

const plain = (text: string) => text.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase();

/** Navegador de la red interna de la escuela: direcciones, buscador, enlaces e historial. */
export function createBrowser(progress: Progress): { root: HTMLElement; visit: (target: string) => void } {
  const address = h('input', { type: 'text', spellcheck: false, ariaLabel: 'Dirección o búsqueda' });
  const page = h('article', { className: 'web-page' });
  const history: string[] = [];
  let position = -1;

  const link = (url: string, label: string) => button(label, () => visit(url), 'link');
  const pages = () => [...WEB_PAGES, ...livePages(progress)];

  const render = () => {
    const query = history[position]!;
    address.value = query;
    back.disabled = position === 0;
    forward.disabled = position === history.length - 1;
    page.scrollTop = 0;

    const found = pages().find(({ url }) => url === query.toLowerCase().replace(/^https?:\/\//, '').replace(/\/$/, ''));
    if (found) {
      page.replaceChildren(h('h3', {}, found.title), ...found.blocks.map((block) => {
        if (block.startsWith('$ ')) return h('pre', {}, block.slice(2));
        if (!block.startsWith('> ')) return h('p', {}, block);
        const target = pages().find(({ url }) => url === block.slice(2))!;
        return h('p', {}, link(target.url, target.title), h('small', {}, ` ${target.url}`));
      }));
      return;
    }

    const words = plain(query).split(/\s+/).filter((word) => word.length > 2);
    const results = pages()
      .map((candidate) => {
        const text = plain([candidate.title, ...candidate.blocks].join(' '));
        return { candidate, score: words.filter((word) => text.includes(word)).length };
      })
      .filter(({ score }) => score > 0)
      .sort((a, b) => b.score - a.score);
    page.replaceChildren(
      h('h3', {}, `Resultados para "${query}"`),
      ...results.map(({ candidate }) => h('p', {}, link(candidate.url, candidate.title), h('small', {}, ` ${candidate.url}`))),
      ...(results.length === 0 ? [h('p', {}, 'Sin resultados. Esta red solo llega a los servidores de la escuela.')] : []),
    );
  };

  const visit = (target: string) => {
    if (!target.trim()) return;
    history.splice(position + 1, Infinity, target.trim());
    position = history.length - 1;
    render();
  };
  const move = (step: number) => {
    position += step;
    render();
  };

  const back = button('←', () => move(-1));
  const forward = button('→', () => move(1));
  address.addEventListener('focus', () => address.select());
  address.addEventListener('keydown', (event) => { if (event.key === 'Enter') visit(address.value); });
  visit(HOME);
  const root = h('div', { className: 'browser' },
    h('div', { className: 'browser-bar' }, back, forward, button('Inicio', () => visit(HOME)), address, button('Ir', () => visit(address.value))),
    page,
  );
  return { root, visit };
}
