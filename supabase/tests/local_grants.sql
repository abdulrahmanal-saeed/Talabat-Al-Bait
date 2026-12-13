-- Post-migration grants for the local/CI stack: Supabase's default
-- privileges, mirrored. Applied AFTER the migrations so tables they create
-- are covered. The revokes mirror what the migrations themselves do on a
-- real project (they run before these grants locally).
alter role service_role bypassrls;

grant usage on schema public to anon, authenticated, service_role;
grant usage on schema auth to anon, authenticated, service_role;
grant usage on schema extensions to anon, authenticated, service_role;
grant execute on all functions in schema extensions to anon, authenticated, service_role;
grant select, insert, update, delete on all tables in schema public to anon, authenticated, service_role;
grant usage on all sequences in schema public to anon, authenticated, service_role;

-- worker_config is service-only (migration 20261202110000).
revoke all on public.worker_config from public, anon, authenticated;
-- Notification read state moves through the household-scoped RPC.
revoke insert,update,delete on public.notifications from anon, authenticated;

-- The Phase 3 item operation ledger is server-only.
revoke all on public.market_item_operations from public, anon, authenticated;

-- Food clients read only their household's change feed and write through RPC.
revoke all on public.food_entries, public.food_preferences, public.food_meals,
  public.food_changes, public.food_operations from public, anon, authenticated;
grant select on public.food_changes to authenticated;

-- Finance clients write through checked RPCs and read the scoped event feed.
revoke all on public.receipts, public.receipt_items, public.expenses,
  public.expense_adjustments, public.budgets, public.finance_operations,
  public.finance_changes, public.receipt_metadata_corrections from public, anon, authenticated;
grant select on public.finance_changes to authenticated;

-- Inventory clients write through checked RPCs and read the scoped event feed.
revoke all on public.inventory_items, public.inventory_batches,
  public.inventory_transactions, public.inventory_operations, public.inventory_changes from public, anon, authenticated;
grant select on public.inventory_changes to authenticated;

-- Price observations are accessible through checked RPCs only.
revoke all on public.product_price_history from public, anon, authenticated;

-- Manual offers are accessible through checked RPCs only.
revoke all on public.household_offers from public, anon, authenticated;

revoke all on public.inventory_receipt_imports from public, anon, authenticated;

-- Task state and operation records are private; clients only read the checked feed.
revoke all on public.household_tasks, public.household_task_operations from public, anon, authenticated;

-- Backup signing material is database-only.
revoke all on public.task_backup_signing_key from public, anon, authenticated, service_role;

-- Shopping restore is guarded by internal non-client-writeable records.
revoke all on public.shopping_recovery_marks, public.shopping_restore_inserts
  from public, anon, authenticated, service_role;

revoke all on public.shopping_recurring_recovery from public,anon,authenticated,service_role;

revoke all on public.meal_estimate_snapshots from public, anon, authenticated;

revoke insert,update,delete on public.notification_preferences from public,anon,authenticated;
