import { defineConfig } from 'vite';
import { resolve } from 'node:path';

// Two pages: studio.html (authoring, loads Theatre Studio) and render.html (headless render, no Studio).
export default defineConfig({
  publicDir: false,
  server: { port: 5173, strictPort: true },
  // Serve assets/ and references/ as-is so GLBs and frames load by URL.
  assetsInclude: ['**/*.glb', '**/*.gltf'],
  build: {
    outDir: 'dist',
    rollupOptions: {
      input: {
        studio: resolve(import.meta.dirname, 'studio.html'),
        render: resolve(import.meta.dirname, 'render.html'),
      },
    },
  },
});
