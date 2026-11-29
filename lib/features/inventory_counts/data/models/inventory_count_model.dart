double? _number(Object? value) => (value as num?)?.toDouble();

DateTime? _date(Object? value) {
  return value == null ? null : DateTime.parse(value as String);
}

enum InventoryCountStatus {
  inProgress,
  completed,
  cancelled,
  unknown;

  static InventoryCountStatus fromValue(int value) {
    return switch (value) {
      1 => inProgress,
      2 => completed,
      3 => cancelled,
      _ => unknown,
    };
  }
}

class InventoryCountModel {
  const InventoryCountModel({
    required this.id,
    required this.status,
    required this.startedAt,
    this.completedAt,
    this.startedByName,
    this.closedByName,
  });

  factory InventoryCountModel.fromJson(Map<String, dynamic> json) {
    return InventoryCountModel(
      id: json['id'] as String,
      status: InventoryCountStatus.fromValue(json['status'] as int),
      startedAt: DateTime.parse(json['startedAt'] as String),
      completedAt: _date(json['completedAt']),
      startedByName: json['startedByName'] as String?,
      closedByName: json['closedByName'] as String?,
    );
  }

  final String id;
  final InventoryCountStatus status;
  final DateTime startedAt;
  final DateTime? completedAt;
  final String? startedByName;
  final String? closedByName;
}

class InventoryCountItemModel {
  const InventoryCountItemModel({
    required this.productId,
    required this.productName,
    required this.countedQuantity,
    this.productVariantId,
    this.variantName,
    this.expectedQuantity,
    this.unitCost,
    this.lastCountedByName,
    this.lossReason,
    this.inRecount = false,
    this.firstRoundQuantity,
  });

  factory InventoryCountItemModel.fromJson(Map<String, dynamic> json) {
    return InventoryCountItemModel(
      productId: json['productId'] as String,
      productVariantId: json['productVariantId'] as String?,
      productName: json['productName'] as String,
      variantName: json['variantName'] as String?,
      expectedQuantity: _number(json['expectedQuantity']),
      countedQuantity: (json['countedQuantity'] as num).toDouble(),
      unitCost: _number(json['unitCost']),
      lastCountedByName: json['lastCountedByName'] as String?,
      lossReason: json['lossReason'] as int?,
      inRecount: json['inRecount'] as bool? ?? false,
      firstRoundQuantity: _number(json['firstRoundQuantity']),
    );
  }

  final String productId;
  final String? productVariantId;
  final String productName;
  final String? variantName;
  final double? expectedQuantity;
  final double countedQuantity;
  final double? unitCost;
  final String? lastCountedByName;
  final int? lossReason;
  final bool inRecount;
  final double? firstRoundQuantity;

  String get key => '$productId:${productVariantId ?? ''}';

  InventoryCountItemModel withCounted(double quantity) {
    return InventoryCountItemModel(
      productId: productId,
      productVariantId: productVariantId,
      productName: productName,
      variantName: variantName,
      expectedQuantity: expectedQuantity,
      countedQuantity: quantity,
      unitCost: unitCost,
      lastCountedByName: lastCountedByName,
      lossReason: lossReason,
      inRecount: inRecount,
      firstRoundQuantity: firstRoundQuantity,
    );
  }
}

class InventoryCountDetailModel {
  const InventoryCountDetailModel({
    required this.id,
    required this.status,
    required this.startedAt,
    required this.isBlind,
    required this.recountRound,
    required this.items,
    this.completedAt,
    this.startedByName,
    this.closedByName,
    this.categoryName,
    this.approvedByName,
  });

  factory InventoryCountDetailModel.fromJson(Map<String, dynamic> json) {
    return InventoryCountDetailModel(
      id: json['id'] as String,
      status: InventoryCountStatus.fromValue(json['status'] as int),
      startedAt: DateTime.parse(json['startedAt'] as String),
      completedAt: _date(json['completedAt']),
      isBlind: json['isBlind'] as bool,
      startedByName: json['startedByName'] as String?,
      closedByName: json['closedByName'] as String?,
      categoryName: json['categoryName'] as String?,
      recountRound: json['recountRound'] as int? ?? 0,
      approvedByName: json['approvedByName'] as String?,
      items: [
        for (final item in json['items'] as List<Object?>)
          InventoryCountItemModel.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final InventoryCountStatus status;
  final DateTime startedAt;
  final DateTime? completedAt;
  final bool isBlind;
  final String? startedByName;
  final String? closedByName;
  final String? categoryName;
  final int recountRound;
  final String? approvedByName;
  final List<InventoryCountItemModel> items;

  bool get isInProgress => status == InventoryCountStatus.inProgress;

  InventoryCountDetailModel withItems(List<InventoryCountItemModel> items) {
    return InventoryCountDetailModel(
      id: id,
      status: status,
      startedAt: startedAt,
      completedAt: completedAt,
      isBlind: isBlind,
      startedByName: startedByName,
      closedByName: closedByName,
      categoryName: categoryName,
      recountRound: recountRound,
      approvedByName: approvedByName,
      items: items,
    );
  }
}

class UncountedItemModel {
  const UncountedItemModel({
    required this.productName,
    required this.quantity,
    required this.unitCost,
    this.variantName,
  });

  factory UncountedItemModel.fromJson(Map<String, dynamic> json) {
    return UncountedItemModel(
      productName: json['productName'] as String,
      variantName: json['variantName'] as String?,
      quantity: (json['quantity'] as num).toDouble(),
      unitCost: (json['unitCost'] as num).toDouble(),
    );
  }

  final String productName;
  final String? variantName;
  final double quantity;
  final double unitCost;
}
