import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/core/notifications/notification_hint.dart';

void main() {
  test('accepts only a well-formed opaque inbox ID', () {
    const id = '92000000-0000-4000-8000-000000000011';
    expect(
      NotificationHint.parse({
        'notification_id': id,
        'route': '/evil',
      }, open: true)?.id,
      id,
    );
    expect(NotificationHint.parse({'id': id}, open: true), isNull);
    expect(
      NotificationHint.parse({
        'notification_id': 'https://example.com',
      }, open: true),
      isNull,
    );
    expect(
      NotificationHint.parse({'notification_id': id}, open: false)?.open,
      false,
    );
  });
  test('routes only known server-confirmed event types', () {
    expect(notificationDestination('shopping_item_added'), '/market');
    expect(notificationDestination('shopping_urgent'), '/market');
    expect(notificationDestination('shopping_item_updated'), '/market');
    expect(notificationDestination('meal_planned'), '/food');
    expect(notificationDestination('budget_threshold'), '/budget');
    expect(notificationDestination('recurring_reminder'), '/market/recurring');
    expect(notificationDestination('idea_added'), '/food');
    expect(notificationDestination('meal_voted'), '/food');
    expect(notificationDestination('receipt_added'), '/budget');
    expect(notificationDestination('expense_added'), '/budget');
    expect(notificationDestination('task_assigned'), '/tasks');
    expect(notificationDestination('trip_completed'), '/market');
    expect(notificationDestination('meal_upcoming'), '/food');
    expect(notificationDestination('task_due'), '/tasks');
    expect(notificationDestination('task_overdue'), '/tasks');
    expect(notificationDestination('stock_low'), '/inventory');
    expect(notificationDestination('stock_expiring'), '/inventory');
    expect(notificationDestination('offer_expiring'), '/market/offers');
    expect(notificationDestination('month_report'), '/budget');
    expect(notificationDestination('invitation_accepted'), '/household');
    expect(notificationDestination('/settings'), '/notifications');
  });
}
