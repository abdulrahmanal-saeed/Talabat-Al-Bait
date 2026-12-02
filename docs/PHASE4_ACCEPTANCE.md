# Phase 4 acceptance

The owner reported that both Galaxy A16 phones updated to v1.2.0 in place,
kept their accounts and household, and shared the test shopping list.
The owner then directed work to begin on Phase 4. The Phase 3 audit and
public-release approvals are still tracked separately.

The owner later confirmed both v1.3.0 installations, idea sync, voting,
per-account favorites, filtered random selection and independent field
edits. He directed the start of Phase 5. The remaining checklist cases
stay open.

## Candidate

- Phase 4 version `1.3.0+6` upgrades the prior acceptance APK in place.
  Use the verified [permanently signed CI artifact](https://github.com/abdulrahmanal-saeed/Talabat-Al-Bait/actions/runs/46954034449/artifacts/15646242166).
- The forward migration is
  [20261203130000_phase4_food.sql](../supabase/migrations/20261203130000_phase4_food.sql).
  It committed on the existing production Supabase project after owner
  approval. A separate catalog query verified RLS, the read-only household
  feed, the command RPC permissions and the Realtime publication.
- The primary flow uses Food ideas, recipes, a Monday–Sunday planner,
  and the existing Market. A copied week skips meals already scheduled for
  the same calendar day and slot. Ingredient amounts are stored as integer
  hundredths and convert within mass, volume or count. Spelling variants
  and translations need catalog aliases in a future phase.

## Test on both phones

1. Update both in place. Open Food in Arabic RTL on one and English LTR on
   the other. Confirm both signed-in accounts still see the same household.
2. Add an idea using just its name. Confirm it appears on both devices.
   Vote on the other phone, favorite it, filter results and try the random
   picker. Edit separate fields from both devices and check that both persist.
3. Save a recipe from the starters, then create a custom recipe. Confirm
   ingredients, units, servings and instructions on both phones.
4. Put two recipes in one week using different meal slots. Use 250 g of rice
   in one and 0.5 kg of rice in the other. Generate a Market list and confirm
   one rice row at 750 g. Check that the list and its items appear on the
   second device. Test separate mass and volume rows for a shared name.
5. Enable airplane mode after opening Food. Create an idea, schedule a meal,
   and confirm local state. Restart with connectivity off, check the account
   scope and startup path, reconnect and confirm both records appear once.
6. Mark a meal cooked and verify meal history on both devices. Reuse the
   week, then repeat and confirm the target week has no duplicate meals.
7. With allowed notification preferences, confirm the other household member
   sees the plan update in history and receives the push. Check a muted type.
8. Record the result on each device. The owner approves acceptance and any
   merge or public release separately.

## Synchronization

Food changes are paged by a server-assigned sequence ID. Food writes take a
household transaction lock before allocating IDs so a later committed event
cannot overtake a smaller uncommitted event from the same household. The
local cursor advances with the Drift page transaction. Realtime wakes
the same catch-up path used on resume, reconnect and periodic polling.
An immutable outbox operation ID survives restart and replay.
