import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/formatters/payment_labels.dart';

const String historySaleCreated = 'SaleCreated';
const String historyPayment = 'Payment';
const String historyCancelled = 'Cancelled';
const String historyReturned = 'Returned';
const String historyRefund = 'Refund';

String _inMethod(SaleHistoryEntryModel entry) {
  final method = entry.method;
  return method == null
      ? ''
      : ' en ${salePaymentMethodLabel(method).toLowerCase()}';
}

String _amount(SaleHistoryEntryModel entry) => formatMoney(entry.amount ?? 0);

String saleHistoryTitle(SaleHistoryEntryModel entry) {
  return switch (entry.type) {
    historySaleCreated => 'Venta registrada',
    historyPayment => 'Cobro de ${_amount(entry)}${_inMethod(entry)}',
    historyCancelled => 'Venta cancelada',
    historyReturned =>
      'Devolución ${entry.reference ?? ''} por ${_amount(entry)}',
    historyRefund => 'Reembolso de ${_amount(entry)}${_inMethod(entry)}',
    _ => entry.type,
  };
}

String saleHistorySubtitle(SaleHistoryEntryModel entry) {
  final location = entry.location;
  if (location == null || location.isEmpty) return entry.userName;
  if (entry.userName.isEmpty) return location;
  return '${entry.userName} en $location';
}
