import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/sync/pending_sale.dart';
import 'package:casca_app/core/sync/pending_sales_repository.dart';
import 'package:casca_app/core/sync/sales_sync_controller.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PosPendingSalesModal extends ConsumerStatefulWidget {
  const PosPendingSalesModal({super.key});

  @override
  ConsumerState<PosPendingSalesModal> createState() =>
      _PosPendingSalesModalState();
}

class _PosPendingSalesModalState extends ConsumerState<PosPendingSalesModal> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(salesSyncProvider.notifier).wake().ignore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final sales = ref.watch(pendingSalesProvider);

    return CascaModal(
      title: 'Ventas pendientes',
      child: sales.isEmpty
          ? const Text('No hay ventas pendientes.', textAlign: TextAlign.center)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final sale in sales)
                  _PendingSaleTile(key: ValueKey(sale.id), sale: sale),
              ],
            ),
    );
  }
}

class _PendingSaleTile extends ConsumerWidget {
  const _PendingSaleTile({super.key, required this.sale});

  final PendingSale sale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final problem = sale.problem;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space3),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space2,
        children: [
          Row(
            spacing: CascaSpacing.space3,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sale.offlineNumber, style: textTheme.titleSmall),
                    Text(
                      formatDateTime(sale.soldOn),
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatMoney(sale.totalCents / 100),
                style: textTheme.titleSmall,
              ),
              CascaStatusChip(
                label: sale.hasProblem ? 'Con problema' : 'Pendiente',
                tone: sale.hasProblem
                    ? CascaChipTone.danger
                    : CascaChipTone.warning,
              ),
            ],
          ),
          if (problem != null)
            Row(
              spacing: CascaSpacing.space3,
              children: [
                Expanded(
                  child: Text(
                    problem,
                    style: textTheme.bodySmall?.copyWith(color: colors.danger),
                  ),
                ),
                CascaButton(
                  label: 'Reintentar',
                  size: CascaButtonSize.sm,
                  variant: CascaButtonVariant.secondary,
                  onPressed: () =>
                      ref.read(salesSyncProvider.notifier).retry(sale).ignore(),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
