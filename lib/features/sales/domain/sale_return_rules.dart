import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/core/printing/return_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/sales/sale_combo.dart';

const int cashPaymentMethod = 0;

int toCents(double amount) => (amount * 100).round();

double fromCents(int cents) => cents / 100;

int refundedCents(SaleDetailModel sale, String saleItemId) {
  var cents = 0;
  for (final saleReturn in sale.returns) {
    for (final item in saleReturn.items) {
      if (item.saleItemId == saleItemId) cents += toCents(item.refundAmount);
    }
  }
  return cents;
}

int lineRefundCents(SaleDetailModel sale, SaleLineModel line, double quantity) {
  if (quantity <= 0) return 0;
  final totalCents = toCents(line.total);
  if (quantity >= line.remainingQuantity) {
    return totalCents - refundedCents(sale, line.id);
  }
  return (totalCents * quantity / line.quantity).round();
}

int returnTotalCents(SaleDetailModel sale, Map<String, double> quantities) {
  var cents = 0;
  for (final line in sale.items) {
    cents += lineRefundCents(sale, line, quantities[line.id] ?? 0);
  }
  return cents;
}

Map<int, int> suggestedRefunds(
  int totalCents,
  List<SaleRefundModel> refundable,
) {
  final ordered = [
    ...refundable.where((refund) => refund.method == cashPaymentMethod),
    ...refundable.where((refund) => refund.method != cashPaymentMethod),
  ];
  final result = <int, int>{};
  var pending = totalCents;
  for (final refund in ordered) {
    final amount = pending < toCents(refund.amount)
        ? pending
        : toCents(refund.amount);
    result[refund.method] = amount;
    pending -= amount;
  }
  return result;
}

String? refundError(
  int totalCents,
  Map<int, int> refunds,
  List<SaleRefundModel> refundable,
) {
  for (final refund in refundable) {
    if ((refunds[refund.method] ?? 0) > toCents(refund.amount)) {
      return 'Un reembolso es mayor a lo que se pagó con ese método.';
    }
  }
  final sum = refunds.values.fold(0, (total, cents) => total + cents);
  if (sum != totalCents) {
    return 'Los reembolsos deben sumar el valor de lo devuelto.';
  }
  return null;
}

bool needsExternalRefund(Map<int, int> refunds) => refunds.entries.any(
  (entry) => entry.key != cashPaymentMethod && entry.value > 0,
);

SaleLineModel _comboLine(
  SaleComboModel combo, {
  required double quantity,
  required double total,
  double returnedQuantity = 0,
}) => SaleLineModel(
  id: combo.id,
  name: combo.name,
  details: comboSummary(combo.pieces),
  unitName: comboUnitName,
  quantity: quantity,
  unitPrice: combo.unitPrice,
  subtotal: total,
  total: total,
  returnedQuantity: returnedQuantity,
);

List<SaleLineModel> _linesOf(SaleDetailModel sale, SaleComboModel combo) => [
  for (final line in sale.items)
    if (line.comboId == combo.id) line,
];

class ReturnableLine {
  const ReturnableLine({required this.line, required this.items});

  final SaleLineModel line;
  final List<({SaleLineModel line, double perUnit})> items;
}

List<ReturnableLine> returnableLines(SaleDetailModel sale) => [
  for (final line in sale.items)
    if (line.comboId == null && line.remainingQuantity > 0)
      ReturnableLine(line: line, items: [(line: line, perUnit: 1)]),
  for (final combo in sale.combos)
    if (combo.remainingQuantity > 0)
      ReturnableLine(
        line: _comboLine(
          combo,
          quantity: combo.quantity,
          returnedQuantity: combo.returnedQuantity,
          total: combo.total,
        ),
        items: [
          for (final line in _linesOf(sale, combo))
            (line: line, perUnit: line.quantity / combo.quantity),
        ],
      ),
];

Map<String, double> returnItemQuantities(
  List<ReturnableLine> lines,
  Map<String, double> quantities,
) => {
  for (final returnable in lines)
    for (final item in returnable.items)
      item.line.id: (quantities[returnable.line.id] ?? 0) * item.perUnit,
};

class SaleReturnRow {
  const SaleReturnRow({
    required this.id,
    required this.name,
    required this.details,
    required this.quantity,
    required this.unitName,
    required this.unitPrice,
    required this.refundAmount,
    required this.destination,
  });

  final String id;
  final String name;
  final String details;
  final double quantity;
  final String unitName;
  final double unitPrice;
  final double refundAmount;
  final String destination;
}

String _destination(List<SaleReturnLineModel> items) {
  final damaged = [
    for (final item in items)
      if (!item.restock) item.name,
  ];
  if (damaged.isEmpty) return 'Regresó a inventario';
  return damaged.length == items.length
      ? 'Dañado'
      : 'Dañado: ${damaged.join(', ')}';
}

List<SaleReturnRow> returnRows(
  SaleDetailModel sale,
  SaleReturnModel saleReturn,
) {
  final lines = {for (final line in sale.items) line.id: line};
  final rows = [
    for (final item in saleReturn.items)
      if (lines[item.saleItemId]?.comboId == null)
        SaleReturnRow(
          id: item.saleItemId,
          name: item.name,
          details: lines[item.saleItemId]?.details ?? '',
          quantity: item.quantity,
          unitName: lines[item.saleItemId]?.unitName ?? '',
          unitPrice: lines[item.saleItemId]?.unitPrice ?? 0,
          refundAmount: item.refundAmount,
          destination: _destination([item]),
        ),
  ];
  for (final combo in sale.combos) {
    final items = [
      for (final item in saleReturn.items)
        if (lines[item.saleItemId]?.comboId == combo.id) item,
    ];
    if (items.isEmpty) continue;
    final sold = lines[items.first.saleItemId]!.quantity;
    rows.add(
      SaleReturnRow(
        id: combo.id,
        name: combo.name,
        details: comboSummary(combo.pieces),
        quantity: items.first.quantity * combo.quantity / sold,
        unitName: comboUnitName,
        unitPrice: combo.unitPrice,
        refundAmount: fromCents(
          items.fold(0, (cents, item) => cents + toCents(item.refundAmount)),
        ),
        destination: _destination(items),
      ),
    );
  }
  return rows;
}

List<SaleLineModel> keptLines(SaleDetailModel sale) {
  final kept = _keptItems(sale);
  return [
    for (final line in kept)
      if (line.comboId == null) line,
    for (final combo in sale.combos)
      if (combo.remainingQuantity > 0)
        _comboLine(
          combo,
          quantity: combo.remainingQuantity,
          total: fromCents(
            kept
                .where((line) => line.comboId == combo.id)
                .fold(0, (cents, line) => cents + toCents(line.total)),
          ),
        ),
  ];
}

List<SaleLineModel> _keptItems(SaleDetailModel sale) {
  return [
    for (final line in sale.items)
      if (line.remainingQuantity > 0)
        line.returnedQuantity == 0
            ? line
            : SaleLineModel(
                id: line.id,
                name: line.name,
                details: line.details,
                comboId: line.comboId,
                unitName: line.unitName,
                quantity: line.remainingQuantity,
                unitPrice: line.unitPrice,
                subtotal:
                    line.subtotal * line.remainingQuantity / line.quantity,
                total: fromCents(
                  toCents(line.total) - refundedCents(sale, line.id),
                ),
              ),
  ];
}

ReturnTicket returnTicketFor(SaleDetailModel sale, SaleReturnModel saleReturn) {
  return ReturnTicket(
    returnNumber: saleReturn.returnNumber,
    saleNumber: sale.saleNumber,
    createdAt: saleReturn.createdAt,
    customerName: sale.customerName,
    createdBy: saleReturn.createdBy,
    reason: saleReturn.reason,
    total: saleReturn.total,
    items: [
      for (final row in returnRows(sale, saleReturn))
        TicketItem(
          name: row.name,
          quantity: row.quantity,
          unitPrice: row.unitPrice,
          total: row.refundAmount,
        ),
    ],
    refunds: [
      for (final refund in saleReturn.refunds)
        TicketPayment(method: refund.method, amount: refund.amount),
    ],
  );
}

SaleReturnModel? newestReturn(SaleDetailModel before, SaleDetailModel after) {
  final known = {for (final item in before.returns) item.returnNumber};
  for (final item in after.returns) {
    if (!known.contains(item.returnNumber)) return item;
  }
  return null;
}
