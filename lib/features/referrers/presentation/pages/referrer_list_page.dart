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
import 'package:casca_app/features/referrers/presentation/widgets/referrer_balance_chip.dart';
import 'package:casca_app/features/referrers/presentation/widgets/referrer_form_modal.dart';
import 'package:casca_app/features/referrers/domain/referrer_history_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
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

List<CascaTableColumn<ReferrerModel>> _columns({
  required bool compact,
  required bool showAccount,
}) => [
  CascaTableColumn(
    id: 'name',
    header: 'Referidor',
    flex: 3,
    showOnCompact: true,
    cellBuilder: (_, referrer) => CascaTableTwoLineCell(
      title: referrer.name,
      subtitle: compact
          ? [
              formatRate(referrer.ratePercent),
              if (referrer.salesCount case final count?) salesCountLabel(count),
              if (!referrer.active) 'Desactivado',
            ].join(' · ')
          : referrer.phone ?? '',
    ),
  ),
  CascaTableColumn(
    id: 'rate',
    header: 'Comisión',
    flex: 2,
    cellBuilder: (_, referrer) => Text(formatRate(referrer.ratePercent)),
  ),
  if (showAccount) ...[
    CascaTableColumn(
      id: 'sales',
      header: 'Ventas',
      flex: 2,
      cellBuilder: (_, referrer) => Text('${referrer.salesCount ?? '—'}'),
    ),
    CascaTableColumn(
      id: 'net',
      header: 'Comisiones netas',
      flex: 3,
      cellBuilder: (_, referrer) => Text(_money(referrer.netCommissions)),
    ),
    CascaTableColumn(
      id: 'balance',
      header: 'Saldo',
      flex: 3,
      showOnCompact: true,
      cellBuilder: (_, referrer) => switch (referrer.balance) {
        final balance? => ReferrerBalanceChip(
          balance: balance,
          compact: compact,
        ),
        null => const Text('—'),
      },
    ),
  ],
  CascaTableColumn(
    id: 'status',
    header: 'Estado',
    flex: 2,
    showOnCompact: !showAccount,
    cellBuilder: (_, referrer) => CascaStatusChip(
      label: referrer.active ? 'Activo' : 'Desactivado',
      tone: referrer.active ? CascaChipTone.success : CascaChipTone.neutral,
    ),
  ),
];

String _money(double? amount) => amount == null ? '—' : formatMoney(amount);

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
            LayoutBuilder(
              builder: (context, constraints) => CascaTable<ReferrerModel>(
                columns: _columns(
                  compact: constraints.maxWidth < cascaTableCompactBreakpoint,
                  showAccount: canViewAccount,
                ),
                rows: value ?? const [],
                rowKey: (referrer) => referrer.id,
                loading: referrers.isLoading,
                errorMessage: error == null || value != null
                    ? null
                    : apiErrorMessage(
                        error,
                        'No fue posible obtener los referidores.',
                        forbidden:
                            'No tienes permiso para ver los referidores.',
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
                    ? (referrer) =>
                          context.go(AppRoutes.referrerFor(referrer.id))
                    : canManage
                    ? (referrer) => _edit(context, referrer)
                    : null,
              ),
            ),
            if (canViewAccount)
              Text(
                'Ventas y comisiones netas son el total acumulado en esta sucursal.',
                style: Theme.of(context).textTheme.bodySmall,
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
          label: 'Configurar pagos',
          onTap: () => showCascaModal<void>(
            context: context,
            builder: (_) => PayoutDelayModal(days: days),
          ),
        ),
      ],
    );
  }
}
