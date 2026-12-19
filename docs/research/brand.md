# Brand — Commercial Bank of Ceylon PLC (UNOFFICIAL redesign concept)

Researched 2026-12-19. **No published brand guideline was found.** combank.lk refused automated requests (HTTP 403), so nothing here comes from the corporate site's CSS. The logo and app icon are the bank's trademarks, used only for this concept.

Labels: **M** = measured from a file/CSS/screenshot; **A** = assumed; **P** = proposed by us.

## Official / observed colours

| Colour | Hex | Label | Where measured |
|---|---|---|---|
| Logo blue | `#006FBA` | M | Logo SVG fill |
| Logo green | `#4CB748` | M | Logo SVG fill |
| White | `#FFFFFF` | M | Logo mark and wordmark |
| Web portal navy | `#00437B` | M | combankdigital.com `omnia.css` (most frequent hex, 303 uses) |
| Web slate | `#45545B` | M | same CSS |
| Web cyan | `#27AAE1` | M | same CSS |
| Web mid blues | `#175FAC`, `#1B5FAA` | M | same CSS |
| Web green | `#50AD40` | M | same CSS |
| Web amber | `#FBB040` | M | same CSS |
| Web error red | `#D0021B` | M (role A) | same CSS |
| App balance-card navy | `#234476` | M | app screenshots |
| App transfer icon navy | `#223560` | M | app screenshots |
| App title/link blue | `#2F5EA6` | M | app screenshots |
| App CTA orange | `#F15B2B` | M | login screenshot "Continue" |
| App balance amber | `#F0B358` | M | portfolio screenshot |
| Login sky blue | `#528CEE` | M | login screenshot (photo/gradient) |
| Alert badge red | `#EB4B46` | M | tab-bar badge |
| App icon | `#324E77`, `#1B75BC`, `#48C6F3` | M | App Store icon |

The app, web and logo use at least five different "brand blues". CSS hex counts show what is in the stylesheet, not what is on screen.

## Recommended palette (P)

| Token | Light | Dark | Use | Contrast (computed) |
|---|---|---|---|---|
| `brand.blue` | `#006FBA` | `#4DB2F0` | Primary buttons, links, active nav | white on #006FBA 5.27:1; #4DB2F0 on #0B1622 7.76:1 |
| `brand.navy` | `#00437B` | `#00437B` | Balance hero, headers | white 10.05:1 |
| `brand.green` | `#4CB748` | `#6FD06B` | Accent, progress, illustration. **Never white text on it (2.57:1)** | ink on #4CB748 6.5:1; #6FD06B on #0B1622 9.47:1 |
| `text.ink` | `#0B1F33` | `#F2F6FA` | Body, amounts | 16.69:1 on white |
| `text.muted` | `#5B6B7C` | `#9FB0C0` (A, check) | Labels, meta | 5.47:1 on white; 5.09:1 on #F4F7FA |
| `bg` / `surface` | `#F4F7FA` / `#FFFFFF` | `#0B1622` / `#132232` | | |
| `status.success` | `#2F7D2C` | `#6FD06B` | Money in, completed | 5.13:1 |
| `status.warning` | `#C2410C` | `#FBB040` | Pending, cut-offs | 5.18:1 |
| `status.error` | `#B42318` | `#FF8A80` (A, check) | Errors, destructive | 6.57:1 |

Retire the orange CTA (white on `#F15B2B` is 3.35:1, and orange is not in the logo) and amber-on-navy balances. Keep amber only for warnings in dark mode.

## Typography
- Web portal CSS declares **Roboto** and **Mukta Malar** (Tamil) (M).
- The app appears to use Helvetica Neue / the iOS system face (A).
- The logo wordmark looks like a Futura-style geometric sans (A). Do not retype it; use the artwork.
- Proposal (P): Inter or the platform system font for UI, with Noto Sans Sinhala and Noto Sans Tamil. Use tabular figures for money. Body 16 px minimum, captions 13 px minimum, no light weights below 20 px.

## Logo
- **Master lock-up:** white monogram (mirrored curved strokes around a vertical bar) + "COMMERCIAL BANK" on a blue panel with slanted left edge, offset on a green shape (M).
- The green element was added in January 2024 to express sustainability: [FT](https://www.ft.lk/financial-services/Commercial-bank-unveils-new-logo-underlining-commitment-to-sustainability/42-756982).
- **App lock-up:** "COMBANK / DIGITAL" stacked white wordmark on the login screen; app icon is a gradient "D" with a cursor (M).
- **Usage rules (A/P, not published):** do not recolour, stretch, redraw or separate the green layer; keep clear space of about the monogram's height; place on white or calm navy; minimum width about 120 px for the full lock-up. Show an "Unofficial concept" label on prototype splash, login and footer.

## Visual language
**Today (M, observed):** Colombo skyline and sky photography on login; full-bleed saturated navy tiles with faint geometric line patterns; circular navy icon buttons; thin, light-weight type; faceted grey polygon backgrounds; iOS floating tab bar.

**Proposed (P):** calm light surfaces with one navy hero; the logo's slant as a restrained motif (hero edge, progress bar); green as a small accent only; 8 pt grid, 12–16 px radii; one outline icon family with text labels; motion 150–250 ms with reduced-motion support; full dark mode; keep a Colombo/Sri Lankan sense of place in empty states and onboarding, not behind form fields.

## Assets
`brand-assets/` (see `SOURCE.txt`): logo SVG and PNG (Wikimedia Commons mirror), app icon (App Store).

## Sources
- https://en.wikipedia.org/wiki/File:Commercial_Bank_logo.svg
- https://www.combankdigital.com/ (public page and static CSS)
- https://apps.apple.com/lk/app/combank-digital/id1479196703
- https://www.ft.lk/financial-services/Commercial-bank-unveils-new-logo-underlining-commitment-to-sustainability/42-756982
