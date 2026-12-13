# Notifications
Domain event -> `notifications` row (history) + `notification_queue` row -> worker (SKIP LOCKED, backoff, dead-letter) -> membership + preference + quiet-hours checks -> FCM -> deep link via GoRouter. Details and platform limits: PHASE0_AMENDMENTS.md section 4. WhatsApp: share sheet only; future official Business API behind an interface; no unofficial automation.

The worker's recovery workflow calls the recurring shopping scheduler. The
[verified live run](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46924541112)
reported zero due occurrences. Phase 3 acceptance calls for a controlled
due occurrence while both phones have closed the app normally. Android
force-stop prevents FCM until the app reopens, and Samsung battery settings
can delay delivery.

## Step 9: In-app inbox

Connected household members can open Notifications from the app bar. It lists
only the active household's events for the signed-in recipient, newest first,
with a stable older-page cursor. Mark one or all as read and refresh the list
without changing the delivery queue. The unread badge refreshes with the
inbox. Rows show localized event types, not arbitrary push text or private
amounts. Account changes clear the displayed history. This slice does not yet
add push handling, tap routing, grouping, or new notification producers.

## Foreground and opened push

A push carries generic Arabic lock-screen text and an opaque inbox record ID.
The app resolves that ID for the signed-in recipient and active household; the
push itself is not authorization. Foreground delivery refreshes the badge and
inbox and offers an in-app link to Notifications. Opening a verified push from
background or cold launch attempts to mark it read and opens the matching app
section from a fixed allowlist. Unknown types fall back to Notifications; other
recipients, foreign households and invalid payloads are ignored. A verified
notice may open the section even if its specific object no longer exists. Live
Android delivery remains an isolated two-device acceptance check.
