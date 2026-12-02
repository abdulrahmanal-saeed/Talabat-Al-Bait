import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/core/database/app_database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('outbox enqueue is idempotent per opId and counted', () async {
    await db.enqueue(
      opId: 'a',
      entity: 'shopping_item',
      action: 'insert',
      payload: '{}',
    );
    await db.enqueue(
      opId: 'a',
      entity: 'shopping_item',
      action: 'insert',
      payload: '{}',
    );
    await db.enqueue(
      opId: 'b',
      entity: 'shopping_item',
      action: 'insert',
      payload: '{}',
    );
    expect(await db.watchPendingCount().first, 2);
  });

  test('database refuses a different scope', () async {
    await db.bindScope('user1_house1');
    await db.bindScope('user1_house1');
    expect(() => db.bindScope('user2_house1'), throwsStateError);
  });
}
