# Testing
A test counts as passing only when run. Layers: unit (money, units, recurrence), widget (RTL, l10n, states), Drift/sync (outbox, idempotency), pgTAP (RLS, cross-household, privilege escalation, scheduler once-only, concurrent finalize), integration on two emulators, end-to-end 22-step journey (Phase 9). CI: format, analyze, test, debug APK, secret scan.
Phase 1 executed locally: 15 tests (money, logger, digits, Drift outbox/scope, app: RTL, tabs, language, theme, quick-add disabled).
