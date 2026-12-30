import { readdirSync, writeFileSync } from 'node:fs';
import type { IncomingMessage } from 'node:http';
import { fileURLToPath } from 'node:url';
import { normalizePath, type Plugin } from 'vite';
import { formatMap } from '../src/maps/format.ts';

const MAPS_DIR = fileURLToPath(new URL('../src/maps/', import.meta.url));
const MAX_BYTES = 5_000_000;

async function readBody(request: IncomingMessage): Promise<string> {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const chunk of request as AsyncIterable<Buffer>) {
    size += chunk.length;
    if (size > MAX_BYTES) throw new Error('El mapa es demasiado grande.');
    chunks.push(chunk);
  }
  return Buffer.concat(chunks).toString('utf8');
}

/** Solo en `npm run dev`: guarda en src/maps/*.json lo que envía el editor. */
export function mapStorage(): Plugin {
  const saved = new Map<string, string>();

  return {
    name: 'map-storage',
    apply: 'serve',
    configureServer(server) {
      server.middlewares.use('/__maps', async (request, response) => {
        const reply = (status: number, message: string) => {
          response.statusCode = status;
          response.end(message);
        };
        // Impide que otra web abierta en el navegador escriba en el proyecto.
        const { origin, host } = request.headers;
        if (request.method !== 'POST' || !origin || new URL(origin).host !== host) return reply(403, 'No permitido.');

        try {
          const floors = JSON.parse(await readBody(request)) as Record<string, { rooms?: unknown }>;
          const files = readdirSync(MAPS_DIR);
          for (const [id, floor] of Object.entries(floors)) {
            if (!files.includes(`${id}.json`) || !Array.isArray(floor.rooms)) throw new Error(`Piso no válido: ${id}`);
          }
          for (const [id, floor] of Object.entries(floors)) {
            const path = `${MAPS_DIR}${id}.json`;
            const content = `${formatMap(floor)}\n`;
            saved.set(normalizePath(path), content);
            writeFileSync(path, content);
          }
          reply(200, 'ok');
        } catch (error) {
          reply(400, error instanceof Error ? error.message : 'Error al guardar.');
        }
      });
    },
    // El navegador ya tiene lo que acaba de guardar: no hace falta recargar la página.
    async hotUpdate({ file, read }) {
      if (saved.has(file) && saved.get(file) === (await read())) return [];
    },
  };
}
