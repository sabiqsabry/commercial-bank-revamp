# Design system

Values live in `shared/tokens.json`. See `docs/research/brand.md` for where colours come from and
`design-guardrails.md` for quality rules. Precedence: brand > accessibility > `docs/motion/*` (the client's
requested motion) > guardrails > taste.

- Font: Inter (OFL), bundled. Tabular figures for all money. Body 16, minimum 13.
- Icons: Lucide, one stroke weight, both platforms.
- Character: calm, clear, exact. White/soft-blue surfaces, ONE navy hero per screen, green used sparingly.
- Logo: docs/research/brand-assets (bank's trademark; concept use only). Never redraw or recolour it.
- Layout: soft cards radius 20, controls radius 14, pill nav. Lists over card grids.
- Mobile navigation: floating pill bar with 4 destinations: Home, Pay (transfers+bills), Cards, More,
  with a central Scan/Pay action.
- Web navigation: left rail on desktop, icon rail on tablet, bottom bar on phone browsers.
  Home, Accounts, Pay & Transfer, Cards, Deposits & Loans, Insights, Settings.
- Home answers three questions at once: what do I have, what can I do, what just happened.
- Money movement: form -> review (fee, rail, arrival) -> authorise -> receipt with reference.
- Accessibility: WCAG 2.2 AA, 48dp targets, text scaling to 200%, reduced motion, "Larger text & simple
  view" setting for older customers, balances can be hidden.
