import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/formatters/payment_labels.dart';

const String historyCommissionEarned = 'CommissionEarned';
const String historyCommissionPaid = 'CommissionPaid';
const String historySaleReturned = 'SaleReturned';
const String historySaleCancelled = 'SaleCancelled';
const String historyDebtForgiven = 'DebtForgiven';
const String historyCashReceived = 'CashReceived';

String referrerHistoryTitle(ReferrerHistoryEntryModel entry) {
  final amount = formatMoney(entry.amount);
  final sale = entry.saleNumber;
  return switch (entry.type) {
    historyCommissionEarned => 'Comisión de $amount por la venta $sale',
    historyCommissionPaid => _paymentTitle(entry, amount),
    historySaleReturned =>
      'Se descontaron $amount por devolución de la venta $sale',
    historySaleCancelled =>
      'Se descontaron $amount por cancelación de la venta $sale',
    historyDebtForgiven => 'Deuda perdonada de $amount',
    historyCashReceived => 'Efectivo recibido de $amount',
    _ => entry.type,
  };
}

String _paymentTitle(ReferrerHistoryEntryModel entry, String amount) {
  final settlement = entry.settlement;
  if (toCents(entry.amount) == 0) return 'Comisiones saldadas con su deuda';
  if (settlement == null) return 'Pago de $amount';
  final method = salePaymentMethodLabel(settlement.method).toLowerCase();
  return 'Pago de $amount en $method';
}

String referrerHistorySubtitle(ReferrerHistoryEntryModel entry) {
  final register = entry.settlement?.cashRegisterName;
  final author = register == null || entry.userName.isEmpty
      ? entry.userName
      : '${entry.userName} en $register';
  return [
    if (author.isNotEmpty) author,
    if (entry.note case final note? when note.isNotEmpty) note,
  ].join(' · ');
}

String salesCountLabel(int count) => count == 1 ? '1 venta' : '$count ventas';
