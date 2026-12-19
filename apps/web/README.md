# ComBank Digital web portal — UNOFFICIAL concept

Online banking portal redesign concept for desktop, tablet and phone browsers. Demo data only.
Not affiliated with or endorsed by Commercial Bank of Ceylon PLC. Developed by novusian.

## Run

Needs Node 22 or newer.

```sh
cd apps/web
npm install
npm run dev        # copies shared/, then serves http://localhost:5173 (localhost only)
```

Sign in: username `demo`, password `demo1234`, code `123456`.

| Command | What it does |
|---|---|
| `npm run typecheck` | TypeScript, strict |
| `npm run lint` | ESLint |
| `npm test` | Unit tests: money, rails, limits, repository rules, token contrast |
| `npm run e2e` | Production build, then Playwright (run `npx playwright install chromium` once). Uses port 4173 |
| `npm run build` / `npm run preview` | Production build and local preview |

The build writes a Content-Security-Policy that only allows the page's own origin. Nothing is fetched
from elsewhere at runtime; fonts and artwork are bundled. A real host must rewrite unknown paths to
`index.html`.

## Layout

```
src/shared/    copied from ../../shared by `node shared/sync.mjs` (do not edit here)
src/domain/    models, money and date formatting, payment rules. No UI, no I/O
src/data/      BankingRepository interface and MockBankingRepository
src/design/    CSS, components, motion values and animated primitives
src/app/       shell, navigation, session, preferences
src/features/  screens
```

A real backend replaces `MockBankingRepository` only. Colours, radii and spacing come from
`tokens.json` through a small Vite plugin in `vite.config.ts`.

## Demo behaviour

- Data lives in memory: **reloading the page resets balances and history.** Sign-in survives a reload.
- Note `timeout` on a transfer shows the unknown-outcome screen (the money has moved in the mock).
- The session warns after 5 minutes idle and signs out a minute later.
- Keyboard: `/` search, `n` new payment, `Esc` close, arrows move in menus and between cards.
  The shortcuts can be turned off in Settings, Appearance.
- Biometric, QR scanning, email statements and card details are simulated.

## Assumptions to confirm with the bank

Fixed deposit rates, fees, limits and rates are illustrative. SLIPS and RTGS arrival dates ignore public
holidays. The RTGS 10:00 cut-off comes from an old web guide. The logo is from a third-party mirror
(`docs/research/brand-assets/SOURCE.txt`) and is the bank's trademark; get a bank-issued master.

## Dependencies and licences

Runtime:

| Package | Version | Licence |
|---|---|---|
| @fontsource-variable/inter | 5.3.2 | OFL-1.1 |
| @fontsource/noto-sans-sinhala | 5.3.1 | OFL-1.1 |
| @fontsource/noto-sans-tamil | 5.3.1 | OFL-1.1 |
| lucide-react | 1.94.0 | ISC |
| motion | 12.43.0 | MIT |
| react | 19.3.1 | MIT |
| react-dom | 19.3.1 | MIT |
| react-router | 7.18.8 | MIT |

Development only:

| Package | Version | Licence |
|---|---|---|
| @eslint/js | 10.0.1 | MIT |
| @playwright/test | 1.66.1 | Apache-2.0 |
| @types/node | 24.19.5 | MIT |
| @types/react | 19.3.4 | MIT |
| @types/react-dom | 19.3.0 | MIT |
| @vitejs/plugin-react-swc | 4.3.3 | MIT |
| eslint | 10.17.0 | MIT |
| eslint-plugin-react-hooks | 5.2.0 | MIT |
| globals | 17.15.0 | MIT |
| typescript | 5.9.3 | Apache-2.0 |
| typescript-eslint | 8.76.0 | MIT |
| vite | 7.3.8 | MIT |
| vitest | 5.1.2 | MIT |

Transitive packages are MIT, ISC, BSD, Apache-2.0, OFL-1.1 or 0BSD, with one exception:
`minimatch` and `@isaacs/nonrecursive-glob-match` (used by ESLint, development only, never shipped) are
**BlueOak-1.0.0**, a permissive licence that is not on the project's allowed list.

`package.json` overrides the ESLint peer range of `eslint-plugin-react-hooks` 5, which predates
ESLint 10. Version 7 of the plugin would pull in data under CC-BY-4.0.
