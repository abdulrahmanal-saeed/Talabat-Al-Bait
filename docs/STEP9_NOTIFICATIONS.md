# Step 9: Household notifications

The inbox is scoped to the signed-in household member. Each event is recorded
once per recipient, can be marked read alone or with the whole inbox, and is
kept even if push is grouped, deferred or unavailable. Push uses generic
lock-screen text and an opaque inbox identifier. The app verifies the row in
its current household and recipient context before opening an allowed section.

| Event | When it is recorded |
| --- | --- |
| New shopping item | Normal additions. Routine additions and meaningful item edits can share a five-minute push group. |
| Urgent shopping request | An urgent pending item is added or an edit makes it urgent. Bypasses grouping, not mutes or quiet hours. |
| Shopping item updated | A confirmed app item edit changes a meaningful field; reorder-only changes and no-ops do not alert. List deletion, archive and rename are not separate categories. |
| Shopping trip completed | An unfinished trip closes. A checkout that closes a trip does not send another receipt or expense notice. |
| Food | New idea, newly cast vote, confirmed meal-plan addition, and a reminder the household-local day before an uncooked planned meal. |
| Finance | New receipt or new standalone expense; existing budget thresholds. No notification for routine amount corrections. |
| Recurring shopping | Existing scheduled rule reminder, with its own retry guard. |
| Tasks | New assignment only to the newly assigned member. Approaching and newly overdue deadlines go to assignees, or household members if unassigned. Timed tasks use a 24-hour approach window; date-only tasks use the local due day. Overdue alert remains eligible for 24 hours after deadline. No historical overdue replay from restore. |
| Low stock | Up to one household summary per week starting at 9 a.m. local on an eligible day. Uses configured thresholds and excludes expired and depleted stock. Zero usable stock also qualifies when a threshold is set. |
| Expiry | At most one pantry and one saved-offer summary per local day from 9 a.m., based on records expiring that day. Saved offers are household records, not live retailer claims. |
| Monthly report | One prior-month notice during the first seven days of the new month, from 9 a.m. local. Opens Budget, where the report is generated from live confirmed data and is not a frozen snapshot. |
| Household invitation accepted | The inviter receives a generic alert after a confirmed join, if still a member. Anonymous invitation codes are shared explicitly by the user, not broadcast over push. |

Human-triggered events do not notify their actor. Timed reminders describe
current state, not a replay of actions. Category mutes suppress new events;
quiet hours delay push without delaying the in-app inbox. Quiet hours and
reminder eligibility both use the household timezone. Queue and notification
IDs are deduplicated, and sensitive details are kept out of the push payload.

## Verification boundary

The production worker and migrations are not deployed by these changes. The
remaining live gate is the single signed two-phone pass in isolated staging:
confirm the right recipient, inbox and read state, foreground/background/cold
start, quiet hours, grouping, settings and sign-out behavior. The CI debug APK
is not that signed build and passing stub tests is not live FCM delivery.
The schedule does not yet include per-task snoozing or per-event lead-time
settings. Links open the relevant app section, not the individual source row.
