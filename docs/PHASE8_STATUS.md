# Phase 8: Reports and sharing

## Monthly finance report

Open Budget, choose the month and currency, then open Monthly finance report.
The report uses the active account and household's on-device finance ledger.
Recent remote changes can be missing while the device is offline or catching
up. Pending and rejected drafts never enter the report. Changing the active
account or household closes access to the previous report data.

Confirmed corrections and refunds are counted in the original purchase month.
The report shows net spending, the saved overall budget and remaining amount,
confirmed category totals, and the exact change against the entire previous
month when both periods have records. It does not treat a month with no
records as a confirmed zero or convert currencies. The current month may be
partial. The view updates when the scoped ledger syncs, and doesn't save a
new server-side report or send notifications.

Shopping, food, tasks and inventory summaries,
backup and restore, and deterministic suggestions are separate
slices. Automatic monthly report notifications are in Step 9. The final
signed two-phone acceptance, production migration and release are separate.

The finance report also shows rounded budget utilization and a breakdown by
recorded receipt store. Stores are grouped by the exact trimmed receipt name,
not a retail chain lookup. Expenses without a matched receipt store stay in a
separate group, and adjustments still affect the original expense amount.

A year-over-year comparison pairs January through the selected month with the
same months in the prior year. It separates recorded zero from missing local
records. It does not present an incomplete year as a full-year total or infer
any missing data. The amounts use the selected currency and confirmed net
spending, with corrections applied to the original purchase month.

Average daily recorded spending divides confirmed net expenses by calendar
days: the whole selected past month or through the current household day,
inclusive. Future-dated expenses are excluded from this metric. A month with
no qualifying records, a future month, or unavailable household date has no
average. Display rounds to the nearest minor unit, ties away from zero.
The figure is in-app only and measures synced records, not off-app spending.

From the planner, a household member can explicitly save the missing-ingredient
estimate for a synced uncooked meal dated today or later. The server checks the
shown price sources and quantities against confirmed records before saving and
rejects changed estimates. It never records an actual meal cost, changes stock
or finance, or backfills earlier meals. The monthly report lists one latest
saved estimate per planned meal in the selected month and currency. Blank and
zero remain distinct. These separate meal estimates are not added together:
several meals may have used the same pantry snapshot. The signed same-household
meal backup includes estimate history and can restore it with a missing meal
on the originating database, without overwriting existing meals or estimates.

The weekly planner can estimate groceries for the remaining confirmed uncooked
meals in the selected week. It pools ingredient requirements before comparing
with stock, so the same stock is only counted once. Only batches recorded as
usable through the last included meal are counted. Incomplete recipes or
unpriced requirements suppress the total. The estimate is read-only, prorated,
and does not claim actual spending or full-pack checkout prices.

The separate date-range view reads confirmed net spending from the same
scoped ledger for any selected inclusive range and currency. It groups by
original purchase date and keeps posted adjustments with their purchase.
The scrollable daily bar chart distinguishes recorded zero from missing days;
a tap highlights the date and its exact amount. This does not change budgets,
monthly reports, exports, or filters for the other household summaries.

## CSV, Excel, PDF, and manual sharing

Share CSV from a monthly finance report with confirmed expenses. Review the
privacy warning, then choose the app and recipient yourself via Android's
share sheet; WhatsApp is an option only when the device offers it. There is
no automatic send or service integration. The UTF-8 file contains this
month/currency's synced finance summary, category and receipt-store totals.
It omits member names, IDs, line items, and drafts. It is not a backup or a
complete ledger and cannot be imported. Share sheets and recipients may keep
copies of the file. Other export formats are separate work.

Share Excel generates an XLSX workbook containing the same scoped summary.
The workbook stores household labels as inert text and normal-sized money as
numeric cells; values beyond Excel's 15-digit precision are stored as text
so that digits are never silently truncated. The same privacy confirmation
and device share controls apply. There is no server-side workbook storage.

Share PDF generates a paginated A4 finance summary in the app language on the
phone, using the bundled Cairo font. The same privacy confirmation and native
share sheet apply; there is no remote PDF rendering, storage, or send.

## Recorded receipts

The report counts synced receipts and their recorded line count in the selected
month and currency. It uses the corrected receipt date when present and
otherwise the original receipt date, independently of the expense's ledger
month. Lines can each cover multiple units; no quantity or shopping-trip
count is inferred. Drafts are excluded. The separate named-product count deduplicates trimmed
receipt labels across the month, not units or verified catalog identities.
Export files remain finance summaries.

A connected household member can transcribe a receipt-level discount after a
receipt has been linked to a confirmed expense. Only explicit amounts count;
a recorded zero differs from a blank field. A correction or clear creates
another revision without changing the paid amount, expense, price history,
or offers. The online monthly view sums the latest entries and shows how
many confirmed receipts contributed. Other report exports do not include it.
Same-household standalone receipt and completed-trip backups keep the signed
discount history; preview stays read-only and restore never overwrites live data.

## Recipe suggestions from synced stock

Food > Recipes can show matching saved recipes in the current filters. Every
recorded ingredient needs one unambiguous normalized-name match, enough
confirmed quantity in a compatible unit and a batch not past its recorded
expiry date in the household timezone. Unknown expiry does not prove a batch
is usable; check stock before cooking. No account, internet feed, AI service,
recipe creation or stock movement is triggered by a suggestion. This is not a
missing-ingredient shopping flow or a recommendation based on dietary needs.

Saved recipe details can estimate the missing quantities against synced
stock and price a shortage after the user selects the matching catalog
product. Each estimate prorates the latest confirmed receipt line at or
before the household date in household currency and compatible units. It
shows the source date. Unknown expiry/stock, ambiguous matches and missing
prices do not become zero. This is not an actual meal cost, current checkout
total or historical monthly estimate. Selecting a product saves nothing.

## Recorded meals

The report shows confirmed meal plan entries in the selected month, grouped
by scheduled day. Of those, it counts how many are marked cooked, even if
cooking happened on a different day. Currency, local pending edits, and drafts
are excluded. These counts do not infer actual meal costs.
Export files are still scoped to the finance summary.

My favorites lists up to ten different planned meals for the selected month
that the signed-in member has currently marked as a favorite in confirmed
synced records. It does not show anyone else's preferences, votes, pending
changes, or entries outside the selected plan, and does not add favorites to
exports or backups. The current favorite flag is not a historical snapshot.

## Tasks due in the selected month

The report shows current synced states for scheduled tasks due in the selected
month: open, completed, and those with a repeat rule (a subset, not a separate
status). Pending operations and unscheduled tasks do not count. This is not
an activity total for actions taken during that month; finance exports are
unchanged.

## Completed shopping trips

The report counts completed shopping sessions via the existing authenticated
household read. Month boundaries use the household timezone and the confirmed
session end timestamp; the count is not filtered by currency. Local drafts,
unfinished sessions, and off-app shopping do not count. The device needs an
online read for this section; an unavailable value is not shown as zero.

The same read ranks up to five exact trimmed store names attached to those
completed trips and shows how many trips had no store. It never substitutes a
receipt store or guesses whether two spellings mean the same place. Average
trip cost uses only those trips linked to a confirmed expense in the selected
currency, net of posted adjustments. The report shows its coverage, does not
use estimates or assume missing costs are zero, and rounds to the nearest
minor unit. Exports are unchanged.

## Month-to-month recorded price changes

The online report compares weighted average paid package prices on confirmed
receipt lines from the selected month and the previous one. Comparisons
require the same explicitly linked product, recorded store name, physical
package size and currency. Corrected receipt dates and store names take
precedence. The section shows the five largest changes of at least 10%, with
both rates and receipt-line coverage. This display cutoff is not a warning
threshold. It does not infer discounts, savings, offers or retailer prices.

## Stock expiry snapshot

Shows positive-quantity synced batches due to expire today or within the next
seven calendar days (the existing Inventory display window), past their
recorded dates, or without a date. It uses today's household date, not a
snapshot of the selected report month. It neither estimates waste nor treats
a recorded date as proof of safety. No change to alert settings or delivery.

## Monthly inventory activity

With an online household read, counts confirmed batch additions, uses,
corrections and discards in the selected household month using the movement
recording timestamp. Includes distinct inventory items involved in discards
and the subset of discards recorded strictly after the batch's then-recorded
expiry date. Unknown expiry never counts toward the subset. These are event
counts, not quantities or a finding about why someone discarded a batch.
Does not expose discard reasons or member IDs and does not estimate waste.

## Task backup and restore (first recovery slice)

The household owner can export up to 500 confirmed task records from Settings.
The portable JSON file is not encrypted; choose a trusted destination. No
credentials, pending operations, task history, or other features are in the
file. Server integrity checks bind it to the original database and household.
Preview shows missing, identical, changed, and unresolvable records without
writing. Restore requires confirmation, re-checks scope and preview, and adds
only missing tasks. Any conflict or unresolved link blocks the whole import.
Repeat preview after a successful import shows no additions. Restore does not
emit notifications. It does not recover a lost household or database; keeping
its signing key is necessary for project-level recovery. No production restore
has been run. Finance, shopping, food, inventory and media are not backed up
by this slice.

## Recipe and idea backup

The same-household owner can preview and restore a separate confirmed recipe
and idea JSON archive, with the same bounds and integrity checks as tasks.
Food entry IDs and recipe quantities are preserved. Existing entries are
never changed; unresolved creator IDs and other conflicts block the import.
Meal plans, favorites, votes, and other record groups are not included.

## Meal plan backup

A separate owner-only JSON archive covers confirmed scheduled meals and their
recorded cooked state, including dates, slots and cook attribution. The meal
archive does not contain the referenced recipes or ideas. Restore those first
if needed. Restore only adds missing meals; a changed record, an occupied slot,
or a missing reference blocks the whole import. Restore syncs the meal state
without notifying anyone about old meals. This does not recover previous
versions of meal plans or personal votes and favorites.

## Stock backup

The owner can export confirmed stock items, batches, movement history, and
receipt-line links. Exact stock amounts are stored as decimal text. The
unencrypted archive contains no receipts, totals, photos, client drafts or
operation requests. Preview and confirmation only add missing items or batches
with their original signed movement records. A conflicting item name or ID,
occupied receipt line, missing link, changed or missing stock replay state,
or changed preview blocks the entire restore. There must have been no newer
confirmed stock operation since the archive. This is not a database replacement.
Receipt totals, transaction records and membership are not changed, and
recovery does not replay notifications.

## Budget limit backup

The owner can export confirmed monthly budget limits and categories, with
exact decimal amounts, in a separate unencrypted JSON file. Restore can add
only a missing limit whose latest ordinary finance update still exactly
matches the archive. A live conflicting limit, newer edit, or missing
reference blocks the whole restore. Restore emits a sync update without
replaying historical budget alerts. It does not restore purchases, receipts,
refunds, or other spending records.

## Standalone expense backup

A separate owner-only unencrypted JSON file includes confirmed expenses
without a receipt or shopping-session link, with their original adjustments
and refunds. Amounts use exact decimal strings. Recovery only adds missing
whole expense bundles after checking the preserved purchase and adjustment
replay records, latest ordinary finance projections, and unique purchase key.
A recently changed, linked or conflicting purchase blocks the restore. A
recovered expense keeps its original identity and currency, and syncs without
sending a retrospective notification. This is not a full finance backup;
receipt-linked and shopping-session-linked expenses are not included.

## Receipt-backed purchase backup

A separate owner-only archive covers confirmed receipt-backed purchases with
no linked shopping session. It keeps original receipt lines, price snapshots,
receipt corrections, adjustment history and exact amounts. Photos are not
included. A missing purchase and its whole missing receipt graph may be
restored together. Partial or conflicting bundles, receipt-to-stock history,
shopping links, changed or missing finance replay records and stale previews
block restore. There must not be a newer finance operation since the archive.
This does not overwrite live data or replay old budget alerts.

## Shopping data export (no restore)

The household owner can choose where to save an unencrypted structured file
of synced catalog entries, lists, shopping items, recurring schedules and
recorded runs, and trip records. It excludes media URLs, barcodes, linked
receipt details, and pending device operations. Amounts and quantities are
exact decimal text. It does not send to a recipient automatically. This
export is for reference and cannot be used to import or restart a shopping
schedule. Shopping restore is not implemented in this slice.

## Shopping list backup and restore

A distinct signed archive can recover missing confirmed catalog entries,
shopping lists and items not linked to recurring schedules. It is unencrypted
and omits media and barcodes. It does not recover trips or checkouts, recurring
rules or run history. The owner can only add missing rows whose latest private
integrity record matches the signed archive. An ordinary removal writes a
separate marker and cannot be undone by restore. Existing rows and recorded
buyer attribution are preserved. Conflicting data blocks the whole restore.
Restored records sync without replaying original shopping notifications.

## Completed shopping trip backup

A separate signed, unencrypted file covers completed shopping trips, and their
confirmed checkout expense, original receipt graph and adjustments if linked.
Active and paused trips and receipt photos are excluded. The original trip,
checkout identity, receipt relationships and exact amounts can be recovered
only where the preserved authoritative trip marker, finance source state,
and required references still match. Partial and conflicting receipt graphs,
known stock links, changed finance state and stale previews block recovery.
The same-household restore cannot rerun checkout, reopen a trip or send an
old alert. Completed history without a checkout remains without one.

## Recurring shopping rule backup

A separate signed, unencrypted archive covers recurring rules and deduplicated
run history. A missing rule may be restored only while its preserved integrity
markers and references match. Existing rules and changed/partial run history
are not rewritten. Recovered rules are paused without an active due timestamp.
The owner can select and confirm a future date and time in the household
zone through Recovered schedules. A stale schedule or timezone, a mismatched
recurrence date and already-recorded occurrences are rejected. Recovery never
runs an old occurrence, creates a new shopping item or sends an old alert.

## Manual recipe and receipt sharing

Saved recipes can share exact ingredient quantities and instructions without
private notes, member IDs or preferences. Confirmed receipt summaries contain
the recorded store/date, original paid total and available line amounts, not
images, refunds, correction reasons or entire expense history. Both show the
exact text before opening the device share sheet. The device owner selects
the destination; no automatic WhatsApp send or third-party account access.

## Monthly expense attribution

The app report groups confirmed net amounts by the original expense recorder,
not necessarily the payer. Adjustments follow the original expense, not the
member who made the adjustment. Names come from the current household roster;
unknown or unavailable members are combined rather than exposing IDs. Names
and member totals do not enter CSV, Excel or PDF exports.

## Product and store frequency from receipts

The in-app receipt report lists up to five recorded product names and five
recorded store names by receipt count for the selected month and currency.
A product contributes at most once per receipt, not once per line or unit.
Names are trimmed with whitespace normalized, with no inference of catalog
identity, store visits, off-app purchases, or prices. Exports are unchanged.

## Most frequently marked-cooked meals

The meal section shows up to five synced recipes or ideas, counted by confirmed
meal occurrences marked cooked and grouped by planned month. The grouping uses
stable saved entry identity, not name similarity, and displays current synced
names. It distinguishes missing names, excludes pending edits and does not
infer a preference, meal cost, or consumption.
