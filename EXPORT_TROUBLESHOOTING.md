# Drive Exports — Troubleshooting

The loan calculator exports an amortization plan as an `.xlsx` file to the
"Loan Offers" folder in the user's Google Drive
(`google_drive_service.dart`, `loan_export_service.dart`). The tax report saves
`ppdg3r-<year>-H<half>.xml` and `.xlsx` to the "Tax documents" folder
(`services/tax/`). The XML contains the taxpayer's personal data.

## Required OAuth scopes

Requested in `google_auth_service.dart`, and each must also be listed on the
OAuth consent screen in the Google Cloud project:

| Scope | Why |
|---|---|
| `email` | identify the user |
| `drive.file` | create, find, read and write the files the app created: the FinWise sheet, its backups and the exports |

Both scopes are non-sensitive, so the consent screen can be published without
Google verification (see `WEB_AUTH_SETUP.md`). `drive.file` doesn't see files the
app didn't create: a sheet copied by hand from the public template, or a
v2026.2 sheet made outside the app, is invisible to it.

Users who consented to an older scope set must consent again. If an
export still fails with "insufficient permissions", use **Settings → Sign out**
and sign in again; if needed, remove FinWise at
<https://myaccount.google.com/permissions> first.

## Common issues

- **"Not authenticated"** — sign out from the settings menu and sign in again.
- **A second "Loan Offers" or "Tax documents" folder appears** — the app can only write into
  folders it created, so a manually created folder with the same name is
  skipped.
- **Upload errors** — logged as `GoogleDriveService: upload failed: …`
  (`flutter logs`).

- **"The NBS rates could not be loaded"** — rates come from
  `kurs.resenje.org`; no document is made without every rate.
- **The XML button is disabled** — the half-year isn't over, it has no sales, or
  a sale lacks purchases with an original price. Import the missing years.

## Loan file contents

- **Loan Analysis** — parameters, strategy comparison, chart data tables.
- **Standard Plan** — month-by-month amortization.
- **Reduce Term / Reduce Payment Plan** — only with extra payments configured.
