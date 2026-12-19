<div align="center">

# Commercial Bank Revamp

**A new design for Commercial Bank of Sri Lanka's mobile banking app and online banking portal.**

Flutter (iOS and Android) · React and TypeScript (web) · Developed by **NOVUSIAN**

</div>

> [!IMPORTANT]
> This is an **unofficial concept**. It is not made or approved by Commercial Bank of Ceylon PLC, it is not
> connected to any bank system, and all data in it is made up. See [NOTICE.md](NOTICE.md).

<p align="center">
  <img src="docs/screenshots/app-home.png" width="19%" alt="Mobile home screen, light theme">
  <img src="docs/screenshots/app-home-dark.png" width="19%" alt="Mobile home screen, dark theme">
  <img src="docs/screenshots/app-quick-actions.png" width="19%" alt="Quick actions menu">
  <img src="docs/screenshots/app-cards.png" width="19%" alt="Card controls">
  <img src="docs/screenshots/app-insights.png" width="19%" alt="Spending insights">
</p>

| Web portal, light | Web portal, dark |
|---|---|
| ![Web home, light theme](docs/screenshots/web-home-light.png) | ![Web home, dark theme](docs/screenshots/web-home-dark.png) |

## Why this exists

Banking should be quick to understand and easy to trust. This project shows, with working software, how the
bank's digital experience could look and feel while keeping its own identity.

- **Clear.** Balances, upcoming bills and recent activity are on the first screen.
- **Safe.** Every payment is checked on a review screen that shows the fee and the arrival time.
- **Comfortable.** Light and dark themes, larger text, reduced motion and hidden balances.
- **Consistent.** The app and the portal share one set of colours, data and rules.

## What you can do in it

| Area | Features |
|---|---|
| Accounts | Balances, history with search and filters, receipts, statement requests |
| Payments | Own accounts, ComBank, other banks (CEFTS, SLIPS, RTGS), bills, scheduled payments, QR (proposed) |
| Cards | Freeze, limits, card details, block a lost card, pay a credit card |
| Deposits and loans | Fixed deposits with a maturity preview, loan schedule |
| Money insights | Spending by category and monthly trends |
| Security | Device list, transaction limits, sign-out when idle |

## Demonstration videos

Four cuts of the same product, each for a different audience. All show demo data.

| Video | Best for | Length |
|---|---|---|
| [A. Product film](https://github.com/sabiqsabry/commercial-bank-revamp/releases/download/videos-v1/A-product-film.mp4) | Senior management | 75 s |
| [B. Before and after](https://github.com/sabiqsabry/commercial-bank-revamp/releases/download/videos-v1/B-before-and-after.mp4) | Management and product owners | 120 s |
| [C. In the details](https://github.com/sabiqsabry/commercial-bank-revamp/releases/download/videos-v1/C-in-the-details.mp4) | Technology, design and security teams | 100 s |
| [D. Cinematic](https://github.com/sabiqsabry/commercial-bank-revamp/releases/download/videos-v1/D-cinematic.mp4) | A short, visual introduction | 80 s |

"Before" views in video B are simple drawings of the current app, not screenshots.

## Run it on your computer

You need [Node.js](https://nodejs.org) 22 or newer for the web portal, and
[Flutter](https://docs.flutter.dev/get-started/install) 3.44 for the mobile app.

```bash
git clone https://github.com/sabiqsabry/commercial-bank-revamp.git
cd commercial-bank-revamp
```

**Web portal**

```bash
cd apps/web
npm install
npm run dev          # open http://localhost:5173
```

**Mobile app**

```bash
cd apps/mobile
flutter pub get
flutter run          # choose a simulator or a phone
```

**Demo sign-in:** username `demo`, password `demo1234`, one-time code `123456`.

## How it is built

```mermaid
flowchart LR
  S["shared/<br/>design tokens + demo data"] --> M["apps/mobile<br/>Flutter"]
  S --> W["apps/web<br/>React + TypeScript"]
  M --> R["BankingRepository<br/>interface"]
  W --> R
  R --> K["Mock repository<br/>(today)"]
  R -.-> B["Bank APIs<br/>(future)"]
```

Screens talk only to a `BankingRepository` interface. Today a mock version answers with demo data. To connect
a real backend, you replace that one class in each app. Money is stored as whole cents, so there are no
rounding errors.

| Folder | Contents |
|---|---|
| `apps/mobile/` | Flutter app |
| `apps/web/` | Online banking portal |
| `shared/` | Colours, spacing and demo data used by both (`node shared/sync.mjs`) |
| `videos/` | Source for the demonstration videos |
| `docs/` | Research, design system, motion study and architecture |

## Tests

```bash
cd apps/web && npm run typecheck && npm run lint && npm test && npm run e2e
cd apps/mobile && flutter analyze && flutter test
```

## Documentation

- [Architecture](docs/architecture.md)
- [Design system](docs/design/design-system.md) and [motion map](docs/design/motion-map.md)
- [Brand study](docs/research/brand.md) and [experience review](docs/research/audit.md)
- [Third-party licences](docs/research/third-party.md)

## Current limits

This is a front-end prototype, not a production banking system.

- There is no real sign-in security, encryption or server. A bank team must add these.
- Face ID and QR scanning are simulated. Sinhala and Tamil are not translated yet.
- Fees, rates and limits are examples, not the bank's official figures.
- It has not been tested with screen readers, on physical phones, on an Android device, or in Firefox.

---

<div align="center">

**Developed by NOVUSIAN**

</div>
