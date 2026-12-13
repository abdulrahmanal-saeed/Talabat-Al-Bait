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
