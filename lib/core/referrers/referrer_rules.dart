import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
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
const int _cancelledSaleReason = 1;
const int _basisPoints = 10000;

String formatRate(double ratePercent) => '${formatQuantity(ratePercent)} %';

double? parseRate(String text) {
  final rate = double.tryParse(text.trim());
  return rate == null || rate <= 0 || rate > 100 ? null : rate;
}

String balanceLabel(double balance) {
  final cents = toCents(balance.abs());
  if (cents == 0) return 'Sin saldo';
  final amount = formatMoney(cents / 100);
  return balance < 0 ? 'Debe $amount' : 'Por pagar $amount';
}

String adjustmentLabel(CommissionAdjustmentModel adjustment) {
  final sale = adjustment.saleNumber;
  return adjustment.reason == _cancelledSaleReason
      ? 'Descuento por venta $sale cancelada'
      : 'Descuento por devolución de la venta $sale';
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
        (sum, adjustment) => sum + toCents(adjustment.amount.abs()),
      );

  final List<CommissionModel> commissions;
  final List<CommissionAdjustmentModel> adjustments;
  final int commissionsCents;
  final int discountCents;

  int get totalCents => commissionsCents - discountCents;

  bool get canPay => commissions.isNotEmpty && totalCents >= 0;
}
