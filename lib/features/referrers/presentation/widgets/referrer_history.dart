import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:casca_app/core/referrers/commission_breakdown.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_providers.dart';
import 'package:casca_app/features/referrers/domain/referrer_history_rules.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:casca_app/shared/ui/casca_table_footer.dart';
import 'package:casca_app/shared/ui/casca_timeline.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _skeletonHeight = 160;
const int _transferMethod = 1;

String _icon(ReferrerHistoryEntryModel entry) => switch (entry.type) {
  historyCommissionEarned => CascaIcons.plus,
  historySaleCancelled => CascaIcons.xmark,
  historySaleReturned => CascaIcons.arrowLeft,
  historyDebtForgiven => CascaIcons.check,
  historyCommissionPaid when entry.settlement?.method == _transferMethod =>
    CascaIcons.bank,
  _ => CascaIcons.money,
};

class ReferrerHistory extends ConsumerStatefulWidget {
  const ReferrerHistory({super.key, required this.referrerId});

  final String referrerId;

  @override
  ConsumerState<ReferrerHistory> createState() => _ReferrerHistoryState();
}

class _ReferrerHistoryState extends ConsumerState<ReferrerHistory> {
  int _page = 1;

  void _openPayment(CommissionSettlementModel settlement) {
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

  void _openSale(String saleId) => context.go(
    AppRoutes.saleDetailFor(saleId, referrerId: widget.referrerId),
  );

  @override
  Widget build(BuildContext context) {
    final canSeeSales = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission('sale.view') ?? false,
      ),
    );
    final query = referrerHistoryProvider((
      referrerId: widget.referrerId,
      page: _page,
    ));
    final history = ref.watch(query);
    final value = history.value;
    final total = value?.totalCount ?? 0;

    return CascaTimelineCard(
      content: value == null
          ? _pending(history, () => ref.invalidate(query))
          : value.items.isEmpty
          ? Text(
              'Todavía no hay movimientos.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          : null,
      entries: [
        for (final entry in value?.items ?? const <ReferrerHistoryEntryModel>[])
          CascaTimelineEntry(
            icon: _icon(entry),
            title: referrerHistoryTitle(entry),
            subtitle: referrerHistorySubtitle(entry),
            occurredAt: entry.occurredAt,
            danger: entry.type == historySaleCancelled,
            onTap: switch ((entry.settlement, entry.saleId)) {
              (final settlement?, _) => () => _openPayment(settlement),
              (_, final saleId?) when canSeeSales => () => _openSale(saleId),
              _ => null,
            },
          ),
      ],
      footer: total > referrerHistoryPageSize || _page > 1
          ? CascaTableFooter(
              selectedCount: 0,
              page: _page,
              pageSize: referrerHistoryPageSize,
              totalItems: total,
              onPageChanged: (page) => setState(() => _page = page),
            )
          : null,
    );
  }

  Widget _pending(AsyncValue<Object?> history, VoidCallback retry) {
    final error = history.error;
    if (error == null || history.isLoading) {
      return const CascaSkeleton(height: _skeletonHeight);
    }
    return Column(
      spacing: CascaSpacing.space3,
      children: [
        Text(
          apiErrorMessage(
            error,
            'No fue posible obtener el historial.',
            forbidden: 'No tienes permiso para ver el historial.',
          ),
          textAlign: TextAlign.center,
        ),
        CascaButton(
          label: 'Reintentar',
          variant: CascaButtonVariant.secondary,
          onPressed: retry,
        ),
      ],
    );
  }
}
