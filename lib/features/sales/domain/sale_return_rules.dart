import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/core/printing/return_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';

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

List<SaleLineModel> keptLines(SaleDetailModel sale) {
  return [
    for (final line in sale.items)
      if (line.remainingQuantity > 0)
        line.returnedQuantity == 0
            ? line
            : SaleLineModel(
                id: line.id,
                name: line.name,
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
  final lines = {for (final line in sale.items) line.id: line};

  return ReturnTicket(
    returnNumber: saleReturn.returnNumber,
    saleNumber: sale.saleNumber,
    createdAt: saleReturn.createdAt,
    customerName: sale.customerName,
    createdBy: saleReturn.createdBy,
    reason: saleReturn.reason,
    total: saleReturn.total,
    items: [
      for (final item in saleReturn.items)
        TicketItem(
          name: item.name,
          quantity: item.quantity,
          unitPrice: lines[item.saleItemId]?.unitPrice ?? 0,
          total: item.refundAmount,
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
