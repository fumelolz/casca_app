import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/features/products/domain/combo_form_rules.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/features/products/presentation/providers/combo_providers.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_data_card.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_fields.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _priceWidth = 150;

class ComboPricingCard extends ConsumerStatefulWidget {
  const ComboPricingCard({
    super.key,
    required this.price,
    required this.hasOptionalParts,
  });

  final TextEditingController price;
  final bool hasOptionalParts;

  @override
  ConsumerState<ComboPricingCard> createState() => _ComboPricingCardState();
}

class _ComboPricingCardState extends ConsumerState<ComboPricingCard> {
  bool _showCosts = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: colors.textSecondary);
    final preview = ref.watch(comboPreviewProvider);
    final price = parseAmount(widget.price.text);
    final missing = preview?.productsWithoutCost ?? const <String>[];

    Widget row(String label, String value, [ComboSummaryTone? tone]) {
      final color = switch (tone) {
        ComboSummaryTone.success => colors.success,
        ComboSummaryTone.danger => colors.danger,
        _ => null,
      };
      final style = textTheme.bodyMedium?.copyWith(
        color: color,
        fontWeight: color == null ? null : CascaFontWeight.semibold,
      );
      return Row(
        spacing: CascaSpacing.space3,
        children: [
          Expanded(child: Text(label, style: style)),
          Text(
            value,
            style: tone == ComboSummaryTone.muted
                ? style?.copyWith(color: colors.textSecondary)
                : style,
          ),
        ],
      );
    }

    return CascaCard(
      padding: const EdgeInsets.all(CascaSpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space3,
        children: [
          const ComboSectionTitle(
            icon: CascaIcons.chartColumn,
            title: 'Precio y rentabilidad',
          ),
          row(
            'Por separado',
            preview == null
                ? '—'
                : moneyRange(
                    preview.separatePriceMin,
                    preview.separatePriceMax,
                  ),
          ),
          Row(
            spacing: CascaSpacing.space3,
            children: [
              Expanded(
                child: Text(
                  'Precio de venta del combo',
                  style: textTheme.titleSmall,
                ),
              ),
              SizedBox(
                width: _priceWidth,
                child: ProductAmountInput(
                  controller: widget.price,
                  hintText: '0.00',
                  money: true,
                ),
              ),
            ],
          ),
          for (final summary in comboSummaryRows(preview, price))
            row(summary.label, summary.value, summary.tone),
          if (widget.hasOptionalParts)
            Text('No incluye lo opcional.', style: muted),
          if (preview != null)
            for (final warning in comboPreviewWarnings(preview, price))
              Text(
                warning,
                style: textTheme.bodySmall?.copyWith(color: colors.warning),
              ),
          if (missing.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(CascaSpacing.space3),
              decoration: BoxDecoration(
                color: colors.warningSoft,
                borderRadius: CascaRadius.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: CascaSpacing.space2,
                children: [
                  Row(
                    spacing: CascaSpacing.space3,
                    children: [
                      Expanded(
                        child: Text(
                          missingCostsLabel(missing.length),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.text,
                          ),
                        ),
                      ),
                      CascaLink(
                        label: _showCosts ? 'Ocultar' : 'Ver cuáles',
                        color: colors.primary,
                        onTap: () => setState(() => _showCosts = !_showCosts),
                      ),
                    ],
                  ),
                  if (_showCosts) ...[
                    for (final name in missing)
                      Text(
                        '• $name',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.text,
                        ),
                      ),
                    Text(
                      'El costo se guarda al registrar una compra del producto, en Ajustar existencias.',
                      style: muted,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
