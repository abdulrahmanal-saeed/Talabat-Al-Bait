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

## Remaining Phase 5 work

- Connect Shopping Mode checkout and receipt linking to the settlement RPC
  with a confirmed actual total and ordered offline replay. Existing Market
  estimates and legacy shopping totals are presentation data. They cannot
  supply canonical amounts.
- Add receipt metadata correction and an explicit review flow for
  conflicting purchases. The preview preserves the receipt original and
  supports audited amount corrections on its expense.
- The preview displays threshold warnings in Budget. Delivery through the
  existing notification queue still needs to be added and tested.
- Photos, private receipt storage and OCR require a separate device spike.
  No OCR suggestions or images are submitted to the finance RPCs.
- Apply `20261203140000_phase5_finances.sql` only after production
  approval, then test the preview on both phones. Merging and publishing
  call for separate approval.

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

## First live check after approval

Record one real AED expense from the Budget tab on the first phone.
Confirm both phones show it once and agree on the month's confirmed total.
