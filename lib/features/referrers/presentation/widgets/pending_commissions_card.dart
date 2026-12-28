import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/referrers/pay_commissions_modal.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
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
    final payable = account.commissions.where(_canBePaid).toList();
    final selectable = canPay ? payable : const <CommissionModel>[];
    final readOnly = [
      for (final commission in account.commissions)
        if (!canPay || !_canBePaid(commission)) commission,
    ];
    final payout = CommissionPayout([
      for (final commission in payable)
        if (!_excluded.contains(commission.id)) commission,
    ], account.adjustments);
    final missing = -payout.totalCents;
    final hasPayable = payable.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space3,
      children: [
        Text('Comisiones pendientes', style: textTheme.titleSmall),
        if (selectable.isNotEmpty)
          _CommissionsTable(
            commissions: selectable,
            selectedKeys: {for (final item in payout.commissions) item.id},
            onSelectionChanged: (selected) => setState(() {
              _excluded
                ..clear()
                ..addAll([
                  for (final commission in selectable)
                    if (!selected.contains(commission.id)) commission.id,
                ]);
            }),
          ),
        if (selectable.isNotEmpty && readOnly.isNotEmpty)
          Text('En espera', style: textTheme.titleSmall),
        if (readOnly.isNotEmpty) _CommissionsTable(commissions: readOnly),
        for (final adjustment in account.adjustments)
          _AdjustmentRow(adjustment: adjustment),
        if (missing > 0 && hasPayable)
          Text(
            'Faltan ${formatMoney(missing / 100)} por descontar para poder pagarle.',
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
    );
  }
}

bool _canBePaid(CommissionModel commission) =>
    isPayable(commission.payableFrom, soldAt: commission.soldAt);

class _CommissionsTable extends StatelessWidget {
  const _CommissionsTable({
    required this.commissions,
    this.selectedKeys,
    this.onSelectionChanged,
  });

  final List<CommissionModel> commissions;
  final Set<String>? selectedKeys;
  final ValueChanged<Set<String>>? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => CascaTable<CommissionModel>(
        columns: _columns(
          compact: constraints.maxWidth < cascaTableCompactBreakpoint,
        ),
        rows: commissions,
        rowKey: (commission) => commission.id,
        selectedKeys: selectedKeys,
        onSelectionChanged: onSelectionChanged,
      ),
    );
  }
}

List<CascaTableColumn<CommissionModel>> _columns({required bool compact}) => [
  CascaTableColumn(
    id: 'sale',
    header: 'Venta',
    flex: 3,
    showOnCompact: true,
    cellBuilder: (_, commission) =>
        _SaleCell(commission: commission, compact: compact),
  ),
  CascaTableColumn(
    id: 'date',
    header: 'Fecha',
    flex: 2,
    cellBuilder: (_, commission) => _ValueCell(formatDate(commission.soldAt)),
  ),
  CascaTableColumn(
    id: 'total',
    header: 'Total de la venta',
    flex: 2,
    align: CascaTableAlign.end,
    cellBuilder: (_, commission) =>
        _ValueCell(formatMoney(commission.saleTotal)),
  ),
  CascaTableColumn(
    id: 'rate',
    header: 'Porcentaje',
    flex: 2,
    align: CascaTableAlign.end,
    cellBuilder: (_, commission) =>
        _ValueCell(formatRate(commission.ratePercent)),
  ),
  CascaTableColumn(
    id: 'amount',
    header: 'Comisión',
    flex: 2,
    align: CascaTableAlign.end,
    showOnCompact: true,
    cellBuilder: (context, commission) => Text(
      formatMoney(commission.amount),
      style: Theme.of(context).textTheme.titleSmall,
    ),
  ),
];

class _SaleCell extends StatelessWidget {
  const _SaleCell({required this.commission, required this.compact});

  final CommissionModel commission;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final details = [
      if (compact)
        '${formatDate(commission.soldAt)} · ${formatRate(commission.ratePercent)} de ${formatMoney(commission.saleTotal)}',
      if (commission.payableFrom case final payableFrom?
          when !_canBePaid(commission))
        payableFromLabel(payableFrom),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(commission.saleNumber, style: textTheme.bodyMedium),
        for (final detail in details)
          Text(
            detail,
            style: textTheme.bodySmall?.copyWith(
              color: context.casca.textSecondary,
            ),
          ),
      ],
    );
  }
}

class _ValueCell extends StatelessWidget {
  const _ValueCell(this.value);

  final String value;

  @override
  Widget build(BuildContext context) =>
      Text(value, style: Theme.of(context).textTheme.bodyMedium);
}

class _AdjustmentRow extends StatelessWidget {
  const _AdjustmentRow({required this.adjustment});

  final CommissionAdjustmentModel adjustment;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CascaSpacing.space4),
      child: Row(
        spacing: CascaSpacing.space3,
        children: [
          Expanded(
            child: Text(
              adjustmentLabel(adjustment),
              style: textTheme.bodyMedium,
            ),
          ),
          Text(formatMoney(adjustment.amount), style: textTheme.titleSmall),
        ],
      ),
    );
  }
}
