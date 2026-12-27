import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/referrers/pay_commissions_modal.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_checkbox.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PendingCommissionsCard extends ConsumerStatefulWidget {
  const PendingCommissionsCard({super.key, required this.account});

  final ReferrerAccountModel account;

  @override
  ConsumerState<PendingCommissionsCard> createState() =>
      _PendingCommissionsCardState();
}

class _PendingCommissionsCardState
    extends ConsumerState<PendingCommissionsCard> {
  final _excluded = <String>{};

  void _pay(CommissionPayout payout) {
    showCascaModal<void>(
      context: context,
      dismissible: false,
      builder: (_) => PayCommissionsModal(
        referrerId: widget.account.referrer.id,
        commissionIds: {for (final item in payout.commissions) item.id},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final account = widget.account;
    final canPay = ref.watch(
      authControllerProvider.select(
        (s) => s.session?.hasPermission(payCommissionsPermission) ?? false,
      ),
    );
    final payout = CommissionPayout([
      for (final commission in account.commissions)
        if (_canBePaid(commission) && !_excluded.contains(commission.id))
          commission,
    ], account.adjustments);
    final missing = -payout.totalCents;
    final hasPayable = account.commissions.any(
      (commission) => _canBePaid(commission),
    );

    return CascaCard(
      title: 'Comisiones pendientes',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          if (account.commissions.isEmpty && account.adjustments.isEmpty)
            Text('No hay comisiones por pagar.', style: textTheme.bodyMedium),
          for (final commission in account.commissions)
            _EntryRow(
              title: 'Venta ${commission.saleNumber}',
              subtitle: [
                '${formatDate(commission.soldAt)} · ${formatRate(commission.ratePercent)} de ${formatMoney(commission.saleTotal)}',
                if (commission.payableFrom case final payableFrom?
                    when !_canBePaid(commission))
                  payableFromLabel(payableFrom),
              ].join('\n'),
              amount: commission.amount,
              leading: canPay && _canBePaid(commission)
                  ? CascaCheckbox(
                      value: !_excluded.contains(commission.id),
                      semanticLabel: 'Pagar venta ${commission.saleNumber}',
                      onChanged: (selected) => setState(
                        () => selected
                            ? _excluded.remove(commission.id)
                            : _excluded.add(commission.id),
                      ),
                    )
                  : null,
            ),
          for (final adjustment in account.adjustments)
            _EntryRow(
              title: adjustmentLabel(adjustment),
              amount: adjustment.amount,
            ),
          if (missing > 0)
            Text(
              !hasPayable
                  ? 'Se descontará de sus próximas comisiones.'
                  : 'Faltan ${formatMoney(missing / 100)} por descontar para poder pagarle.',
              style: textTheme.bodyMedium?.copyWith(
                color: context.casca.textSecondary,
              ),
            ),
          if (canPay && hasPayable)
            Align(
              alignment: Alignment.centerRight,
              child: CascaButton(
                label: payout.canPay
                    ? 'Pagar ${formatMoney(payout.totalCents / 100)}'
                    : 'Pagar',
                onPressed: payout.canPay ? () => _pay(payout) : null,
              ),
            ),
        ],
      ),
    );
  }
}

bool _canBePaid(CommissionModel commission) =>
    isPayable(commission.payableFrom, soldAt: commission.soldAt);

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.title,
    required this.amount,
    this.subtitle,
    this.leading,
  });

  final String title;
  final double amount;
  final String? subtitle;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      spacing: CascaSpacing.space3,
      children: [
        ?leading,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.bodyMedium),
              if (subtitle case final subtitle?)
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: context.casca.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        Text(formatMoney(amount), style: textTheme.titleSmall),
      ],
    );
  }
}
