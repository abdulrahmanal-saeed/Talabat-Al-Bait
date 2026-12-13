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

## Optional schedule

A task can have a due date and an optional time in the household timezone.
A date alone is not treated as midnight. Times are displayed as wall-clock
values, not converted to the device's timezone. Scheduled open tasks can be
filtered and are ordered by due date and time. No push or reminder is scheduled
by setting a date. Title-only capture remains unchanged.

## Completion history

A task's actions menu opens its latest 50 confirmed completion and reopening
changes, newest first. This is an online household-only read. It shows each
change in the viewing device's local time and the current roster name when
known. Missing names are shown as unavailable, and a failed history read is
not shown as an empty history. No scores or rankings are calculated.

## Optional recurrence

A task with a due date can repeat daily, weekly, monthly, or every 1 to 365
calendar days. Confirmed completion creates one next occurrence, calculated
from the prior due date, with the same optional wall-clock time and current
assignees. It does not skip missed periods automatically. Monthly recurrence
uses the original day of month where possible, otherwise the final day of the
shorter month. Reopening and completing again does not duplicate a successor.
Changing or clearing recurrence on one occurrence does not rewrite an already
created successor. Reopening an occurrence does not remove its successor. A
next due date outside the supported range is skipped. No reminders or pushes
are sent by this slice.
