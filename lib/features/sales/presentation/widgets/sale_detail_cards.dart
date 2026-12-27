import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/referrers/referrer_rules.dart';
import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/domain/sale_labels.dart';
import 'package:casca_app/features/sales/presentation/widgets/sale_status_chip.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/formatters/payment_labels.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:material_ui/material_ui.dart';

const double _threeColumnsWidth = 520;

class SaleHeaderCard extends StatelessWidget {
  const SaleHeaderCard({super.key, required this.sale});

  final SaleDetailModel sale;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final cash = saleCashSummary(sale.payments);
    final modifiedAt = sale.modifiedAt;
    final notes = sale.notes;
    final commission = sale.commission;
    final divider = Divider(color: colors.border, height: 1);

    return CascaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: CascaSpacing.space3,
            runSpacing: CascaSpacing.space2,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: CascaSpacing.space1,
                children: [
                  Text(sale.saleNumber, style: textTheme.titleLarge),
                  Text(
                    formatDateTime(sale.createdAt),
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              SaleStatusChip(sale.status),
            ],
          ),
          divider,
          _FieldGrid([
            _Field('Cliente', sale.customerName ?? 'Venta mostrador'),
            _Field('Total', formatMoney(sale.total), strong: true),
            if (modifiedAt != null)
              _Field('Última actualización', formatDateTime(modifiedAt)),
          ]),
          if (commission != null)
            _FieldGrid([
              _Field('Referidor', commission.referrerName),
              _Field(
                'Comisión',
                '${formatMoney(commission.amount)} · ${saleCommissionStatusLabel(commission.status)}',
              ),
              if (commission.discounted != 0)
                _Field(
                  'Descontado de la comisión',
                  formatMoney(commission.discounted),
                ),
            ]),
          if (notes != null && notes.isNotEmpty) _Field('Notas', notes),
          divider,
          _FieldGrid([
            for (final payment in sale.payments)
              _Field(
                'Pago con ${salePaymentMethodLabel(payment.method).toLowerCase()}',
                formatMoney(payment.amount),
              ),
            if (cash != null) ...[
              _Field('Efectivo recibido', formatMoney(cash.received)),
              _Field('Cambio', formatMoney(cash.change)),
            ],
          ]),
          if (sale.status == cancelledSaleStatus) _CancellationBox(sale: sale),
        ],
      ),
    );
  }
}

class _CancellationBox extends StatelessWidget {
  const _CancellationBox({required this.sale});

  final SaleDetailModel sale;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final cancelledBy = sale.cancelledBy;
    final cancelledAt = sale.cancelledAt;
    final reason = sale.cancellationReason;

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space4),
      decoration: BoxDecoration(
        color: colors.dangerSoft,
        borderRadius: CascaRadius.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          Text(
            'Venta cancelada',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: colors.danger),
          ),
          _FieldGrid([
            if (cancelledBy != null) _Field('Cancelada por', cancelledBy),
            if (cancelledAt != null)
              _Field('Fecha de cancelación', formatDateTime(cancelledAt)),
          ]),
          if (reason != null) _Field('Motivo de la cancelación', reason),
        ],
      ),
    );
  }
}

class _FieldGrid extends StatelessWidget {
  const _FieldGrid(this.fields);

  final List<Widget> fields;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= _threeColumnsWidth ? 3 : 2;
        const gap = CascaSpacing.space4;
        final width = ((constraints.maxWidth - gap * (columns - 1)) / columns)
            .floorToDouble();

        return Wrap(
          spacing: gap,
          runSpacing: CascaSpacing.space4,
          children: [
            for (final field in fields) SizedBox(width: width, child: field),
          ],
        );
      },
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value, {this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: CascaSpacing.space1,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: context.casca.textSecondary,
          ),
        ),
        Text(
          value,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: strong
                ? CascaFontWeight.semibold
                : CascaFontWeight.medium,
          ),
        ),
      ],
    );
  }
}
