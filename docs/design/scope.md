# Build scope (both platforms, same names and behaviour)

1. Sign in: splash/logo reveal, short onboarding (skippable, pausable), username -> password, biometric
   button (simulated), OTP step (paste allowed). Language switcher placeholder (EN / සිං / தமிழ்) only if real strings exist; otherwise say "coming".
2. Home: greeting, balance hero (hide/show), quick actions, accounts, upcoming bills/payments, recent activity, rates.
3. Accounts: list, detail, history with search + filters, transaction detail + receipt, statement request.
4. Pay & Transfer: own accounts, within ComBank, other banks (CEFTS/SLIPS/RTGS shown with fee + arrival),
   saved payees (add new), scheduled & recurring (list/cancel), bill payment + saved billers, QR pay
   (simulated scanner, labelled as a proposed integration). Flow: form -> review -> authorise -> receipt.
   Success really updates balance and history in the mock repository; validate insufficient funds and limits.
5. Cards: carousel, freeze/unfreeze, limits, details reveal, pay credit card, block lost card (confirm).
6. Deposits & loans: FD list, open FD with maturity preview, loan detail + schedule.
7. Insights: spending by category, month in/out, trend.
8. Notifications, profile, security (devices with remove, change password), transaction limits, theme
   (system/light/dark), "Larger text & simple view", help, About (novusian credit + unofficial notice).
