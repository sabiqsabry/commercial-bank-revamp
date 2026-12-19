# ComBank Refresh: mobile (Flutter)

**Unofficial redesign concept · demo data.** Not made, approved or run by Commercial Bank of Ceylon PLC,
and not connected to any bank. The bank's name and logo are its trademarks, used only to present the
concept. Developed by NOVUSIAN.

## Run

Needs Flutter 3.44 (Dart 3.12), Xcode for iOS, Android Studio for Android.

```sh
node ../../shared/sync.mjs        # copy shared tokens and mock data into assets/shared
flutter pub get
flutter run                       # pick a simulator or device
```

iOS: minimum 15.0. With Xcode 27, `ios/Flutter/Debug.xcconfig` limits simulator builds to arm64, because
Flutter 3.44's architecture check fails on a two-architecture build. Remove those two lines on an Intel Mac.
To run on a physical iPhone, choose your own signing team in Xcode (none is stored in the project).
The launcher icon is the ComBank Digital icon; it is the bank's trademark, for this concept only.

Demo sign-in: username `demo`, password `demo1234`, code `123456`. Face ID is simulated.
State lives in memory and resets when the app restarts (preferences are kept).

## Check

```sh
flutter analyze
flutter test                                   # money, repository rules, sign-in, transfer, layout, interactions
flutter test integration_test/journeys_test.dart -d <udid>   # every journey on a device
tool/screenshots.sh <simulator-udid> <out-dir> # every main screen, light and dark
tool/record.sh <simulator-udid> <out.mp4>      # motion tour video
```

`test/layout_test.dart` opens every screen at 320×568 with 200% text and at 440×956, in light and dark,
and fails on any overflow.

## Layout

```
lib/domain/    models, money (integer cents), dates (Sri Lanka time)
lib/data/      BankingRepository (interface) and MockBankingRepository
lib/design/    theme from tokens.json, components, motion, sheet
lib/features/  auth, shell, home, accounts, pay, cards, deposits, insights, more
```

A real backend replaces `MockBankingRepository` only. The interface serves reads from a snapshot filled by
`load()`; mutations are asynchronous and idempotent payments are keyed by `requestId`.

## Demo behaviour worth knowing

- "Today" is `now` from `mock-data.json`.
- Fees, limits, deposit rates and exchange rates are illustrative, not the bank's.
- QR pay is a **proposed** LankaQR integration with a simulated scanner (no camera).
- Statement requests create a reference, not a file.
- Share (receipt and transaction) opens the system share sheet with plain text marked as an unofficial concept.
- A note of `timeout` on a transfer moves the money and then shows the unknown-result screen, as on the web.
- Reduced motion covers Android "Remove animations", iOS Reduce Motion and the simple view.
- Sinhala and Tamil are shown as "coming"; only English strings exist.
- Idle sessions warn after 4 minutes and sign out 60 seconds later.
- Text size is honoured up to 200%.
- `MockBankingRepository` adds simulated latency.

## Third-party

| Package or asset | Licence |
|---|---|
| Flutter SDK, `integration_test`, `flutter_test` | BSD-3-Clause |
| `lucide_icons_flutter` (Lucide icons) | MIT (package), ISC (icons) |
| `flutter_svg` | MIT |
| `shared_preferences` | BSD-3-Clause |
| `share_plus` (system share sheet) | BSD-3-Clause |
| `cupertino_icons` | MIT |
| `flutter_lints` (dev) | BSD-3-Clause |
| Inter font, bundled in `assets/fonts/` | SIL OFL 1.1 |

Licence texts are also available in the app under About → Open-source licences. No fonts or images are
fetched at runtime.
