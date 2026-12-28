import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/utils/plain_text.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';

const String manageReferrersPermission = 'referrer.manage';
const String selectReferrerPermission = 'referrer.select';
const String viewCommissionsPermission = 'referrer.viewcommissions';
const String payCommissionsPermission = 'referrer.paycommissions';

const List<String> referrerModulePermissions = [
  manageReferrersPermission,
  viewCommissionsPermission,
  payCommissionsPermission,
];

const List<String> commissionAccountPermissions = [
  viewCommissionsPermission,
  payCommissionsPermission,
];

const int pendingCommissionStatus = 1;
const int maxReferrerNameLength = 150;
const int maxReferrerPhoneLength = 30;
const int maxReferrerNotesLength = 500;
const int maxPaymentReferenceLength = 200;

const int _paidCommissionStatus = 2;
const int _voidedCommissionStatus = 3;
const int maxDebtReasonLength = 300;
const int maxPayoutDelayDays = 365;

const int _cancelledSaleReason = 1;
const int _forgivenessReason = 3;
const int _cashRepaymentReason = 4;
const int _basisPoints = 10000;

String formatRate(double ratePercent) => '${formatQuantity(ratePercent)} %';

double? parseRate(String text) {
  final rate = double.tryParse(text.trim());
  return rate == null || rate <= 0 || rate > 100 ? null : rate;
}

String balanceState(double balance) => switch (toCents(balance)) {
  0 => 'Al corriente',
  > 0 => 'Por pagar',
  _ => 'Por recuperar',
};

String balanceLabel(double balance) {
  final state = balanceState(balance);
  return toCents(balance) == 0 ? state : '$state ${formatMoney(balance.abs())}';
}

String adjustmentLabel(CommissionAdjustmentModel adjustment) {
  final sale = adjustment.saleNumber;
  return switch (adjustment.reason) {
    _cancelledSaleReason => 'Descuento por venta $sale cancelada',
    _forgivenessReason => 'Deuda perdonada: ${adjustment.note}',
    _cashRepaymentReason => 'Efectivo recibido del referidor',
    _ => 'Descuento por devolución de la venta $sale',
  };
}

bool isPayable(DateTime? payableFrom, {required DateTime? soldAt}) {
  if (payableFrom == null) return true;
  final waits = soldAt == null || payableFrom.isAfter(soldAt);
  return !waits || !payableFrom.isAfter(DateTime.now());
}

String payableFromLabel(DateTime payableFrom) =>
    'Se puede pagar desde el ${formatDateTime(payableFrom)}';

String payoutDelayLabel(int days) => switch (days) {
  0 => 'Las comisiones se pagan en el momento de la venta.',
  1 => 'Las comisiones se pagan 1 día después de la venta.',
  _ => 'Las comisiones se pagan $days días después de la venta.',
};

enum DebtAction {
  forgive(_forgivenessReason, 'Perdonar deuda'),
  receiveCash(_cashRepaymentReason, 'Recibir efectivo');

  const DebtAction(this.code, this.label);

  final int code;
  final String label;
}

enum CommissionPeriod {
  thisMonth('Este mes'),
  lastMonth('Mes pasado'),
  thisYear('Este año');

  const CommissionPeriod(this.label);

  final String label;

  ({DateTime from, DateTime to}) range(DateTime now) => switch (this) {
    thisMonth => (
      from: DateTime(now.year, now.month),
      to: DateTime(now.year, now.month + 1),
    ),
    lastMonth => (
      from: DateTime(now.year, now.month - 1),
      to: DateTime(now.year, now.month),
    ),
    thisYear => (from: DateTime(now.year), to: DateTime(now.year + 1)),
  };
}

List<ReferrerModel> searchReferrers(
  List<ReferrerModel> referrers,
  String term,
) {
  final text = plainText(term);
  return [
    for (final referrer in referrers)
      if (plainText(referrer.name).contains(text)) referrer,
  ];
}

String saleCommissionStatusLabel(int status) => switch (status) {
  pendingCommissionStatus => 'Pendiente',
  _paidCommissionStatus => 'Pagada',
  _voidedCommissionStatus => 'Anulada',
  _ => '—',
};

int referralCommissionCents(double saleTotal, double ratePercent) {
  return _roundedShare(toCents(saleTotal) * toCents(ratePercent), _basisPoints);
}

int remainingCommissionCents(
  double saleTotal,
  double returnedTotal,
  double ratePercent,
) {
  final commission = referralCommissionCents(saleTotal, ratePercent);
  final total = toCents(saleTotal);
  final returned = toCents(returnedTotal);
  if (returned <= 0) return commission;
  if (returned >= total) return 0;
  return commission - _roundedShare(commission * returned, total);
}

int _roundedShare(int amount, int divisor) =>
    (amount * 2 + divisor) ~/ (divisor * 2);

class CommissionPayout {
  CommissionPayout(this.commissions, this.adjustments)
    : commissionsCents = commissions.fold(
        0,
        (sum, commission) => sum + toCents(commission.amount),
      ),
      discountCents = adjustments.fold(
        0,
        (sum, adjustment) => sum - toCents(adjustment.amount),
      );

  final List<CommissionModel> commissions;
  final List<CommissionAdjustmentModel> adjustments;
  final int commissionsCents;
  final int discountCents;

  int get totalCents => commissionsCents - discountCents;

  bool get canPay => commissions.isNotEmpty && totalCents >= 0;
}
