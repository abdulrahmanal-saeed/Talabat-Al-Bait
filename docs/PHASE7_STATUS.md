# Phase 7: Shared household tasks

A household member can create a task with only a title, mark it complete, or
reopen it. Completion and reopening use the revision the member saw. A stale
change is rejected rather than overwriting newer state. The member and time
are recorded server-side for each confirmed transition.

Task changes queue in the scoped database and keep one operation ID through
reconnect and retries. Pending drafts are separate from confirmed tasks. A
rejected draft can be dismissed; an unconfirmed network attempt is kept for
retry. The tasks screen shows the last synced state rather than claiming it
reflects the second device before sync.

This slice does not include assignment, descriptions, due dates, recurrence,
reminders, task templates or a calendar. No notifications are sent. Device
acceptance remains a separate final check on isolated staging.

## Optional details and assignment

After creating the task, use Edit task to add or clear its description, notes,
category, priority or assigned household members. The title-only add dialog is
unchanged. Assignment starts empty; members must be selected explicitly. The
server validates current household membership and rejects a stale edit. The
same scoped local queue handles offline edits and retries.

Due dates, recurrence, reminders and notifications are not part of this slice.
