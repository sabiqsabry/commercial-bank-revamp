# Feature and journey inventory — ComBank Digital (UNOFFICIAL concept)

Researched 2026-12-19. Priority: **P0** core prototype; **P1** next; **P2** later or placeholder.

Evidence tags:
- **S** seen in the provided screenshots
- **L** store listing / App Store screenshots
- **W** present in the public web bundle's templates (platform capability; **may not be enabled for retail customers**)
- **G** bank user guide, seen only through search summaries (may be out of date)
- **N** other public page or news

**Field and step lists are a prototype specification.** Only the fields visible on the other-bank transfer and own-account screens, and the repeat settings in the web guide, are confirmed. The rest are proposed.

## Shared payment pattern
1. From account (with available balance) → 2. Payee → 3. Amount → 4. When (now / later / repeat) → 5. Review (fee, rail, arrival) → 6. Authorise (biometric/push, OTP fallback) → 7. Result (reference, share/download receipt, save payee).

## Onboarding and access
| P | Feature | Fields / steps | Evidence |
|---|---|---|---|
| P0 | Sign in | Username → password/PIN, or biometric; push approval with OTP fallback | S, W, L |
| P0 | Language | English / Sinhala / Tamil | S, [N](https://www.dailymirror.lk/business/ComBank-Digital-goes-trilingual-to-enhance-inclusivity/215-281976) |
| P1 | Enrol / self-register | Account or card verification → mobile OTP → username, password → register device | S, G, W |
| P1 | Forgot username/password, unblock | Identity → OTP → new credential | S, W |
| P1 | Device and browser management | List, name, last used, remove, register | S, W |
| P2 | Pre-login services | Notices, rates, branch/ATM locator, manual, offers | S, L |

## Accounts
| P | Feature | Fields / steps | Evidence |
|---|---|---|---|
| P0 | Overview | Accounts and cards; available, current, holds; favourites | S, W |
| P0 | Account detail and history | Search; filter by date, type, amount; transaction detail; receipt | S, L, W |
| P0 | Statements | Account → type/period → file type → download | W (keys: statement type, from account, file type) |
| P1 | Nicknames, hide/link accounts | Account, name | W |
| P1 | Online activity log with receipts | Filter, download | N (key facts, via search), W |
| P2 | Open account (savings, FD) | Product → currency → funding account → terms → confirm | L, W |
| P2 | Paper statement, cheque book, stop cheque, bank draft | Account, range/leaves/cheque no., delivery branch | W |

## Transfers
| P | Feature | Fields / steps | Evidence |
|---|---|---|---|
| P0 | Own accounts | From, To, Amount, Date, Recurring, Beneficiary comment, T&C. No OTP per web guide | S, L, [G](https://www.combank.lk/info/file/93/combank-digital-user-guide) |
| P0 | Within ComBank | From, account number, beneficiary name, amount, date, purpose/comment | S |
| P0 | Other local banks | From, bank, account no., name, amount, date, recurring, **purpose of payment**, sender's description, beneficiary comment, T&C. CEFTS if supported, else SLIPS; above Rs 5M via RTGS | S, G |
| P0 | Saved payees / beneficiaries | Name, bank, account, nickname; search; groups on web | S, W; in-app adding disputed by reviews |
| P0 | Predefined templates | Save from form (star); pick → amount → confirm. Pre-authorised limit can skip OTP | S, G |
| P1 | Scheduled and recurring | "Repeated Transfer": frequency, first payment date, end date; view/edit/cancel upcoming | S, G, W |
| P1 | History | Past, upcoming, outward; status; filter; receipt | S, L |
| P2 | Foreign-currency own transfer / international | Currency, rate, SWIFT, beneficiary address, purpose, charges option | L (screenshot), W |
| P2 | Proxy / PayID-style, person-to-person | Mobile or ID | W only |
| P2 | PayPal withdrawal to account | Link PayPal → amount → account | [N](https://colombogazette.com/2026/05/29/commercial-bank-enables-paypal-withdrawals-via-combank-digital-platform) |

## Bills, QR and cash
| P | Feature | Fields / steps | Evidence |
|---|---|---|---|
| P0 | Bill payment | Category → biller → account/reference no. → amount → from → OTP. 100+ billers in nine categories (telephone, electricity, water, cards, insurance…) | G, N |
| P1 | Saved billers, scheduled bills | Nickname, schedule, reminders | W, G |
| P1 | Government payments (IRD, Customs, EPF, ETF, etc.) | Institution → reference fields → amount | [N](https://www.dailymirror.lk/business/ComBank-Digital-links-Commerce-Dept-for-online-payments-with-LankaPay/215-281107), W |
| P0 (concept) | **QR pay (LankaQR)** | Scan → merchant → amount → source → confirm → receipt | Not found in ComBank Digital; offered by the separate [Q+ app](https://www.ft.lk/financial-services/ComBank-upgrades-Q-Payment-App-to-introduce-Send-Money-fund-transfers-facility/42-744793). Prototype as a clearly marked integration |
| P2 | Mobile cash / cash to mobile (cardless) | Mobile no., amount, PIN → ATM | **Not verified as a ComBank Digital feature.** ComBank ATMs serve third-party eZ Cash / mCash wallets |
| P2 | Mobile reload | Operator, number, amount | Verified only for Q+ (N) |

## Cards
| P | Feature | Fields / steps | Evidence |
|---|---|---|---|
| P0 | Card list and detail | Type, masked no., limits, balance, due date | S, L, W |
| P0 | Pay own ComBank credit card | Card, from, amount (min / statement / full / other), date | L, G |
| P0 | Block lost or stolen card | Card → reason → confirm | L, W |
| P1 | Temporary freeze / enable | Card toggle | W (enable/disable templates); not verified in app |
| P1 | Pay third-party ComBank card; cash advance from card | Card no. / card, amount, account | L, G, W |
| P1 | Card limits | Choose within min/max | W |
| P2 | Activate, replace, PIN change, load prepaid card | Card details, OTP | W, L |
| P2 | Other-bank card payment | Bank, card no., amount | Reported missing in a review |

## Deposits and loans
| P | Feature | Fields / steps | Evidence |
|---|---|---|---|
| P1 | Open fixed deposit | Tenure, amount, interest option, maturity instruction, from account → review | L, W, [N](https://www.combank.lk/personal-banking/term-deposits/fixed-deposits) |
| P1 | My loans | Outstanding, instalment, schedule | S |
| P2 | Pre-approved / new loan | Amount, tenure → APR, fees, schedule → apply → track | L |
| P2 | Loan against e-FD | FD, amount, repayment period, purpose, facility type, employment/residence status | W |
| P2 | Redeem / top up time deposit; treasury bills; goals ("Spaces": target, date, swipe to move) | | W, L |

## Alerts, limits, profile, requests
| P | Feature | Fields / steps | Evidence |
|---|---|---|---|
| P0 | Notifications and my alerts | List, unread, detail | S, W, L |
| P1 | Alert setup and delivery | Event, account, threshold; SMS/email/push, language | S, W |
| P1 | Daily transaction limits | Bank default or own limit, within bank maximum; separate web and mobile | W, G |
| P1 | Change username / password, email, contact details | Current, new, confirm, OTP | S, W |
| P1 | AIT / tax certificates | Year, account → request/download | S, W |
| P2 | Offline requests | Request type, form, track | S (menu only; contents unknown) |
| P2 | Secure messages, standing/direct debits, nomination, pawning payment | | W |
| P2 | Rates, FX chart, locator, offers | | L, N |

## Public fees and limits (check before showing as fact)
| Item | Value | Source / confidence |
|---|---|---|
| CEFTS or SLIPS, online/mobile | Rs 25 (over the counter Rs 100) | [Tariff, effective 1 Jun 2026](https://www.combank.lk/rates-tariff), via search summary |
| RTGS | Rs 400 | same |
| SLIPS recall | Rs 250 | same; table labels unclear |
| Personal digital banking annual fee | Rs 1,000 from year 2 | same; applicability to ComBank Digital unconfirmed |
| CEFTS per-transaction maximum | Rs 5,000,000 | [LankaPay](https://www.lankapay.net/en/for-you/real-time-payments-cefts) |
| RTGS routing / cut-off | Above Rs 5M, 10:00 on working days | Web guide (G), possibly old |
| FD minimum | 1/2/3/6 months Rs 25,000; 4 months Rs 500,000; 1 year Rs 10,000; longer Rs 100,000 | Bank FD page, via search |
| In-app loan | Rs 100,000–1,000,000; 6–84 months; APR up to 17% | [App Store](https://apps.apple.com/lk/app/combank-digital/id1479196703) |
| Q+ Send Money (not ComBank Digital) | Rs 100,000 per transaction, Rs 200,000 a day default | [Q+ key facts](https://www.combank.lk/downloads/file/237/q-payment-app) |

**Not verified:** ComBank Digital default daily limits, OTP thresholds, password and lockout rules, fees per bill payment, SLIPS cut-off time, and which **W** features retail users actually see.
