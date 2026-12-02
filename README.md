# FinWise

A personal finance app built with Flutter. All financial data lives in a Google
Sheets spreadsheet in the user's own Drive: the sheet does the calculations and
works on its own, and the app reads and edits it.

## Features

- **Spending Log** — dated entries by category, and fixed monthly expenses.
  Categories can be added, renamed and deleted.
- **Income** — a configured monthly income that every new month starts with,
  plus one-off additions.
- **Net worth** — Savings, Portfolio, Assets and Loans. The open month is
  calculated live; **Monthly update** freezes it and starts the next one.
- **Budget** — a monthly plan in percentages, and plan vs. actual trends.
- **Goals and loans** — including an emergency fund and a loan calculator with
  early payments and Excel export.
- **Portfolio** — live prices through `GOOGLEFINANCE`, a Contributions ledger
  of buys and sells with FIFO profit, and a long-term projection.
- **Taxes (Serbia)** — Interactive Brokers CSV import (several statements at
  once), capital gains at NBS
  rates, PPDG-3R XML and an Excel overview. Informational only; see the
  limitations below.
- EUR, USD and RSD display, English and Serbian, and a mode that hides amounts.
  Localization is partial.

## Privacy

- Signs in with Google and asks only for `email` and `drive.file`: the app sees
  only the files it creates (the FinWise sheet in a `FinWise` folder, and
  exports), nothing else in Drive.
- Financial data is kept in the user's spreadsheet. Only preferences are stored
  on the device.
- Data for the tax return is kept in the device's secure storage and deleted on
  sign-out. A generated XML contains it and is saved to the user's Drive.
- NBS rates come from `kurs.resenje.org`; requests carry only a currency and a
  date.

## Getting started

Requires the Flutter SDK (developed on 3.47) and a Google Cloud OAuth client.

```bash
flutter pub get
flutter run                                  # connected device
flutter run -d chrome --web-port 8080        # web, see WEB_AUTH_SETUP.md
flutter test
```

On Windows, `tool\deploy.ps1` builds a release and installs it on an Android
phone over Wi-Fi (Wireless debugging, paired once with `adb pair`).

Google Sign-In on Android needs the debug SHA-1 of the development machine
registered in the Google Cloud project.

## Limitations

- No offline mode.
- Taxes: no options, short sales, splits, losses from earlier years or
  interest income; interest of late dividend returns (PP OPO) isn't calculated.
- Currency conversion uses fixed rates; the template's number formats are in €.

## Documentation

- [Sheet schema](docs/v2026.3-sheet-schema.md)
- [Template changelog](docs/template-changelog.md) and
  [publishing](docs/template-publishing.md)
- [Design system](DESIGN_SYSTEM.md)
- [Web sign-in](WEB_AUTH_SETUP.md) and
  [Drive exports](EXPORT_TROUBLESHOOTING.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)
- [CLAUDE.md](CLAUDE.md) — architecture and conventions
