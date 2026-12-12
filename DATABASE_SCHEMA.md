# Database Schema (design, implemented from Phase 2)

The merged Phase 3 migration defines `products`, `shopping_lists`,
`shopping_items`, `recurring_rules`, `recurring_runs`, `shopping_sessions`
and the private `market_item_operations` ledger. The diagram below describes
the longer-term design.
UUID PKs, `household_id` on every private table with `UNIQUE (household_id, id)` and composite FKs `(household_id, parent_id)`; UTC timestamps; soft delete where noted; NUMERIC(14,2) + currency for money; NUMERIC(14,3) quantities; `client_op_id` idempotency keys.
Groups: identity (profiles, households, household_members, household_invitations, user_preferences, device_tokens); catalog (products, product_aliases, product_categories, measurement_units, stores, store_branches); shopping (shopping_lists, shopping_list_items, recurring_shopping_items, recurring_shopping_occurrences, shopping_sessions, shopping_session_items); food (recipes, recipe_ingredients, recipe_categories, recipe_votes, recipe_favorites, meal_plans, meal_plan_entries, meal_history); inventory (inventory_locations, inventory_items, inventory_batches, inventory_transactions); money (receipts, receipt_items, expenses, expense_adjustments, expense_categories, budgets, budget_categories, product_price_history, offers); tasks (household_tasks, task_assignments, recurring_task_rules, task_occurrences); system (notifications, notification_queue, notification_preferences, activity_logs, monthly_reports, scheduled_jobs, changes).
```mermaid
erDiagram
  households ||--o{ household_members : has
  profiles ||--o{ household_members : joins
  households ||--o{ shopping_lists : owns
  shopping_lists ||--o{ shopping_list_items : contains
  shopping_sessions ||--o{ shopping_session_items : contains
  shopping_sessions }o--o| expenses : reconciles
  receipts }o--o| expenses : reconciles
  receipts ||--o{ receipt_items : has
  expenses ||--o{ expense_adjustments : corrected_by
  products ||--o{ product_price_history : tracks
  recipes ||--o{ recipe_ingredients : needs
  recipes ||--o{ meal_plan_entries : planned
  inventory_items ||--o{ inventory_batches : has
  inventory_items ||--o{ inventory_transactions : ledger
  households ||--o{ household_tasks : owns
  household_tasks ||--o{ task_occurrences : generates
  households ||--o{ notification_queue : queues
  households ||--o{ activity_logs : audits
```
Amendments (canonical expense, adjustments, security functions, sync change log): docs/PHASE0_AMENDMENTS.md.
