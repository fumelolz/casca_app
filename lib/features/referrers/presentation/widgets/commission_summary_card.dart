import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/features/referrers/presentation/providers/referrer_providers.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _periodWidth = 160;

class CommissionSummaryCard extends ConsumerStatefulWidget {
  const CommissionSummaryCard({super.key});

  @override
  ConsumerState<CommissionSummaryCard> createState() =>
      _CommissionSummaryCardState();
}

class _CommissionSummaryCardState extends ConsumerState<CommissionSummaryCard> {
  CommissionPeriod _period = CommissionPeriod.thisMonth;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final provider = commissionSummaryProvider(_period);
    final state = ref.watch(provider);
    final summary = state.value;
    final error = state.error;

    Widget row(String label, double amount, {TextStyle? style}) => Row(
      spacing: CascaSpacing.space3,
      children: [
        Expanded(child: Text(label, style: style ?? textTheme.bodyMedium)),
        Text(formatMoney(amount), style: style ?? textTheme.bodyMedium),
      ],
    );

    return CascaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space2,
        children: [
          Row(
            spacing: CascaSpacing.space3,
            children: [
              Expanded(child: Text('Comisiones', style: textTheme.titleSmall)),
              SizedBox(
                width: _periodWidth,
                child: CascaSelect<CommissionPeriod>(
                  options: [
                    for (final period in CommissionPeriod.values)
                      CascaSelectOption(value: period, label: period.label),
                  ],
                  value: _period,
                  onChanged: (period) => setState(() => _period = period),
                ),
              ),
            ],
          ),
          if (summary != null) ...[
            row('Comisiones generadas', summary.generated),
            if (summary.discounted != 0)
              row(
                'Bajaron por cancelaciones y devoluciones',
                -summary.discounted,
              ),
            if (summary.forgiven != 0)
              row('Deudas perdonadas', summary.forgiven),
            Divider(color: context.casca.border),
            row('Costo del periodo', summary.cost, style: textTheme.titleSmall),
            row('Pagado a referidores', summary.paid),
          ] else if (error == null || state.isLoading)
            const CascaSkeleton(height: CascaSpacing.space8)
          else ...[
            Text(
              apiErrorMessage(error, 'No fue posible obtener el total.'),
              style: textTheme.bodyMedium,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: CascaButton(
                label: 'Reintentar',
                variant: CascaButtonVariant.secondary,
                onPressed: () => ref.invalidate(provider),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
