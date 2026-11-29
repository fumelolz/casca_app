import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';

typedef PendingQuantities = Map<String, double?>;

const Map<int, String> lossReasonLabels = {
  1: 'Robo o extravío',
  2: 'Dañado',
  3: 'Caducado',
  4: 'Consumo o venta sin registrar',
  5: 'Otro',
};

String lossReasonLabel(int? reason) {
  if (reason == null || reason == 0) return 'Sin especificar';
  return lossReasonLabels[reason] ?? 'Otro';
}

String inventoryCountStatusLabel(InventoryCountStatus status) {
  return switch (status) {
    InventoryCountStatus.inProgress => 'En progreso',
    InventoryCountStatus.completed => 'Completado',
    InventoryCountStatus.cancelled => 'Cancelado',
    InventoryCountStatus.unknown => 'Desconocido',
  };
}

double? countedOf(InventoryCountItemModel item, PendingQuantities pending) {
  return pending.containsKey(item.key)
      ? pending[item.key]
      : item.countedQuantity;
}

double differenceOf(InventoryCountItemModel item, PendingQuantities pending) {
  final difference =
      (countedOf(item, pending) ?? 0) - (item.expectedQuantity ?? 0);
  return double.parse(difference.toStringAsFixed(3));
}

PendingQuantities withPendingQuantity(
  PendingQuantities pending,
  InventoryCountItemModel item,
  double? quantity,
) {
  final next = {...pending};
  if (quantity == item.countedQuantity) {
    next.remove(item.key);
  } else {
    next[item.key] = quantity;
  }
  return next;
}

bool hasInvalidQuantity(PendingQuantities pending) {
  return pending.values.any((quantity) => quantity == null || quantity < 0);
}

class QuantityChange {
  const QuantityChange(this.item, this.quantity);

  final InventoryCountItemModel item;
  final double quantity;
}

List<QuantityChange> pendingChanges(
  List<InventoryCountItemModel> items,
  PendingQuantities pending,
) {
  return [
    for (final item in items)
      if (pending[item.key] case final double quantity when quantity >= 0)
        QuantityChange(item, quantity),
  ];
}

PendingQuantities withoutSavedChanges(
  PendingQuantities pending,
  List<QuantityChange> saved,
) {
  final next = {...pending};
  for (final change in saved) {
    if (next[change.item.key] == change.quantity) next.remove(change.item.key);
  }
  return next;
}

List<InventoryCountItemModel> applySavedQuantities(
  List<InventoryCountItemModel> items,
  List<QuantityChange> saved,
) {
  final quantities = {
    for (final change in saved) change.item.key: change.quantity,
  };
  return [
    for (final item in items)
      switch (quantities[item.key]) {
        final double quantity => item.withCounted(quantity),
        null => item,
      },
  ];
}

class DifferenceSummary {
  const DifferenceSummary({
    this.shortages = 0,
    this.shortageUnits = 0,
    this.shortageValue = 0,
    this.surpluses = 0,
    this.surplusUnits = 0,
    this.surplusValue = 0,
  });

  final int shortages;
  final double shortageUnits;
  final double shortageValue;
  final int surpluses;
  final double surplusUnits;
  final double surplusValue;

  int get withDifference => shortages + surpluses;
}

DifferenceSummary summarizeDifferences(
  List<InventoryCountItemModel> items,
  PendingQuantities pending,
) {
  var shortages = 0;
  var surpluses = 0;
  var shortageUnits = 0.0;
  var surplusUnits = 0.0;
  var shortageValue = 0.0;
  var surplusValue = 0.0;

  for (final item in items) {
    final difference = differenceOf(item, pending);
    final value = difference.abs() * (item.unitCost ?? 0);
    if (difference < 0) {
      shortages++;
      shortageUnits -= difference;
      shortageValue += value;
    } else if (difference > 0) {
      surpluses++;
      surplusUnits += difference;
      surplusValue += value;
    }
  }

  return DifferenceSummary(
    shortages: shortages,
    shortageUnits: shortageUnits,
    shortageValue: shortageValue,
    surpluses: surpluses,
    surplusUnits: surplusUnits,
    surplusValue: surplusValue,
  );
}

double countedUnits(
  List<InventoryCountItemModel> items,
  PendingQuantities pending,
) {
  return items.fold(
    0,
    (total, item) => total + (countedOf(item, pending) ?? 0),
  );
}

double valueOfUncounted(List<UncountedItemModel> items) {
  return items.fold(0, (total, item) => total + item.quantity * item.unitCost);
}

bool needsApproval(double shrinkageValue, double? threshold) {
  return threshold != null && shrinkageValue > threshold;
}

bool isInRecountView(InventoryCountItemModel item) {
  return item.inRecount || item.firstRoundQuantity == null;
}
