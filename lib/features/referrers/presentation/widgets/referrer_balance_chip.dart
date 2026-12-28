import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:material_ui/material_ui.dart';

class ReferrerBalanceChip extends StatelessWidget {
  const ReferrerBalanceChip({
    super.key,
    required this.balance,
    this.compact = false,
  });

  final double balance;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cents = toCents(balance);
    final stacked = compact && cents != 0;
    final chip = CascaStatusChip(
      label: stacked ? formatMoney(balance.abs()) : balanceLabel(balance),
      tone: switch (cents) {
        0 => CascaChipTone.success,
        > 0 => CascaChipTone.warning,
        _ => CascaChipTone.danger,
      },
    );
    if (!stacked) return chip;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: CascaSpacing.space1,
      children: [
        chip,
        Text(
          balanceState(balance),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
