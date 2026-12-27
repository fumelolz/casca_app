import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/referrers/presentation/providers/referrer_providers.dart';
import 'package:casca_app/features/referrers/presentation/widgets/commission_summary_card.dart';
import 'package:casca_app/features/referrers/presentation/widgets/payout_delay_modal.dart';
import 'package:casca_app/features/referrers/presentation/widgets/referrer_form_modal.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_filter_bar.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

final _columns = <CascaTableColumn<ReferrerModel>>[
  CascaTableColumn(
    id: 'name',
    header: 'Referidor',
    flex: 4,
    showOnCompact: true,
    cellBuilder: (context, referrer) => CascaTableTwoLineCell(
      title: referrer.name,
      subtitle: [
        formatRate(referrer.ratePercent),
        if (referrer.balance case final balance?) balanceLabel(balance),
      ].join(' · '),
    ),
  ),
  CascaTableColumn(
    id: 'status',
    header: 'Estado',
    flex: 2,
    showOnCompact: true,
    cellBuilder: (context, referrer) => CascaStatusChip(
      label: referrer.active ? 'Activo' : 'Desactivado',
      tone: referrer.active ? CascaChipTone.success : CascaChipTone.neutral,
    ),
  ),
];

class ReferrerListPage extends ConsumerWidget {
  const ReferrerListPage({super.key});

  void _edit(BuildContext context, [ReferrerModel? referrer]) {
    showCascaModal<void>(
      context: context,
      builder: (_) => ReferrerFormModal(referrer: referrer),
    );
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(commissionSummaryProvider);
    ref.invalidate(payoutDelayProvider);
    await ref.read(referrerListProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(referrerQueryProvider);
    final queryController = ref.read(referrerQueryProvider.notifier);
    final referrers = ref.watch(referrerListProvider);
    final value = referrers.value;
    final error = referrers.error;
    final session = ref.watch(authControllerProvider.select((s) => s.session));
    final canManage =
        session?.hasPermission(manageReferrersPermission) ?? false;
    final canViewAccount =
        session?.hasAnyPermission(commissionAccountPermissions) ?? false;
    final filtered =
        query.search.isNotEmpty || query.status != ReferrerStatusFilter.all;

    return CascaRefresh(
      onRefresh: () => _refresh(ref),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space4,
          children: [
            CascaPageHeader(
              title: 'Referidos',
              subtitle: 'Personas que te traen ventas y sus comisiones.',
              action: canManage
                  ? CascaButton(
                      label: 'Nuevo referidor',
                      onPressed: () => _edit(context),
                    )
                  : null,
            ),
            if (canManage) const _PayoutDelay(),
            if (canViewAccount) const CommissionSummaryCard(),
            CascaFilterBar(
              searchHint: 'Buscar por nombre...',
              onSearchChanged: queryController.setSearch,
              filter: CascaSelect<ReferrerStatusFilter>(
                options: [
                  for (final status in ReferrerStatusFilter.values)
                    CascaSelectOption(value: status, label: status.label),
                ],
                value: query.status,
                onChanged: queryController.setStatus,
              ),
            ),
            CascaTable<ReferrerModel>(
              columns: _columns,
              rows: value ?? const [],
              rowKey: (referrer) => referrer.id,
              loading: referrers.isLoading,
              errorMessage: error == null || value != null
                  ? null
                  : apiErrorMessage(
                      error,
                      'No fue posible obtener los referidores.',
                      forbidden: 'No tienes permiso para ver los referidores.',
                    ),
              onRetry: () => ref.invalidate(referrerListProvider),
              emptyTitle: filtered
                  ? 'No se encontraron referidores.'
                  : 'No hay referidores.',
              emptyMessage: filtered
                  ? 'Prueba con otra búsqueda.'
                  : 'Registra uno para agregarlo a tus ventas.',
              rowActions: [
                if (canManage)
                  CascaTableRowAction(
                    label: 'Editar',
                    onSelected: (referrer) => _edit(context, referrer),
                  ),
              ],
              onRowTap: canViewAccount
                  ? (referrer) => context.go(AppRoutes.referrerFor(referrer.id))
                  : canManage
                  ? (referrer) => _edit(context, referrer)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _PayoutDelay extends ConsumerWidget {
  const _PayoutDelay();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(payoutDelayProvider).value;
    if (days == null) return const SizedBox.shrink();

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: CascaSpacing.space2,
      children: [
        Text(
          payoutDelayLabel(days),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        CascaLink(
          label: 'Cambiar',
          onTap: () => showCascaModal<void>(
            context: context,
            builder: (_) => PayoutDelayModal(days: days),
          ),
        ),
      ],
    );
  }
}
