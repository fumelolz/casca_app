import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/formatters/payment_labels.dart';
import 'package:material_ui/material_ui.dart';

class CommissionBreakdown extends StatelessWidget {
  const CommissionBreakdown({
    super.key,
    required this.commissions,
    required this.adjustments,
    required this.total,
    required this.totalLabel,
  });

  final List<CommissionModel> commissions;
  final List<CommissionAdjustmentModel> adjustments;
  final double total;
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        for (final commission in commissions)
          _AmountRow('Venta ${commission.saleNumber}', commission.amount),
        for (final adjustment in adjustments)
          _AmountRow(adjustmentLabel(adjustment), adjustment.amount),
        Divider(color: context.casca.border),
        _AmountRow(totalLabel, total, style: textTheme.titleMedium),
      ],
    );
  }
}

class CommissionReceipt extends StatelessWidget {
  const CommissionReceipt({super.key, required this.settlement});

  final CommissionSettlementModel settlement;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(
      color: context.casca.textSecondary,
    );
    final reference = settlement.reference;
    final register = settlement.cashRegisterName;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space3,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CascaSpacing.space1,
          children: [
            Text(settlement.referrerName, style: textTheme.titleMedium),
            Text(
              '${formatDateTime(settlement.createdAt)} · ${settlement.createdBy}',
              style: muted,
            ),
            if (settlement.paidAmount > 0)
              Text(
                [
                  salePaymentMethodLabel(settlement.method),
                  ?register,
                  ?reference,
                ].join(' · '),
                style: muted,
              ),
          ],
        ),
        CommissionBreakdown(
          commissions: settlement.commissions,
          adjustments: settlement.adjustments,
          total: settlement.paidAmount,
          totalLabel: 'Pagado',
        ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow(this.label, this.amount, {this.style});

  final String label;
  final double amount;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? Theme.of(context).textTheme.bodyMedium;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: CascaSpacing.space3,
      children: [
        Expanded(child: Text(label, style: style)),
        Text(formatMoney(amount), style: style),
      ],
    );
  }
}
