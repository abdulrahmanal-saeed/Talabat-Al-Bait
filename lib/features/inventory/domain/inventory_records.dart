typedef InventoryJson = Map<String, dynamic>;

class InventoryItem {
  const InventoryItem(
    this.id,
    this.name,
    this.unit, {
    this.lowStockThreshold,
    this.storagePlace,
    this.customPlace,
    this.stockNote,
  });
  factory InventoryItem.fromJson(InventoryJson json) => InventoryItem(
    json['id'] as String,
    json['name'] as String,
    json['unit'] as String,
    storagePlace: json['storage_place'] as String?,
    customPlace: json['custom_place'] as String?,
    stockNote: json['stock_note'] as String?,
    lowStockThreshold: json['low_stock_threshold'] != null
        ? parseThousandths(json['low_stock_threshold'].toString())
        : null,
  );
  final String id;
  final String name;
  final String unit;
  final int? lowStockThreshold;
  final String? storagePlace;
  final String? customPlace;
  final String? stockNote;
  (String?, String?) get location => (storagePlace, customPlace);
}

class InventoryMovement {
  const InventoryMovement(
    this.kind,
    this.delta,
    this.at,
    this.reason, {
    this.previousExpiry,
    this.resultingExpiry,
  });
  factory InventoryMovement.fromJson(InventoryJson json) {
    final raw = json['quantity_delta'] as String;
    final negative = raw.startsWith('-');
    final magnitude = parseThousandths(negative ? raw.substring(1) : raw);
    if (magnitude == null) {
      throw const FormatException('Invalid movement quantity');
    }
    return InventoryMovement(
      json['kind'] as String,
      negative ? -magnitude : magnitude,
      DateTime.parse(json['recorded_at'] as String).toLocal(),
      json['reason'] as String?,
      previousExpiry: json['previous_expiry'] as String?,
      resultingExpiry: json['resulting_expiry'] as String?,
    );
  }
  final String kind;
  final int delta;
  final DateTime at;
  final String? reason;
  final String? previousExpiry;
  final String? resultingExpiry;
}

class InventoryBatch {
  const InventoryBatch(
    this.id,
    this.item,
    this.quantity,
    this.expiry,
    this.revision,
  );
  factory InventoryBatch.fromJson(InventoryJson json) => InventoryBatch(
    json['id'] as String,
    json['item_id'] as String,
    parseThousandths(json['quantity'] as String)!,
    json['expires_on'] as String?,
    json['revision'] as int,
  );
  final String id;
  final String item;
  final int quantity;
  final String? expiry;
  final int revision;
}

class InventoryPending {
  const InventoryPending(this.id, this.action, this.parameters, this.rejection);
  final String id;
  final String action;
  final InventoryJson parameters;
  final String? rejection;
}

class InventorySnapshot {
  const InventorySnapshot(
    this.items,
    this.batches,
    this.pending, {
    this.initialSyncComplete = false,
  });
  final List<InventoryItem> items;
  final List<InventoryBatch> batches;
  final List<InventoryPending> pending;
  final bool initialSyncComplete;
}

int? parseThousandths(String input) {
  const ascii = '0123456789';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final text = input.trim().replaceAll('٫', '.').split('').map((character) {
    final a = arabic.indexOf(character);
    final p = persian.indexOf(character);
    return a >= 0
        ? ascii[a]
        : p >= 0
        ? ascii[p]
        : character;
  }).join();
  if (!RegExp(r'^[0-9]{1,9}(\.[0-9]{1,3})?$').hasMatch(text)) return null;
  final parts = text.split('.');
  return int.parse(parts[0]) * 1000 +
      (parts.length == 2 ? int.parse(parts[1].padRight(3, '0')) : 0);
}

String formatThousandths(int quantity) {
  final absolute = quantity.abs();
  final decimals = (absolute % 1000)
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '${quantity < 0 ? '-' : ''}${absolute ~/ 1000}${decimals.isEmpty ? '' : '.$decimals'}';
}

String inventoryDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
