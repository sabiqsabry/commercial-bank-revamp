// Copies the shared sources into each app.
import { copyFileSync, mkdirSync, existsSync } from 'node:fs';
const root = new URL('..', import.meta.url);
for (const dir of ['apps/mobile/assets/shared/', 'apps/web/src/shared/']) {
  const app = new URL(dir.split('/').slice(0, 2).join('/') + '/', root);
  if (!existsSync(app)) continue;
  mkdirSync(new URL(dir, root), { recursive: true });
  for (const f of ['tokens.json', 'mock-data.json']) copyFileSync(new URL('shared/' + f, root), new URL(dir + f, root));
}
