# Notifications
Domain event -> `notifications` row (history) + `notification_queue` row -> worker (SKIP LOCKED, backoff, dead-letter) -> membership + preference + quiet-hours checks -> FCM -> deep link via GoRouter. Details and platform limits: PHASE0_AMENDMENTS.md section 4. WhatsApp: share sheet only; future official Business API behind an interface; no unofficial automation.
