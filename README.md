# Talabat Al Beit | طلبات البيت

Private collaborative household app (groceries, meals, inventory, receipts, budget, price history, tasks, reports) for a couple, extensible to more members.

Stack: Flutter, Supabase (Postgres, Auth, Realtime, Storage), FCM, Drift, Riverpod, GoRouter. Android first. Arabic default (RTL), English secondary, AED, Asia/Dubai.

Status: Phase 2 merged (auth + household + notifications); Phase 3 (products and shopping) in progress. See IMPLEMENTATION_STATUS.md and AI_BRIDGE/.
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
