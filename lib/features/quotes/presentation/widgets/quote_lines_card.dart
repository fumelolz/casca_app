import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/features/quotes/data/models/quote_model.dart';
import 'package:casca_app/features/quotes/domain/quote_rules.dart';
import 'package:casca_app/features/quotes/presentation/providers/quote_editor_provider.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_quantity_stepper.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _amountWidth = 110;
const double _besideBreakpoint = 520;

class QuoteLinesCard extends ConsumerWidget {
  const QuoteLinesCard({super.key, required this.target});

  final QuoteEditorTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(quoteEditorProvider(target));
    final controller = ref.read(quoteEditorProvider(target).notifier);
    final prices = {
      for (final item in state.totals?.items ?? const <QuoteItemModel>[])
        item.key: item,
    };

    return CascaCard(
      title: 'Productos cotizados (${state.lines.length})',
      child: state.lines.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(
                vertical: CascaSpacing.space6,
              ),
              child: Text(
                'Busca o escanea un producto para comenzar.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, line) in state.lines.indexed) ...[
                  if (index > 0) Divider(height: 1, color: colors.border),
                  _Line(
                    key: ValueKey(line.key),
                    line: line,
                    priced: prices[line.key],
                    calculating: state.calculating,
                    onQuantity: (quantity) =>
                        controller.setQuantity(line.key, quantity),
                    onRemove: () => controller.remove(line.key),
                  ),
                ],
              ],
            ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    super.key,
    required this.line,
    required this.priced,
    required this.calculating,
    required this.onQuantity,
    required this.onRemove,
  });

  final QuoteDraftLine line;
  final QuoteItemModel? priced;
  final bool calculating;
  final ValueChanged<double> onQuantity;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final price = priced;
    final removes = line.quantity <= 1;

    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          line.name,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: CascaFontWeight.medium,
          ),
        ),
        Text(
          [
            if (line.sku case final sku? when sku.isNotEmpty) sku,
            if (price != null) '${formatMoney(price.unitPrice)} c/u',
          ].join(' · '),
          style: textTheme.bodySmall,
        ),
      ],
    );
    final stepper = CascaQuantityStepper(
      value: line.quantity,
      subject: line.name,
      decimals: line.allowsDecimals,
      removesOnDecrease: removes,
      onChanged: (typed) {
        onQuantity(typed);
        return typed;
      },
      onDecrease: removes ? onRemove : () => onQuantity(line.quantity - 1),
      onIncrease: () => onQuantity(line.quantity + 1),
    );
    final stale = price == null || price.quantity != line.quantity;
    final total = SizedBox(
      width: _amountWidth,
      child: Align(
        alignment: Alignment.centerRight,
        child: calculating && stale
            ? const CascaSkeleton(width: CascaSpacing.space8)
            : Text(
                price == null ? '—' : formatMoney(price.lineTotal),
                style: textTheme.titleSmall,
              ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space3),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= _besideBreakpoint) {
            return Row(
              spacing: CascaSpacing.space4,
              children: [
                Expanded(child: name),
                stepper,
                total,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CascaSpacing.space2,
            children: [
              name,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [stepper, total],
              ),
            ],
          );
        },
      ),
    );
  }
}
