# Architecture
Flutter feature-first Clean Architecture: `lib/features/<f>/{presentation,domain,data}`, shared code in `lib/core` and `lib/shared`, app wiring in `lib/app`. Domain is pure Dart. UI reads only from Drift via repositories; writes go to Drift plus the outbox in one transaction.
Supabase Postgres enforces household RLS. The deployed FCM worker wakes via
`pg_net` on queued jobs, and a scheduled GitHub Actions run provides
recovery and invokes the recurring shopping scheduler. The approved design
uses transactional SQL and idempotency keys for future money and inventory
changes.
Phase 1 foundation (implemented): Riverpod 3 providers, GoRouter with StatefulShellRoute (5 tabs), gen_l10n (ar default, en), Material 3 theme (light/dark/system), Cairo font bundled, Drift DB with Outbox/SyncCursors/LocalScope and per-scope database files, Money class, redacting logger, typed failures, env via --dart-define.
Flutter 3.50 note: Material widgets now come from `package:material_ui` (the `flutter/material.dart` import is deprecated).
Phase 5 will evaluate OCR against representative UAE receipts, including
Arabic text. Barcode scanning and voice input are deferred.
See docs/PHASE0_AMENDMENTS.md for required financial, security, sync, notification, inventory, backup designs.
