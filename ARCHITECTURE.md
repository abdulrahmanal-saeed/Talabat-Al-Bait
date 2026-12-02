# Architecture
Flutter feature-first Clean Architecture: `lib/features/<f>/{presentation,domain,data}`, shared code in `lib/core` and `lib/shared`, app wiring in `lib/app`. Domain is pure Dart. UI reads only from Drift via repositories; writes go to Drift plus the outbox in one transaction.
Backend: Supabase Postgres with RLS; money and inventory changes through transactional SQL functions with idempotency keys; pg_cron + persistent job tables for scheduling; Edge Function sends FCM.
Phase 1 foundation (implemented): Riverpod 3 providers, GoRouter with StatefulShellRoute (5 tabs), gen_l10n (ar default, en), Material 3 theme (light/dark/system), Cairo font bundled, Drift DB with Outbox/SyncCursors/LocalScope and per-scope database files, Money class, redacting logger, typed failures, env via --dart-define.
Flutter 3.50 note: Material widgets now come from `package:material_ui` (the `flutter/material.dart` import is deprecated).
Not decided yet: OCR engine (Phase 5 spike with real UAE receipts, Arabic support must be verified, not assumed), barcode and voice packages (Phase 3, verify).
See docs/PHASE0_AMENDMENTS.md for required financial, security, sync, notification, inventory, backup designs.
