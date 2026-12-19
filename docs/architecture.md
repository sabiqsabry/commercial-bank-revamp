# Architecture (UNOFFICIAL concept)

```
shared/        tokens.json + mock-data.json: the single source of truth for both apps
apps/mobile/   Flutter (iOS + Android)
apps/web/      React 19 + TypeScript + Vite (online banking portal, not the marketing site)
docs/          research, design, motion
```

Why Flutter: one codebase for iOS and Android with full control of custom motion.
Why React: the usual choice for a bank web team, typed, and easy to integrate.

## Layering (same in both apps)
- `domain/`  plain models and money/date formatting. No UI, no I/O.
- `data/`    `BankingRepository` interface + `MockBankingRepository` (reads mock-data.json, mutates in
  memory, adds realistic latency). A real backend replaces only this class.
- `design/`  theme from tokens.json and reusable components. Features never hard-code colours.
- `features/<name>/` screens per feature.

## Rules
- Money is integer minor units (LKR cents). Format as `LKR 48,765.25`.
- No network calls at runtime. No CDN fonts or remote images. Works offline.
- Demo sign-in: username `demo`, password `demo1234`, OTP `123456`. Say so on the sign-in screen.
- "Today" is `now` from mock-data.json.
- Each app keeps a copy of the shared files inside itself, refreshed by `node shared/sync.mjs`.
- Credit "Developed by novusian": mobile About/Settings, web footer and About. Nowhere prominent.
- Label "Unofficial redesign concept · demo data" on sign-in and About/footer.
- Accounts, cards, payees: only fictional data. Never copy anything from the screenshots folder.
