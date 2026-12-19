# Design guardrails

Checklist for the Flutter app and the React web portal. A screen is done when every applicable box is ticked **in both light and dark mode**. Where a rule conflicts with a design skill's taste advice, this file wins.

## 1. Direction

- [ ] Character in three words: **calm, clear, exact**. Familiar beats novel; the interface stays out of the way of the task.
- [ ] Each screen has one job and one primary action.
- [ ] Our own identity. No copying another bank's or fintech's look.
- [ ] Brand richness in one place per screen at most (for example a card visual or one chart). Everything around it is quiet.

## 2. Colour and theming

- [ ] Semantic tokens only (`surface`, `onSurface`, `primary`, `danger`...); no raw hex in components. The same token names in Flutter and CSS.
- [ ] One neutral ramp, one accent. Accent marks primary actions, selection and state, not decoration.
- [ ] Success, warning, error and info are separate from the accent, and always paired with text or an icon.
- [ ] Money in and out is shown with a sign or label as well as colour.
- [ ] Dark mode is designed, not inverted. No pure black or white for large surfaces or body text; higher surfaces are lighter; depth comes from surface steps and hairlines; accents are slightly lighter and less saturated.
- [ ] Theme follows the system by default, can be overridden, persists, and does not flash the wrong mode on load.

## 3. Contrast and visibility

Target: **WCAG 2.2 AA**.

- [ ] Text at least 4.5:1, including placeholders, captions and text on tinted fills. Large text (about 24 px, or 18.7 px bold) at least 3:1.
- [ ] Control boundaries, icons that carry meaning, chart marks and focus rings at least 3:1.
- [ ] Every pair checked numerically in both modes.
- [ ] No essential text over gradients, photos or blur.

## 4. Type, numbers and layout

- [ ] One UI family, licensed for embedding. A small fixed type scale; body at least 16 px on web inputs.
- [ ] Tabular figures for balances, amounts, dates and tables; amounts right-aligned in columns.
- [ ] One format everywhere for currency, decimals, negatives and dates. Always show the currency. Use locale-aware formatting.
- [ ] Never truncate or abbreviate an amount, account identifier or payee name in a confirmation.
- [ ] 4/8 spacing scale; tighter within a group than between groups.
- [ ] No nested cards or walls of identical icon cards. Use lists and tables for records.
- [ ] Web works from 320 px wide and at 200% zoom. Mobile works at the largest system text size without clipping, inside safe areas, with the keyboard open.
- [ ] Test long names and large values. If Sinhala and Tamil are in scope, test real strings, glyph coverage and line height early, and leave 30–40% room for expansion.

## 5. States

- [ ] Controls: default, hover (web), focus, pressed, disabled, loading, error.
- [ ] Data surfaces: loading, empty, error, populated, extreme. Also offline, stale (show "as of" time), partial failure and session expired.
- [ ] Skeletons for content; spinners only inside the control that is working, without changing its width.
- [ ] Empty states say what is empty and offer the next step.
- [ ] Errors say what happened, why if known, and what to do. They keep what the user typed.

## 6. Forms

- [ ] Visible label on every field; a placeholder is never the label.
- [ ] Validate after the user leaves a field, then live while they fix it. Move focus to the first error on submit.
- [ ] Errors are linked to their field and announced to screen readers.
- [ ] Right keyboard and autofill hints. Allow paste and password managers, including for one-time codes.
- [ ] Don't ask again for something already entered in the same flow.

## 7. Money movement and trust

Our own banking rules, on top of the design sources.

- [ ] Review step before any transfer or payment: from, to, amount, fee, total, date.
- [ ] Buttons name the action and amount ("Send LKR 5,000.00"), not "OK" or "Submit".
- [ ] No double submission: lock while in flight and make the request idempotent.
- [ ] Success is shown only after the server confirms. If the outcome is unknown (timeout), say so and point to transaction history; don't invite a blind retry.
- [ ] No optimistic UI for balances or payments.
- [ ] Receipt with a reference number.
- [ ] Undo only where the action is truly reversible; otherwise confirm clearly. Cancel is always as easy to find as continue.
- [ ] Sensitive values can be masked; hide content in the app switcher; warn before session timeout and allow extending it.
- [ ] No dark patterns: no fake urgency, preselected extras or hidden fees.
- [ ] Demo data is plausible, adds up, and is clearly labelled as sample data. No invented claims, ratings or customer numbers.

## 8. Accessibility

- [ ] Touch targets at least 48 dp on mobile and 44 px on touch web.
- [ ] Everything works by keyboard on web, with a visible focus ring, logical order, and focus returned after dialogs close.
- [ ] Native elements first on web (`button`, `dialog`, `label`, `table`). In Flutter, use `Semantics` labels on icon-only controls and custom widgets.
- [ ] Status changes are announced (payment result, errors, loading finished).
- [ ] Nothing depends on hover, a gesture alone or colour alone.
- [ ] Test with VoiceOver, TalkBack and a desktop screen reader, not only automated tools.

## 9. Motion and effects

- [ ] Motion explains a change of state; 150–250 ms for most transitions, ease-out.
- [ ] Respect reduced motion (`prefers-reduced-motion`; `MediaQuery.disableAnimations`).
- [ ] No page-load choreography, parallax, looping decoration or scroll hijacking inside the product.
- [ ] No counting-up balances.

## 10. Charts

- [ ] One figure is a stat, not a chart; many categories is a table.
- [ ] Bars start at zero; one y-axis; no 3D; avoid donuts and gauges.
- [ ] Direct labels in normal text colour; series distinguishable without colour; a text or table alternative.

## 11. Copy

- [ ] Plain words, sentence case, short sentences. The same term for the same thing everywhere.
- [ ] No hype ("seamless", "unlock", "AI-powered"), exclamation marks or jargon.
- [ ] Say what will happen and when (processing times, limits, fees) beside the action.

## 12. Reject on sight

- [ ] Purple-to-blue or other decorative gradients, gradient text, coloured glows, blobs.
- [ ] Glass or blur as decoration.
- [ ] Emoji or text glyphs as icons; mixed icon sets or stroke weights.
- [ ] Uppercase tracked eyebrows, "01 / 02 / 03" labels, "New ✨" badges.
- [ ] Coloured side stripes on rounded cards.
- [ ] Hero-metric and KPI-wall dashboards.
- [ ] A modal where inline content would do.

## Sources

Summarised in our own words, with our banking and Flutter additions, from: [impeccable](https://github.com/pbakaus/impeccable) (Apache-2.0), [hallmark](https://github.com/nutlope/hallmark) (MIT), [unslop](https://github.com/heydamir/unslop) by Damir Sokolovsky (CC BY 4.0), [taste-skill](https://github.com/leonxlnx/taste-skill) (MIT), [open-design](https://github.com/nexu-io/open-design) craft notes (Apache-2.0) and [awesome-design-md](https://github.com/voltagent/awesome-design-md) (MIT). See [third-party.md](../research/third-party.md). The accessibility thresholds should be checked against the WCAG 2.2 text, and local legal requirements for Sri Lankan banking have not been researched.
