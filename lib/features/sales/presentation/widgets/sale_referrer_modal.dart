import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/presentation/providers/sales_providers.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SaleReferrerModal extends ConsumerWidget {
  const SaleReferrerModal({
    super.key,
    required this.saleId,
    required this.sale,
    required this.referrer,
  });

  final String saleId;
  final SaleDetailModel sale;
  final ReferrerModel referrer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final action = ref.watch(saleReferrerControllerProvider);
    final commission = remainingCommissionCents(
      sale.total,
      sale.returns.fold(0, (sum, item) => sum + item.total),
      referrer.ratePercent,
    );

    return PopScope(
      canPop: !action.isLoading,
      child: CascaModal(
        title: 'Agregar referidor',
        actions: [
          CascaButton(
            label: 'Cancelar',
            variant: CascaButtonVariant.secondary,
            onPressed: action.isLoading
                ? null
                : () => Navigator.of(context).pop(),
          ),
          CascaButton(
            label: 'Guardar',
            loading: action.isLoading,
            onPressed: () async {
              final saved = await ref
                  .read(saleReferrerControllerProvider.notifier)
                  .add(saleId, referrer.id);
              if (saved && context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space3,
          children: [
            Text(referrer.name, style: textTheme.titleMedium),
            Text(
              'Comisión de ${formatRate(referrer.ratePercent)}: ${formatMoney(commission / 100)}',
              style: textTheme.bodyMedium,
            ),
            Text(
              'Después de guardar no se podrá cambiar ni quitar.',
              style: textTheme.bodyMedium,
            ),
            if (action.error case final error?)
              Text(
                apiErrorMessage(
                  error,
                  'No fue posible agregar al referidor.',
                  forbidden: 'No tienes permiso para agregar un referidor.',
                ),
                style: textTheme.bodyMedium?.copyWith(
                  color: context.casca.danger,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
