# Loan Export — Troubleshooting

The loan calculator exports an amortization plan as an `.xlsx` file to the
"Loan Offers" folder in the user's Google Drive
(`google_drive_service.dart`, `loan_export_service.dart`).

## Required OAuth scopes

Requested in `google_auth_service.dart`, and each must also be listed on the
OAuth consent screen in the Google Cloud project:

| Scope | Why |
|---|---|
| `email` | identify the user |
| `spreadsheets` | read/write the FinWise sheet |
| `drive.readonly` | find an existing FinWise sheet |
| `drive.file` | create export files (`drive.readonly` can't write) |

Users who signed in before `drive.file` was added must consent again. If an
export still fails with "insufficient permissions", use **Settings → Sign out**
and sign in again; if needed, remove FinWise at
<https://myaccount.google.com/permissions> first.

## Common issues

- **"Not authenticated"** — sign out from the settings menu and sign in again.
- **A second "Loan Offers" folder appears** — the app can only write into
  folders it created, so a manually created folder with the same name is
  skipped.
- **Upload errors** — logged as `GoogleDriveService: upload failed: …`
  (`flutter logs`).

## File contents

- **Loan Analysis** — parameters, strategy comparison, chart data tables.
- **Standard Plan** — month-by-month amortization.
- **Reduce Term / Reduce Payment Plan** — only with extra payments configured.
