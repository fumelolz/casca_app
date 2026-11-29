import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/cash_registers/data/models/current_shift_model.dart';
import 'package:casca_app/features/cash_registers/presentation/widgets/shift_amounts.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:material_ui/material_ui.dart';

class CurrentCashCard extends StatelessWidget {
  const CurrentCashCard({super.key, required this.shift});

  final CurrentShiftModel shift;

  String get _openingLabel {
    final previous = shift.previousClosedByUserName;
    final left = shift.expectedOpeningAmount;
    final author = previous == null ? '' : ' de $previous';
    final amount = left == null ? '' : ' dejó ${formatMoney(left)}';
    return 'Diferencia de apertura (último corte$author$amount)';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final summary = shift.summary;
    final opening = shift.openingDifference;
    final notes = shift.openingNotes;

    return CascaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (summary.expectedCash case final expected?) ...[
            Text(
              'Efectivo esperado en caja',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            Text(formatMoney(expected), style: textTheme.displaySmall),
          ] else ...[
            Text('Efectivo en caja', style: textTheme.titleMedium),
            Text(
              'Corte ciego: los importes de venta se ocultan hasta que un '
              'supervisor revise el turno.',
              style: textTheme.bodySmall,
            ),
          ],
          Divider(color: colors.border, height: CascaSpacing.space6),
          ShiftAmountRow('Fondo inicial', shift.initialAmount),
          if (opening != null && opening != 0)
            ShiftAmountRow(_openingLabel, opening),
          if (summary.cashSales case final cashSales?)
            ShiftAmountRow('Ventas en efectivo', cashSales),
          ShiftAmountRow('Ingresos de efectivo', summary.cashIn),
          ShiftAmountRow('Retiros de efectivo', summary.cashOut),
          if (notes != null && notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: CascaSpacing.space3),
              child: Text(
                'Nota de apertura: $notes',
                style: textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class CurrentSalesCard extends StatelessWidget {
  const CurrentSalesCard({super.key, required this.summary});

  final CurrentShiftSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    return CascaCard(
      title: 'Ventas por forma de pago',
      child: Column(
        children: [
          ShiftAmountRow('Efectivo', summary.cashSales ?? 0),
          ShiftAmountRow('Transferencia', summary.transferSales ?? 0),
          ShiftAmountRow('Tarjeta de Crédito', summary.creditCardSales ?? 0),
          ShiftAmountRow('Tarjeta de Débito', summary.debitCardSales ?? 0),
          Divider(color: context.casca.border),
          ShiftAmountRow(
            'Total vendido',
            summary.totalSales ?? 0,
            strong: true,
          ),
        ],
      ),
    );
  }
}
