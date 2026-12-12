# Notifications
Domain event -> `notifications` row (history) + `notification_queue` row -> worker (SKIP LOCKED, backoff, dead-letter) -> membership + preference + quiet-hours checks -> FCM -> deep link via GoRouter. Details and platform limits: PHASE0_AMENDMENTS.md section 4. WhatsApp: share sheet only; future official Business API behind an interface; no unofficial automation.

The worker's recovery workflow calls the recurring shopping scheduler. The
[verified live run](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46924541112)
reported zero due occurrences. Phase 3 acceptance calls for a controlled
due occurrence while both phones have closed the app normally. Android
force-stop prevents FCM until the app reopens, and Samsung battery settings
can delay delivery.
