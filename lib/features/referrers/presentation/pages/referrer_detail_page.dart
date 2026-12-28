import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_providers.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/referrers/presentation/providers/referrer_providers.dart';
import 'package:casca_app/features/referrers/presentation/widgets/pending_commissions_card.dart';
import 'package:casca_app/features/referrers/presentation/widgets/referrer_balance_chip.dart';
import 'package:casca_app/features/referrers/presentation/widgets/referrer_form_modal.dart';
import 'package:casca_app/features/referrers/presentation/widgets/referrer_debt_modal.dart';
import 'package:casca_app/features/referrers/presentation/widgets/referrer_history.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const double _maxWidth = 880;
const double _skeletonHeight = 160;
const double _wideSummary = 560;

class ReferrerDetailPage extends ConsumerWidget {
  const ReferrerDetailPage({super.key, required this.referrerId});

  final String referrerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void back() {
      ref.invalidate(referrerListProvider);
      context.go(AppRoutes.referrers);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: CascaRefresh(
        onRefresh: () async {
          ref.invalidate(referrerHistoryProvider);
          await ref
              .read(referrerAccountProvider(referrerId).notifier)
              .refresh();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: pagePadding(context),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: _content(context, ref, back),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, VoidCallback back) {
    final account = ref.watch(referrerAccountProvider(referrerId));
    final value = account.value;
    final error = account.error;
    final parent = CascaCrumb(label: 'Referidos', onTap: back);

    if (value == null) {
      return error == null || account.isLoading
          ? const CascaSkeleton(height: _skeletonHeight)
          : Column(
              spacing: CascaSpacing.space3,
              children: [
                Text(
                  apiErrorMessage(
                    error,
                    'No fue posible obtener las comisiones.',
                    forbidden: 'No tienes permiso para ver las comisiones.',
                  ),
                  textAlign: TextAlign.center,
                ),
                CascaButton(
                  label: 'Reintentar',
                  variant: CascaButtonVariant.secondary,
                  onPressed: () =>
                      ref.invalidate(referrerAccountProvider(referrerId)),
                ),
                CascaBreadcrumb(parent: parent),
              ],
            );
    }

    final referrer = value.referrer;
    final canManage = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission(manageReferrersPermission) ?? false,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space4,
      children: [
        CascaPageHeader(
          title: referrer.name,
          subtitle: 'Comisiones y pagos en esta sucursal.',
          parent: parent,
          inlineAction: true,
          action: canManage
              ? CascaButton(
                  label: 'Editar',
                  variant: CascaButtonVariant.secondary,
                  onPressed: () => showCascaModal<void>(
                    context: context,
                    builder: (_) => ReferrerFormModal(referrer: referrer),
                  ),
                )
              : null,
        ),
        _Summary(
          referrer: referrer,
          balance: value.balance,
          canManage: canManage,
        ),
        if (value.commissions.isNotEmpty)
          PendingCommissionsCard(account: value),
        ReferrerHistory(referrerId: referrerId),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.referrer,
    required this.balance,
    required this.canManage,
  });

  final ReferrerModel referrer;
  final double balance;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return CascaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CascaSpacing.space4,
        children: [
          if (referrer.phone != null || !referrer.active)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: CascaSpacing.space2,
              children: [
                if (referrer.phone case final phone?)
                  Text(phone, style: textTheme.bodySmall),
                if (!referrer.active)
                  const CascaStatusChip(label: 'Desactivado'),
              ],
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < _wideSummary ? 2 : 4;
              final width =
                  (constraints.maxWidth - CascaSpacing.space3 * (columns - 1)) /
                  columns;
              return Wrap(
                spacing: CascaSpacing.space3,
                runSpacing: CascaSpacing.space4,
                children: [
                  for (final (label, value) in _metrics(
                    textTheme,
                    compact: columns == 2,
                  ))
                    SizedBox(
                      width: width.floorToDouble(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: CascaSpacing.space1,
                        children: [
                          Text(label, style: textTheme.bodySmall),
                          value,
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          if (toCents(balance) < 0)
            Text(
              'Se descontará de sus próximas comisiones.',
              style: textTheme.bodySmall,
            ),
          if (canManage && toCents(balance) < 0)
            Wrap(
              spacing: CascaSpacing.space2,
              runSpacing: CascaSpacing.space2,
              children: [
                for (final action in DebtAction.values)
                  CascaButton(
                    label: action.label,
                    variant: CascaButtonVariant.secondary,
                    onPressed: () => showCascaModal<void>(
                      context: context,
                      dismissible: false,
                      builder: (_) => ReferrerDebtModal(
                        referrer: referrer,
                        debt: -balance,
                        action: action,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  List<(String, Widget)> _metrics(
    TextTheme textTheme, {
    required bool compact,
  }) {
    Widget amount(double? value) => Text(
      value == null ? '—' : formatMoney(value),
      style: textTheme.titleMedium,
    );

    return [
      (
        'Comisión',
        Text(formatRate(referrer.ratePercent), style: textTheme.titleMedium),
      ),
      ('Ventas generadas', amount(referrer.salesTotal)),
      ('Comisiones netas', amount(referrer.netCommissions)),
      ('Saldo', ReferrerBalanceChip(balance: balance, compact: compact)),
    ];
  }
}
