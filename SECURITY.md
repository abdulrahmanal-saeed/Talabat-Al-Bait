# Security
Assets: household and financial data, receipt images, sessions, push tokens. Public repo: no secrets, real data or receipts in Git.
Controls: RLS default-deny on every private table plus composite household FKs; role matrix; invitations hashed, expiring, revocable, rate limited, joined only via RPC; SECURITY DEFINER functions with `search_path=''`, explicit auth checks and revoked PUBLIC execute; system tables (ledgers, queues, audit, scheduled jobs) not client-writable; private storage buckets with signed URLs; only Supabase URL and anon key in the client; service-role key, FCM service account and keystore only in Supabase/GitHub secrets; Firebase config injected by CI, kept out of Git; redacting logger, no PII in logs; Dependabot and secret scanning in CI; no ads or trackers; account deletion with ownership transfer.
Details: docs/PHASE0_AMENDMENTS.md.

## Repository visibility

- 2026-12-02: the owner decided to keep this repository public (his words:
  "سيبه زي ما هو عادي"), superseding the earlier Phase 0 preference for a
  private repo. Rationale he gave: nothing sensitive is stored here.
- To switch to private: GitHub -> repo Settings -> General -> Danger Zone ->
  Change repository visibility -> Private. If that ever happens, Obtainium
  needs a read-only token on the phone (docs/RELEASES.md) and release asset
  downloads require a GitHub login.
- Rules that hold either way: no secrets, keystores, tokens,
  `google-services.json`, `.env`, or household/user data in the repo or its
  history. `.gitignore` covers `key.properties`, `*.keystore`, `*.jks`;
  gitleaks scans every PR in CI; enable GitHub secret scanning, Dependabot
  and branch protection per DEPLOYMENT.md.
