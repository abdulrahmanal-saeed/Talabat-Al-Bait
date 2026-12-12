# Phase 2 acceptance test - two Samsung Galaxy A16 devices

Prerequisites: v1.1.1 APK from
https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/releases/tag/v1.1.1
(v1.1.1 replaces v1.1.0: startup architecture rework - first frame renders
before any backend/plugin init, Supabase init has a timeout with a visible
error/retry screen, FCM init runs after the first frame, so the v1.1.0
post-splash hang cannot recur. If the server is unreachable the app shows
the exact failing stage on screen - screenshot that instead of logcat.)
(verify SHA-256 c20e0304994280ec0fc22541982e8629bfff13ba8288b4dac78e32cfd8e1baf6
after download), two test email addresses, the Supabase SQL editor open.

## A. Install and accounts

1. Install the APK on both devices (allow install from this source).
2. Device 1: sign up with email A, any display name. You should land on the
   household creation screen.
3. Device 1: create the household (e.g. name "بيتنا", currency AED,
   timezone Asia/Dubai). The home screen opens.
4. Device 1: Household > Invite. An 8-character code shows ONCE - write it
   down (only its sha256 is stored).
5. Device 2: sign up with email B, then "Join with code" and enter the
   code. Device 2 lands on the same household.
6. Both devices: open Household > Members. Both devices list both members;
   device 1 shows owner, device 2 shows member.
7. SQL editor - expect exactly 2 rows:
   `select user_id, platform from public.device_tokens;`
   (Both devices registered their FCM token on sign-in.)

## B. Notifications end-to-end (pg_net trigger + FCM + queue)

8. Both devices: accept the notification permission prompt if shown
   (Android 13+).
9. SQL editor - enqueue one test notification per member:

   ```sql
   select public.enqueue_notification(
     m.household_id, m.user_id, 'test',
     'اختبار الإشعارات', 'Notification test', '{}'::jsonb,
     'acceptance-' || m.user_id::text)
   from public.household_members m;
   ```

10. Expected within seconds (the pg_net trigger wakes the Edge Function):
    both devices receive the push notification, and the in-app
    notifications list shows it on both. (If the trigger path ever fails,
    the 5-minute GitHub cron is the recovery - a late arrival within
    5-10 min still proves the recovery path.)
11. SQL editor - expect status 'sent' for the 2 new jobs:
    `select status, attempts, last_error from public.notification_queue
     order by created_at desc limit 5;`
12. Device 1: tap the notification in the in-app list -> it marks as read.

## C. Security spot checks

13. Device 2 (member): Household > Invite must NOT be offered/forbidden
    (member role cannot invite). Device 2 cannot remove the owner.
14. Device 2: sign out. Household data must be gone from the device.
    Sign back in: the household returns (server truth), local data is
    scoped per account.
15. SQL editor: `select count(*) from public.household_invitations where
    accepted_at is not null;` = 1, and the code text is nowhere stored.

## Pass criteria

All steps 1-12 behave as described; steps 13-15 show the security rules
holding. Any failure: note the step, what happened instead, and the output
of the step-11 query, and send it back - do not retry-destructively; the
queue rows and invitation attempts are the evidence.
