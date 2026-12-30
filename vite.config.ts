import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';
import { mapStorage } from './scripts/map-storage.ts';

const nodeShim = fileURLToPath(new URL('./src/game/nodeShim.ts', import.meta.url));

export default defineConfig({
  publicDir: 'assets',
  plugins: [mapStorage()],
  resolve: { alias: { stream: nodeShim, util: nodeShim } },
  optimizeDeps: { include: ['JSCPP'] },
  worker: { format: 'es' },
  build: { chunkSizeWarningLimit: 900 },
});
