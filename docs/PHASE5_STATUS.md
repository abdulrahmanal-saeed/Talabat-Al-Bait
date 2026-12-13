# Phase 5 finance preview

The owner directed Phase 5 to begin after both Galaxy A16 devices passed
Phase 4 idea sharing, voting, per-account favorites, the filtered random
picker and edits to separate fields on the same idea. Phase 4 recipe,
weekly planner, offline restart and notification checks remain open.

## Preview scope

- The Budget tab records manual expenses and receipts with optional store
  and item lines. Members can record audited refunds, returns and amount
  corrections. Owners and admins can set household and category limits.
- Confirmed totals use integer minor units in Drift and exact
  `NUMERIC(14,2)` in PostgreSQL. Months use the selected purchase calendar
  date. Adjustments reduce or correct that purchase's month, with a separate
  record of when the adjustment was made. Currencies have separate totals.
- Pending entries are visible on the device and stay out of confirmed
  totals. The durable outbox keeps unresolved requests for retry. The Food
  and Finance screens share the household change-feed lifecycle.
- The forward migration provides confirmed receipt-first and session-first
  settlement via `reconcile_purchase`. A household lock and unique source
  indexes keep overlapping submissions on the same expense. If two
  references already point to different expenses, the RPC returns a
  conflict for review. It preserves the original amount and attribution.
- Android backup rules cover app files, databases and preferences. This
  keeps account-scoped Drift files and pending financial writes out of
  OS backup and device transfer. In-place APK updates continue to use the
  existing app data and an additive Drift v4 migration.

## Follow-up work on the finance preview

- Shopping Mode submits the confirmed paid amount with the optional receipt
  in one settlement. The durable queue waits for earlier Market writes and
  replays the original request. Estimates never enter the expense ledger.
- Budget supports corrections to the store and printed receipt date with a
  required reason. The original and all corrections remain in history. A
  rejected draft can be reviewed without changing a confirmed expense.
- Budget threshold alerts use the current household month, separate
  currencies and exact confirmed totals. At 80% a budget may send one warning
  per member; going over 100% may send one further alert. A direct jump over
  the limit sends only the higher alert. The worker respects mute preferences
  and quiet hours. Push copies omit amounts and categories. The migration
  will not send a batch of alerts when installed; a subsequent relevant write
  or limit change evaluates the affected current-month budgets.
- Private receipt storage and OCR still require a separate decision and device
  feasibility work. The app does not submit receipt photos or OCR suggestions.
- Final two-phone acceptance is on isolated staging. Production migration and
  a public release require separate approval.

## Production deployment

The owner approved `20261203140000_phase5_finances.sql`, and it committed
in a single transaction on the existing Supabase production project.
The dashboard returned `phase_5_migration_committed`. The project's CLI
migration history table was absent before deployment. The SQL Editor
applied the versioned file and the deployment is recorded here.

The production read-only checks confirmed RLS on all seven finance tables,
six private ledger tables, four guarded RPCs, and a household-scoped,
read-only feed in Realtime. A synthetic nonmember was denied access to
the monthly summary. Both unique expense-source indexes and the household
purchase key were active. The receipt foreign key enforces new links.
Its legacy scan is deferred by the migration, and the preflight found
zero old receipt links.

Use the [signed 1.4.0+7 preview](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46967134135/artifacts/15653433060)
from `8448eb9881d79d0b6f0738d4b73d383d79afe523` for physical device testing.

## OCR research

Google's on-device ML Kit Text Recognition v2 lists English among its
supported languages and does not list Arabic script. The official
Tesseract models include Arabic and English model files. Neither source
establishes UAE receipt accuracy or compatibility with the Galaxy A16.
[ML Kit language support](https://developers.google.com/ml-kit/vision/text-recognition/v2/languages)
and [Tesseract model data](https://github.com/tesseract-ocr/tessdata_fast).

Use synthetic bilingual receipts next, with AED, Arabic-Indic and Western
digits, VAT, discounts and more than one total-looking amount. Compare the
quality of extracted merchant, date, VAT and final total, model size,
latency, offline operation and camera or file access on the supported
devices. Any selected extraction path must return suggestions for review.

## First live check

Update both phones in place to 1.4.0 and open Budget with the same home
on both accounts. Record one real AED expense on the first phone.
Confirm both phones show it once and agree on the month's confirmed total.
