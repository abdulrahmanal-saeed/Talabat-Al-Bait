// Immutable models for the Market feature (Phase 3). Field names mirror
// the server schema; JSON mapping lives in the data implementations.

class Product {
  const Product({
    required this.id,
    required this.householdId,
    required this.name,
    this.category,
    this.defaultUnit,
    this.brand,
    this.store,
    this.estimatedPrice,
    this.lastPrice,
    this.barcode,
    this.imageUrl,
    this.timesPurchased = 0,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String householdId;
  final String name;
  final String? category;
  final String? defaultUnit;
  final String? brand;
  final String? store;
  final double? estimatedPrice;
  final double? lastPrice;
  final String? barcode;
  final String? imageUrl;
  final int timesPurchased;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class ShoppingList {
  const ShoppingList({
    required this.id,
    required this.householdId,
    required this.name,
    this.isArchived = false,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String householdId;
  final String name;
  final bool isArchived;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
}

enum ShoppingPriority { normal, urgent }

enum ShoppingItemStatus { pending, purchased }

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.householdId,
    required this.listId,
    this.productId,
    this.recurringRuleId,
    required this.name,
    this.category,
    this.quantity = 1,
    this.unit,
    this.brand,
    this.store,
    this.estimatedPrice,
    this.actualPrice,
    this.notes,
    this.priority = ShoppingPriority.normal,
    this.status = ShoppingItemStatus.pending,
    this.sortOrder = 0,
    required this.requestedBy,
    this.purchasedBy,
    this.purchasedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String householdId;
  final String listId;
  final String? productId;
  final String? recurringRuleId;
  final String name;
  final String? category;
  final double quantity;
  final String? unit;
  final String? brand;
  final String? store;
  final double? estimatedPrice;
  final double? actualPrice;
  final String? notes;
  final ShoppingPriority priority;
  final ShoppingItemStatus status;
  final int sortOrder;
  final String requestedBy;
  final String? purchasedBy;
  final DateTime? purchasedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  ShoppingItem copyWith({
    String? name,
    String? category,
    double? quantity,
    String? unit,
    String? brand,
    String? store,
    double? estimatedPrice,
    double? actualPrice,
    String? notes,
    ShoppingPriority? priority,
    ShoppingItemStatus? status,
    String? purchasedBy,
    DateTime? purchasedAt,
    DateTime? updatedAt,
    bool clearActualPrice = false,
    bool clearNotes = false,
    bool clearPurchase = false,
    bool clearUnit = false,
  }) {
    return ShoppingItem(
      id: id,
      householdId: householdId,
      listId: listId,
      productId: productId,
      recurringRuleId: recurringRuleId,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: clearUnit ? null : (unit ?? this.unit),
      brand: brand ?? this.brand,
      store: store ?? this.store,
      estimatedPrice: estimatedPrice ?? this.estimatedPrice,
      actualPrice: clearActualPrice ? null : (actualPrice ?? this.actualPrice),
      notes: clearNotes ? null : (notes ?? this.notes),
      priority: priority ?? this.priority,
      status: status ?? this.status,
      sortOrder: sortOrder,
      requestedBy: requestedBy,
      purchasedBy: clearPurchase ? null : (purchasedBy ?? this.purchasedBy),
      purchasedAt: clearPurchase ? null : (purchasedAt ?? this.purchasedAt),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

enum RecurringFrequency {
  daily,
  interval,
  weekly,
  weekdays,
  monthly,
  specificDates,
}

class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.householdId,
    this.productId,
    required this.name,
    this.category,
    this.quantity = 1,
    this.unit,
    this.brand,
    this.store,
    this.estimatedCost,
    required this.frequency,
    this.intervalDays,
    this.weekdays,
    this.specificDates,
    this.nextRunAt,
    this.autoAdd = false,
    this.paused = false,
    this.active = true,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String householdId;
  final String? productId;
  final String name;
  final String? category;
  final double quantity;
  final String? unit;
  final String? brand;
  final String? store;
  final double? estimatedCost;
  final RecurringFrequency frequency;
  final int? intervalDays;
  final List<int>? weekdays;
  final List<DateTime>? specificDates;
  final DateTime? nextRunAt;
  final bool autoAdd;
  final bool paused;
  final bool active;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
}

enum ShoppingSessionStatus { active, paused, completed }

class ShoppingSession {
  const ShoppingSession({
    required this.id,
    required this.householdId,
    this.listId,
    this.store,
    this.tripBudget,
    this.status = ShoppingSessionStatus.active,
    this.actualTotal = 0,
    this.receiptId,
    required this.startedBy,
    required this.startedAt,
    this.endedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String householdId;
  final String? listId;
  final String? store;
  final double? tripBudget;
  final ShoppingSessionStatus status;
  final double actualTotal;
  final String? receiptId;
  final String startedBy;
  final DateTime startedAt;
  final DateTime? endedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
}
