/// The transport carries only a lookup hint. It cannot select a screen or
/// supply UI text. The server must verify this ID for the current recipient.
class NotificationHint {
  const NotificationHint(this.id, {required this.open});
  final String id;
  final bool open;

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );
  static NotificationHint? parse(
    Map<String, dynamic> data, {
    required bool open,
  }) {
    final id = data['notification_id'];
    return id is String && _uuid.hasMatch(id)
        ? NotificationHint(id, open: open)
        : null;
  }
}

/// Only server-confirmed event types may enter this allowlist.
String notificationDestination(String kind) => switch (kind) {
  'shopping_item_added' ||
  'shopping_item_updated' ||
  'shopping_urgent' => '/market',
  'recurring_reminder' => '/market/recurring',
  'meal_planned' => '/food',
  'budget_threshold' => '/budget',
  'idea_added' => '/food',
  'meal_voted' => '/food',
  'receipt_added' => '/budget',
  'expense_added' => '/budget',
  'task_assigned' => '/tasks',
  'trip_completed' => '/market',
  'meal_upcoming' => '/food',
  'task_due' => '/tasks',
  'task_overdue' => '/tasks',
  'stock_low' => '/inventory',
  'stock_expiring' => '/inventory',
  'offer_expiring' => '/market/offers',
  'month_report' => '/budget',
  'invitation_accepted' => '/household',
  _ => '/notifications',
};
