# Audit — ComBank Digital app and web (UNOFFICIAL concept)

Researched 2026-12-19. Severity: **S1** blocks money or access / security harm; **S2** serious friction or accessibility failure; **S3** moderate; **S4** polish.

**Limits of this audit:** five iOS screenshots; public store reviews (anecdotes, self-selected, not reproduced); static HTML/CSS/JS templates of the public web portal (not rendered, no login, no screen-reader or device testing). WCAG verdicts are from measured colours or markup, not a full conformance test.

**Ratings:** Apple LK 3.4 (2,750 ratings, v1.22.0, 2026-11-26) per the [iTunes lookup](https://itunes.apple.com/lookup?id=1479196703&country=lk). The [Google Play LK page](https://play.google.com/store/apps/details?id=combank.com.combankdigital&hl=en&gl=LK) showed 4.4 (19.4K); other regional listings reportedly show 3.2–3.4. Recent Apple written reviews are overwhelmingly 1-star.

## A. Access and security

| # | Sev | Problem | Evidence | Redesign response |
|---|---|---|---|---|
| A1 | S1 | "Maximum registered devices" lockout after reinstall/reset, with no self-service exit | Play review 5 Nov 2026; Apple review 4 Sep 2026 (Sinhala) | Device list reachable during sign-in; replace an old device after strong verification |
| A2 | S1 | Lockout after few (some say one) wrong PIN attempts; recovery means password reset | Apple reviews Jul–Sep 2026 (unverified) | Show attempts left; timed cool-off; recover with biometrics + OTP |
| A3 | S1 | OTP late or missing, especially when roaming | Apple review 31 May 2026; [search of reviews](https://au.trustpilot.com/review/www.combank.net) | In-app push approval/soft token first; resend timer; email or authenticator fallback |
| A4 | S2 | Passwords: paste and password managers blocked, no show-password, forced change every ~3 months | Apple reviews 4 Sep, 10 Dec 2026 | Passkeys/biometrics; allow paste and autofill; reveal toggle; no periodic expiry. [WCAG 3.3.8](https://www.w3.org/WAI/WCAG22/Understanding/accessible-authentication-minimum.html) |
| A5 | S2 | Biometric/Face ID sign-in fails or keeps asking for credentials | Apple reviews 16 Nov, 2 Nov, 30 Jul 2026 | Reliable biometric-first sign-in with a clear reason when it is disabled |
| A6 | S2 | Opaque security closures ("suspicious behaviour", "security checks") | Play review (26 Nov 2026) | Plain-language cause, fix steps, support link |
| A7 | S3 | Password-recovery mobile field rejects normal 10-digit Sri Lankan numbers | Apple review 22 Sep 2026 (not reproduced) | +94 prefix picker; accept 07X and +94 forms |

## B. App screens (from screenshots)

| # | Sev | Problem | Redesign response |
|---|---|---|---|
| B1 | S2 | Payment form labels, placeholders and helper text are pale grey: about 2.25:1 (labels), 1.69:1 (placeholders), 2.66:1 (grey icons/meta). Fails WCAG 1.4.3 / 1.4.11 | `text.muted #5B6B7C` (5.47:1); persistent labels |
| B2 | S2 | White on orange "Continue" is 3.35:1 (fails for normal-size text) | White on `#006FBA` (5.27:1) |
| B3 | S2 | Full account numbers shown on home, forms and history; no hide-balance control | Mask to last 4, tap to reveal/copy, privacy toggle |
| B4 | S2 | Home is titled "Favourites": no total, no account nickname or type, no recent activity, no quick actions | Overview with net position, named accounts, recent transactions, Pay/Scan/Transfer |
| B5 | S3 | Card tiles make the cardholder's name the largest element; no card type, due amount, limit or freeze | Card art with product, last 4, outstanding, due date, controls |
| B6 | S3 | "Available", "Current" and "Total Holds" are not explained | One headline figure; "on hold" row that opens the list of holds |
| B7 | S3 | A large gear watermark on the balance tile looks tappable | Remove decoration that mimics controls |
| B8 | S2 | History rows are titled by transfer type, not payee; raw fields such as "Action: Create" are always expanded, so only about two items fit | Payee, amount, status in one row; details on tap |
| B9 | S3 | Third history tab is cut off ("OU…") | Segmented control that fits, or filter chips |
| B10 | S3 | Dates are inconsistent: `12/6/26` (US) in history, `06-12-2026` on profile | One format: "6 Dec 2026" |
| B11 | S2 | Icon-only controls (star, download, device, three circles, power) have no visible label | Labelled actions; accessibility labels |
| B12 | S3 | Tabs "Portfolio / Transfers / User / Services"; "User" mixes security, alerts, tax certificates and loans; bill pay has no visible entry | Home / Pay / Cards / Accounts / More, with search |
| B13 | S3 | Red "!" badge on Services with no explanation | Badge only for actionable items, with the item listed |
| B14 | S2 | A promo banner ("Transact & Win…") sits inside the payment form and is clipped | No marketing in money flows |
| B15 | S2 | One long form: "LKR 0.00" prefilled, no fee, rail (CEFTS/SLIPS) or arrival time visible, low balance not flagged, T&C toggle shown on the form, no submit button in view | Steps: payee → amount → review; fee and arrival up front; inline balance check; consent once; sticky CTA |
| B16 | S3 | Login: notice card bleeds off-edge; "Services", "Enrol" and "User Manual" are small grey pills over a busy photo | Solid sheet; notices in a list; full-size buttons |

## C. App, reported in reviews

| # | Sev | Problem | Evidence (Apple LK RSS) | Response |
|---|---|---|---|---|
| C1 | S1 | Transfers fail, app unavailable for days | 10 May, 3 Aug, 30 Aug, 20 Nov | Status page, safe retry, clear "was money taken?" state |
| C2 | S2 | Dated, complex, jargon-heavy, too many fields | 18 Sep, 8 Oct, 29 Oct, 2 Nov | Plain language, progressive disclosure |
| C3 | S2 | Cannot save a payee in the app / add beneficiary is web-only | 25 Apr, 21 Jul, 2 Nov | Save payee from the success screen |
| C4 | S2 | Slow | 21 Jul, 25 Aug, 2 Nov | Skeletons, caching, performance budget |
| C5 | S2 | No QR pay, no other-bank card payment, statement download hard; several separate apps (ePassbook, Q+) needed | 22 May, 9–10 Sep, 8 Oct | One app: scan, statements, card payments |
| C6 | S3 | Copy/paste blocked in transfers | 30 Jul | Allow paste with verification of the pasted value |

Feed: https://itunes.apple.com/lk/rss/customerreviews/id=1479196703/sortby=mostrecent/json

## D. Web portal (public sign-in page and its static templates)

| # | Sev | Problem | Evidence | Response |
|---|---|---|---|---|
| D1 | S2 | SMS OTP field blocks **paste and copy** | `smsotpAuthContextItem` template: `ng-paste` / `ng-copy` call `preventDefault()` | Single field, `autocomplete="one-time-code"`, paste allowed |
| D2 | S2 | Autofill disabled | Login form `autocomplete="off"` | `username`, `current-password` |
| D3 | S2 | Sign-in username appears to be labelled by placeholder only | Login template passes `place-holder`, no `<label>` there (not rendered/tested) | Visible labels |
| D4 | S2 | Zoom disabled on iPhone sign-in; layout assumes a 480 px minimum and is scaled down | Viewport script sets `user-scalable=no` | Truly responsive; never block zoom |
| D5 | S3 | Some actions are `<a href="">` or clickable `div`/`span` | Templates | Real buttons/links, visible focus (stylesheet also has 12 `outline:0` rules) |
| D6 | S3 | Raw translation key visible to non-script fetchers | Page text showed `{{'message.job_notifications.completion_message' …}}` | Server-rendered shell / no-flash loading |
| D7 | S2 | Browser registration: users report being limited to one browser, and trouble abroad | Play review 21 Nov; Apple review 20 Aug | Trusted-browser list with self-service add/remove |
| D8 | S3 | Email OTP to log in, then SMS OTP to act; AIT certificate download failing | Play review 21 Nov (single report) | Risk-based step-up; one channel; certificate centre |

## E. Content

| # | Sev | Problem | Response |
|---|---|---|---|
| E1 | S2 | App Store loan example says a Rs 100,000, 60-month, 15% loan has a *total repayment* of Rs 2,379. That matches the **monthly instalment**, so the label looks wrong ([listing](https://apps.apple.com/lk/app/combank-digital/id1479196703)) | Show monthly, total and interest separately |
| E2 | S4 | App Store screenshots show an old UI (dated 2019–2020) | Refresh with releases |
