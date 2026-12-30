import type { PersonId } from '../game/characters.ts';
import { ITEM_IDS, ITEMS, type Item, type ItemId, money, SHOP_ITEM_IDS } from '../game/items.ts';
import type { Progress } from '../game/progress.ts';
import { button, h } from './dom.ts';
import { itemIcon } from './itemIcon.ts';
import { Portrait } from './portrait.ts';
import type { Screen } from './screen.ts';

const TALK_MS = 1100;

interface Seller {
  title: string;
  person: PersonId;
  items: readonly ItemId[];
  greeting: string;
}
const STORE: Seller = { title: 'Tienda', person: 'vendedora', items: SHOP_ITEM_IDS, greeting: '¡Buenas! ¿Qué te doy?' };

export function createShop(progress: Progress, { title, person, items, greeting }: Seller = STORE): Screen {
  const portrait = new Portrait(person);
  const speech = h('p', { role: 'status' });
  const wallet = h('strong');
  const list = h('div', { className: 'item-list' });
  let timer = 0;

  const say = (text: string) => {
    speech.textContent = text;
    portrait.setTalking(true);
    clearTimeout(timer);
    timer = window.setTimeout(() => portrait.setTalking(false), TALK_MS);
  };
  const render = () => {
    wallet.textContent = money(progress.state.money);
    list.replaceChildren(...items.map((id) => {
      const { name, price, description }: Item = ITEMS[id];
      const owned = id === 'hojas' ? progress.state.sheets : progress.count(id);
      return h('div', { className: 'item-row' }, itemIcon(id),
        h('div', {}, h('strong', {}, name), h('small', {}, `${description} Tienes: ${owned}.`)),
        button(money(price), () => {
          say(progress.buy(id) ? `${name}, listo. ¿Algo más?` : 'No te alcanza. Resuelve tareas o circuitos y vuelves.');
          render();
        }),
      );
    }));
  };
  render();
  say(greeting);

  return {
    title,
    content: h('div', { className: 'shop' }, h('aside', {}, portrait.canvas, speech, wallet), list),
    dispose: () => {
      clearTimeout(timer);
      portrait.setTalking(false);
    },
  };
}

export function createBackpack(progress: Progress, use: (item: ItemId) => string): Screen {
  const message = h('p', { role: 'status' });
  const list = h('div', { className: 'item-list' });
  const render = () => {
    const { state } = progress;
    const owned = ITEM_IDS.filter((id) => progress.count(id) > 0);
    list.replaceChildren(
      ...owned.map((id) => {
        const { name, description }: Item = ITEMS[id];
        return h('div', { className: 'item-row' }, itemIcon(id),
          h('div', {}, h('strong', {}, `${name} x${progress.count(id)}`), h('small', {}, description)),
          button('Usar', () => {
            message.textContent = use(id);
            render();
          }),
        );
      }),
      h('p', {}, `Dinero: ${money(state.money)} · Hojas: ${state.sheets} · Tareas: ${state.tasks.length} · Circuitos: ${state.circuits.length}`),
      ...state.prints.map(({ file, quality }) => h('p', {}, `Impreso: ${file} (${quality} %)`)),
    );
  };
  render();
  return { title: 'Mochila', content: h('div', { className: 'station' }, list, message) };
}
