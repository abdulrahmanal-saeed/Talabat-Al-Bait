# Phase 6: Inventory and prices

## Inventory database foundation

- Inventory items and their batches belong to one household. Each batch can
  have a calendar expiry date. Quantities are exact to three decimal places.
  An item's unit cannot be changed once any stock has been recorded.
- Adding, recording use, discarding and correcting stock append movement
  records and update cached quantities in one transaction. Corrections are
  deltas. Corrections and discards reject a stale batch revision rather than
  overwrite another member's change. Replaying a successful request with the
  same actor, operation ID and payload does not apply the movement again.
- No action is taken by merely viewing stock. Recording use without a batch
  chooses the earliest non-expired batch first. Expired stock stays visible
  until explicitly discarded. Dates are evaluated in the household timezone.
- Clients read the household-scoped change feed and use checked RPCs; they
  cannot write the tables or ledger directly.

This is backend-only. The bilingual app screen, persistent offline sync,
plain stock status, purchase links, price history, offers and any expiry
notifications are not included here. No migration has been run on a live
project for this change. Final acceptance is on isolated staging; production
and public release require separate approval.

## Inventory app follow-up

- Open Inventory from Our Home. The Arabic and English screens show a plain
  stock status by default; quantities can be shown on demand. The low badge
  means one unit or less. Expired batches stay visible with a date warning,
  and are excluded from the available quantity. The household timezone is
  used when known; a labeled UTC fallback is used otherwise.
- Members can add an item and then record dated or undated batches, record
  confirmed use from a specific batch, correct a quantity/expiry date, and
  confirm a discard. Piece, kg and liter are separate units; no automatic
  conversion or automatic deductions are performed.
- Previously synced stock is cached per account/household. While offline,
  new writes queue with their original operation ID and are shown separately
  from confirmed stock. Opening from a cold offline start is subject to the
  existing app sign-in and household loading flow. A rejected change can be
  removed from the queue without changing confirmed stock; uncertain writes
  remain queued for retry. Add batches to existing confirmed items.

Purchase links, prices, offers, and expiry notifications are later work.
No device permissions, live migrations or release changes are in this slice.

## Price history foundation

Price history accepts only explicitly matched product and package details for
an already confirmed receipt line with its own paid total. It does not infer
a price from the basket total, an estimate, or an offer. Currency and quantity
dimensions stay separate. Gram/kilogram and milliliter/liter packages normalize
to the same basis. A replay cannot duplicate a receipt line, and an audited
receipt date/store correction does not alter the recorded amount. A normalized
rate is not a current store price. Existing lines are not automatically backfilled.

## Manually saved offers

Market has a shared household offer list, with a separately viewable expired
archive. Members enter the price and may also record an original price, start/end
dates, notes and a source URL. Savings are a calculation from those entered
prices, not a claim about the current retailer price. URLs are plain selectable
text and are never fetched, opened automatically, or verified. A member can
choose an active shopping list to add an offer's name and store, without copying
its price to the item's paid or estimated amount.

Offline additions use the existing durable queue. The offer list itself requires
an online read. Images, external feeds, cross-product price comparisons, and
expiry push notifications are not included in this slice.

## Historical price comparison

Price History summarizes the same latest (up to 50) confirmed receipt lines
shown on screen. It reports the latest, lowest, highest and arithmetic mean of
those displayed unit rates. Currency, product and unit filters apply to the
whole comparison; the mean weights each receipt line equally and rounds once
to the nearest minor unit after averaging those displayed rates. A cheapest
recorded store is named only if all lowest-rate lines have the same known store.
Neither the sample nor the store result is a live-price claim.

The price trend uses the same comparable receipt sample. Each dot is one
observed unit price on its purchase date; the chart does not interpolate
between purchases. Same-day-only records remain visible in the detail list
without implying a trend over time. The exact values remain in the list.

Saved offers can be compared with the most recent comparable paid receipt
line. The viewer explicitly selects the matching household product and enters
the total quantity covered by the saved offer price. The comparison normalizes
count, mass or volume and queries the same currency and dimension; it does not
infer a match from a name or fetch or verify the offer. The offer and historical
purchase are separately labeled with dated receipt context. The comparison
never changes the offer, receipt, stock or shopping list.

## Receipt to inventory

A member can explicitly add a confirmed receipt line to an existing inventory
item. They type the actual quantity in that item's unit and may choose an expiry
calendar date. The receipt quantity is a reference, not a suggested stock value.
One line can create one batch, even across members or devices. The stable retry
ID is kept in the inventory outbox, and the operation writes stock and a movement
record atomically without changing the receipt, recorded prices or expenses.

## Low-stock level and movement history

The optional low-stock level is shared per item and uses that item's unit. An
item with a positive available balance at or below its level shows Running low;
zero available stock shows Out of stock. Expired batches do not count toward
available stock. Leaving the level blank disables the low-stock indicator for
that item. This does not send a push notification.

Movement history lists the latest 50 confirmed adds, uses, discards and
corrections for the selected item, newest first. It shows the signed change,
time, any recorded reason and changes to expiry. Loading requires a connection;
a failed load is not shown as an empty history.

## Stock location and notes

Items can be grouped by refrigerator, freezer, kitchen, pantry, bathroom,
cleaning supplies or a household-entered location name. Unassigned items stay
visible in their own group. Location and the optional item note sync through
the existing household inventory feed. Changing them does not move quantities
between batches or change expiry dates, receipts, or recorded expenses.

## Price capture at receipt confirmation

For a receipt line with an explicitly entered quantity and paid line total,
choose a matching household catalog product, the size of one package and its
unit while entering the receipt. Confirming the purchase then saves the price
record in the same transaction. Lines without a confirmed match remain valid
receipt lines but do not create history. A retry cannot create a duplicate.
Existing receipts retain the explicit price-link action; there is no historical
backfill or price inference from estimates, basket totals or shopping-list items.

## Restocking from inventory

For an out-of-stock or low-stock item, a member can select an active list in
that household and add it as a new shopping item. It uses the shopping list's
normal editable starting quantity; it does not copy stock levels, package
sizes, purchase prices, or estimates. The inventory ledger is unchanged.
