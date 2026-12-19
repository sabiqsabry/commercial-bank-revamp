# ComBank Refresh

**Unofficial redesign concept** of Commercial Bank of Ceylon's mobile and online banking. It is not made,
approved or run by the bank, is not connected to any bank system, and uses only fictional data.

Developed by NOVUSIAN.

## Run it

| App | Commands | Details |
|---|---|---|
| Web portal | `cd apps/web && npm install && npm run dev`, then open http://localhost:5173 | [apps/web/README.md](apps/web/README.md) |
| Mobile (iOS, Android) | `cd apps/mobile && flutter pub get && flutter run` | [apps/mobile/README.md](apps/mobile/README.md) |

Demo sign-in: `demo` / `demo1234`, one-time code `123456`.

## What is where

| Path | Contents |
|---|---|
| `shared/` | Design tokens and mock data used by both apps (`node shared/sync.mjs` copies them in) |
| `apps/mobile/` | Flutter app |
| `apps/web/` | React + TypeScript portal |
| `docs/architecture.md` | Layering and where a real backend plugs in |
| `docs/design/` | Design system, scope, motion map, quality rules |
| `docs/motion/` | Frame-by-frame analysis of the motion references |
| `docs/research/` | Brand, audit of the current experience, features, competitors, third-party licences |

## Before showing this to the bank

- The logo and app icon are the bank's trademarks. The logo file is from a third-party mirror, not the bank.
- Fees, rates and limits are illustrative. Brand colours are measured, not taken from a published guideline.
- Sinhala and Tamil are not translated. Face ID and QR scanning are simulated.
- Not yet tested with screen readers, on physical phones, on an Android device, or in Safari and Firefox.
- `combank current look/` holds real account details. It is git-ignored; keep it out of anything you share.
