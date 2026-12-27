import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/referrers/commission_breakdown.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_providers.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/formatters/payment_labels.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

final _columns = <CascaTableColumn<CommissionSettlementModel>>[
  CascaTableColumn(
    id: 'date',
    header: 'Fecha',
    flex: 4,
    showOnCompact: true,
    cellBuilder: (context, settlement) => CascaTableTwoLineCell(
      title: formatDateTime(settlement.createdAt),
      subtitle: [
        if (settlement.paidAmount > 0)
          salePaymentMethodLabel(settlement.method),
        settlement.createdBy,
      ].join(' · '),
    ),
  ),
  CascaTableColumn(
    id: 'amount',
    header: 'Pagado',
    flex: 2,
    align: CascaTableAlign.end,
    showOnCompact: true,
    cellBuilder: (context, settlement) => Text(
      formatMoney(settlement.paidAmount),
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  ),
];

class SettlementHistory extends ConsumerStatefulWidget {
  const SettlementHistory({super.key, required this.referrerId});

  final String referrerId;

  @override
  ConsumerState<SettlementHistory> createState() => _SettlementHistoryState();
}

class _SettlementHistoryState extends ConsumerState<SettlementHistory> {
  int _page = 1;

  void _open(CommissionSettlementModel settlement) {
    showCascaModal<void>(
      context: context,
      builder: (modalContext) => CascaModal(
        title: 'Pago de comisiones',
        actions: [
          CascaButton(
            label: 'Cerrar',
            variant: CascaButtonVariant.secondary,
            onPressed: () => Navigator.of(modalContext).pop(),
          ),
        ],
        child: CommissionReceipt(settlement: settlement),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = commissionSettlementsProvider((
      referrerId: widget.referrerId,
      page: _page,
    ));
    final settlements = ref.watch(query);
    final value = settlements.value;
    final error = settlements.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space3,
      children: [
        Text(
          'Historial de pagos',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        CascaTable<CommissionSettlementModel>(
          columns: _columns,
          rows: value?.items ?? const [],
          rowKey: (settlement) => settlement.id,
          loading: settlements.isLoading,
          errorMessage: error == null || value != null
              ? null
              : apiErrorMessage(
                  error,
                  'No fue posible obtener los pagos.',
                  forbidden: 'No tienes permiso para ver los pagos.',
                ),
          onRetry: () => ref.invalidate(query),
          emptyTitle: 'Todavía no hay pagos.',
          onRowTap: _open,
          page: _page,
          pageSize: settlementsPageSize,
          totalItems: value?.totalCount,
          onPageChanged: (page) => setState(() => _page = page),
        ),
      ],
    );
  }
}
