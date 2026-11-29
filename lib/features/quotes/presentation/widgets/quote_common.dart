import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/domain/quote_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:material_ui/material_ui.dart';

class QuoteStatusChip extends StatelessWidget {
  const QuoteStatusChip(this.status, {super.key});

  final QuoteStatus status;

  @override
  Widget build(BuildContext context) {
    return CascaStatusChip(
      label: quoteStatusLabel(status),
      tone: switch (status) {
        QuoteStatus.pending => CascaChipTone.info,
        QuoteStatus.converted => CascaChipTone.success,
        QuoteStatus.expired => CascaChipTone.warning,
        QuoteStatus.cancelled => CascaChipTone.neutral,
      },
    );
  }
}

class QuoteTotalsBreakdown extends StatelessWidget {
  const QuoteTotalsBreakdown(this.totals, {super.key});

  final QuoteTotalsModel totals;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    Widget row(String label, double amount) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          Text(formatMoney(amount), style: textTheme.bodyMedium),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        row('Subtotal', totals.subtotal),
        if (totals.ivaTotal != 0) row('IVA', totals.ivaTotal),
        if (totals.iepsTotal != 0) row('IEPS', totals.iepsTotal),
        if (totals.roundingAdjustment != 0)
          row('Redondeo', totals.roundingAdjustment),
        Divider(height: CascaSpacing.space3, color: colors.border),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Total', style: textTheme.titleMedium),
            Text(
              formatMoney(totals.total),
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: CascaFontWeight.semibold,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
