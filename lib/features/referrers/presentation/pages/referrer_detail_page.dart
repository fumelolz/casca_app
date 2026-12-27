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
import 'package:casca_app/features/referrers/presentation/widgets/referrer_form_modal.dart';
import 'package:casca_app/features/referrers/presentation/widgets/referrer_debt_modal.dart';
import 'package:casca_app/features/referrers/presentation/widgets/settlement_history.dart';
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
          ref.invalidate(commissionSettlementsProvider);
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
        PendingCommissionsCard(account: value),
        SettlementHistory(referrerId: referrerId),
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
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: CascaSpacing.space3,
        runSpacing: CascaSpacing.space2,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space1,
            children: [
              Text(balanceLabel(balance), style: textTheme.titleLarge),
              Text(
                [
                  'Comisión de ${formatRate(referrer.ratePercent)}',
                  ?referrer.phone,
                ].join(' · '),
                style: textTheme.bodySmall,
              ),
            ],
          ),
          if (!referrer.active) const CascaStatusChip(label: 'Desactivado'),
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
}
