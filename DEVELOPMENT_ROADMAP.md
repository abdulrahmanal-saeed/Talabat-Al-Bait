# Roadmap and Acceptance Criteria
Each phase ends with tests actually run and recorded, IMPLEMENTATION_STATUS.md updated, a PR, owner review.
- **P1 Foundation** (this PR): project, deps, structure, l10n/RTL, theme, router + 5 tabs, Drift, env, errors, logging, sync foundation, tests, CI, debug APK. AC: builds, installs and launches, ar/en + RTL, tabs, themes, Drift opens, analyze and tests pass, CI green, no secrets.
- **P2 Auth and Household**: auth, profile, household, invitations (hashed codes, expiry, revoke, rate limit), roles, RLS + composite FKs, realtime hint channel, FCM token registration, notification queue. AC: two accounts join one household on two devices; a third user is denied on every table (pgTAP); push works foreground/background/closed.
- **P3 Shopping**: products, lists, name-only quick add, suggestions, recurring (once-only per date), Shopping Mode, sessions, offline outbox. AC: live add across devices; offline add syncs exactly once; concurrent edits never silently lose data.
- **P4 Food**: ideas (name only), original starter recipes, votes, favorites, planner. AC: weekly plan makes a deduplicated list.
- **P5 Money**: receipts, OCR spike, expenses, budgets, alerts, reconciliation, refunds. AC: receipt + session + expense = one spend in either order; concurrent and repeated finalize tests; unconfirmed OCR writes nothing.
- **P6 Inventory and prices**: batches, ledger, expiry, simple stock mode, price history, offers. AC: no silent quantity overwrite; unit conversion tests; historical vs live price labeled.
- **P7 Tasks**: title-only add, assignments, recurrence, reminders. AC: one occurrence per period; no rankings.
- **P8 Reports and backup**: monthly reports, exports, versioned export/restore without duplicates, WhatsApp share. AC: figures traceable to records.
- **P9 QA and release**: full journey on two devices, security review, signed APK, GitHub Release, Obtainium update detected.
