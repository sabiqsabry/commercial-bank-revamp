# Competitors and references (UNOFFICIAL concept)

Researched 2026-12-19 from public store listings, bank help pages and search summaries. No app was installed or tested; claims are what the source says, not verified behaviour.

## Sri Lanka

### HNB Digital Banking
Apple LK 4.3 (~2.7k). English, Sinhala, Tamil. ([App Store](https://apps.apple.com/lk/app/hnb-digital-banking/id1511404923), [HNB page](https://www.hnb.lk/digital-banking/individuals/hnb-digital-banking-app) via search)

| Does well | Adopt |
|---|---|
| Bill presentment (Sep 2026 release) | Show amount due inside the bill flow, where billers allow |
| Statement download, cheque status, standing instructions (2025) | One "Documents and schedules" area |
| Cash to Mobile: send to a phone number, withdraw at HNB ATM | Consider as a P2 journey |
| Advances against fixed deposits | Contextual action on an FD |
| Self-service username recovery; activation via call centre without a debit card | Self-service recovery from the sign-in screen |
| Per-account access setting: view, view and transfer, or hidden | Adopt in account settings |
| e-Passbook viewable without signing in | Opt-in quick-balance peek |

Its reviews also report login failures, late OTPs, forced password changes and no name lookup for other banks: avoid those too.

### Nations Trust Bank — Nations Direct (and FriMi)
Apple LK 4.1 (404). ([App Store](https://apps.apple.com/lk/app/nations-direct/id1200369339))

| Does well | Adopt |
|---|---|
| One sign-in across digital products | Fold statements and QR into one app |
| Scheduled and recurring transfers, bills and card payments | One "Upcoming" timeline |
| Personal finance management / goals | Light goals and spending view |
| In-app chat and relationship-manager support | Help on every error and result screen |
| Biometrics plus step-up for high-risk actions | Risk-based authentication |
| Instant card cash advance, card activate/deactivate (2021); instant loan against FD (2025) | Card controls on the card screen |

A reviewer wants filters beyond date range and export. FriMi: no current feature information found.

Local reviewers of ComBank also name BOC, Sampath and HNB as easier to use; BOC and Sampath were not researched.

## International

| Source | Pattern | Adopt |
|---|---|---|
| Monzo [Call Status](https://monzo.com/ie/help/keeping-your-account-secure/help-call-status) | Check in-app whether a caller is really the bank | "Is the bank calling me?" banner |
| Monzo [Trusted Contacts](https://monzo.com/help/account-security/trustedcontacts) | A chosen contact approves risky transactions | P2 opt-in for vulnerable users |
| Monzo [name check](https://monzo.com/help/payments-getting-started/cop-details-dont-match) | Confirms payee name matches the account | Show registered account name before sending (needs rail support; mock it and label it) |
| Monzo pots, instant notifications, scheduled bills (secondary reviews) | Goal sub-accounts | Make "Spaces" visible |
| Revolut (secondary reviews) | Instant freeze, single-use cards, spending categories | Freeze toggle; simple categories |
| DBS [Payment Controls](https://www.dbs.com.sg/personal/deposits/bank-with-ease/payment-controls) | Toggle overseas/online use, set limits, lock card | Card controls screen |
| DBS [Safety Switch](https://www.dbs.com.sg/personal/support/bank-ssb-safety-switch.html) | Freeze all access fast if scammed | "Lock everything" in Security |
| DBS [digiVault](https://dbs.com.sg/personal/deposits/bank-with-ease/digivault) | Money that cannot be moved digitally | P2 locked savings |

## Priorities for the prototype
1. Reliable biometric sign-in with self-service device replacement.
2. Home that answers "what do I have, what just happened, what do I want to do".
3. Three-step transfer with fee, arrival and recipient check before sending.
4. Shareable receipts and easy statements.
5. Card freeze and limits on the card screen.
6. Scan to pay inside the same app.
7. Trilingual, accessible (WCAG 2.2 AA), dark mode.

Source for general UX roundups (low weight): https://www.wavespace.agency/blog/banking-app-ux
