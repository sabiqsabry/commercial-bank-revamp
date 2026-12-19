import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import react from '@vitejs/plugin-react-swc';
import { defineConfig, type Plugin } from 'vite';

/** Turns shared/tokens.json into CSS custom properties, so no component hard-codes a colour. */
function tokens(): Plugin {
  const file = fileURLToPath(new URL('./src/shared/tokens.json', import.meta.url));
  const kebab = (s: string) => s.replace(/[A-Z]/g, (c) => `-${c.toLowerCase()}`);
  const vars = (prefix: string, o: Record<string, number | string>, unit = '') =>
    Object.entries(o).map(([k, v]) => `--${prefix}-${kebab(k)}:${v}${unit};`).join('');
  return {
    name: 'design-tokens',
    resolveId: (id) => (id === 'virtual:tokens.css' ? '\0virtual:tokens.css' : undefined),
    load(id) {
      if (id !== '\0virtual:tokens.css') return undefined;
      this.addWatchFile(file);
      const t = JSON.parse(readFileSync(file, 'utf8'));
      return [
        `:root{color-scheme:light;${vars('c', t.color.light)}${vars('r', t.radius, 'px')}${vars('s', t.space, 'px')}}`,
        `:root[data-theme='dark']{color-scheme:dark;${vars('c', t.color.dark)}}`,
      ].join('\n');
    },
  };
}

/** Production only (dev needs inline HMR scripts): the page may talk to its own origin and nothing else. */
const csp: Plugin = {
  name: 'csp',
  apply: 'build',
  transformIndexHtml: () => [
    {
      tag: 'meta',
      attrs: {
        'http-equiv': 'Content-Security-Policy',
        content:
          "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'self'; base-uri 'self'; form-action 'self'; object-src 'none'",
      },
      injectTo: 'head-prepend',
    },
  ],
};

export default defineConfig({
  plugins: [react(), tokens(), csp],
  server: { host: 'localhost', port: 5173, strictPort: true },
  preview: { host: 'localhost', port: 4173, strictPort: true },
  build: {
    assetsInlineLimit: 0,
    rollupOptions: {
      // Libraries change far less often than the app, so they are cached on their own.
      output: { manualChunks: (id) => (/node_modules\/(react|react-dom|react-router|scheduler|motion|motion-dom|motion-utils|framer-motion)\//.test(id) ? 'vendor' : undefined) },
    },
  },
});
