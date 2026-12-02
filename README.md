# Talabat Al Beit | طلبات البيت

Private collaborative household app (groceries, meals, inventory, receipts, budget, price history, tasks, reports) for a couple, extensible to more members.

Stack: Flutter, Supabase (Postgres, Auth, Realtime, Storage), FCM, Drift, Riverpod, GoRouter. Android first. Arabic default (RTL), English secondary, AED, Asia/Dubai.

Phase 2 (accounts, households and notifications) passed two-device acceptance. Phase 3 (shared shopping) is merged and awaiting acceptance on both Galaxy A16 phones. The latest public release is v1.1.1. See [implementation status](IMPLEMENTATION_STATUS.md) and the [Phase 3 checklist](docs/PHASE3_ACCEPTANCE.md).
License: All Rights Reserved (see LICENSE). The repo is public by owner choice: never commit secrets or real household data.

## Develop
```
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter analyze && flutter test
flutter build apk --debug
```
Backend values are optional in Phase 1: `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
