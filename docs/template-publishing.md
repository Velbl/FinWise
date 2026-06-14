# Publishing the FinWise Template (Phase 5)

How to produce and ship the **pristine public template** — the free product
a stranger can copy and use end-to-end without the app.

## 1. Generate a clean template
A freshly generated template contains **no personal data** (only seeded
formulas and empty input rows), so generation = a pristine copy.

1. Run the app in debug, sign in with the **publishing** Google account
   (not your personal data account).
2. Settings gear → **"Generate v2026.3 template (dev)"**. This calls
   `TemplateService.generateTemplate()` and creates a spreadsheet titled
   *"FinWise (v2026.3 preview)"*.
3. Open it, rename to **"FinWise Template `<version>`"** (e.g.
   `FinWise Template 2026.3.0`, matching `TemplateService.templateVersion`).
4. Optionally run the dev **"Add dashboard charts"** action if charts aren't
   already present (new templates include them).

## 2. Sanity-check before sharing
- Start Here reads cleanly; **Template version** line matches the release.
- Settings dropdowns work (currency, categories); category dropdown drives
  the Spending Log.
- Enter a couple of sample rows in Net Worth / Budget / Spending Log and
  confirm the Dashboard + charts populate, then **delete the samples**.
- Confirm `_App` tab is hidden.

## 3. Share it
- File → Share → **General access: Anyone with the link → Viewer**.
- Distribute the **"Make a copy"** link: take the normal URL and replace the
  trailing `/edit...` with **`/copy`**. Viewers get their own editable copy,
  your master stays read-only.

## 4. Known limitations (document these for users)
- **GOOGLEFINANCE freezes on Excel download.** Live prices work in Google
  Sheets; downloading as `.xlsx` freezes them to their last value. Acceptable
  for the secondary Excel target.
- **Dashboard richness is Sheets-only.** The Dashboard's status colors
  (conditional formatting) and in-cell mini-charts (SPARKLINE) render in
  Google Sheets but do **not** survive the `.xlsx` download. The emoji status
  strip, the data, and the embedded charts do carry over. The template is
  designed to live in Google Sheets; `.xlsx` is a lossy export.
- **Currency symbol isn't fully formula-driven.** Changing the Settings
  currency updates displayed labels, but cell *number formats* are reapplied
  by the app or manually (no Apps Script — scripts in distributed templates
  trigger scary authorization prompts).
- **Don't rename tabs/headers.** The app locates data by these names and the
  named ranges.

## 5. Release discipline
- Bump `TemplateService.templateVersion`, add a `docs/template-changelog.md`
  entry, regenerate, re-share — all in the same change.
- Keep `SheetSchema.version` (schema contract) and `templateVersion`
  (published artifact) in step: a schema change is MAJOR/MINOR and usually
  needs a migration; template-only polish is a PATCH bump.
