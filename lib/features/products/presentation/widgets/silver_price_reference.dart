import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/features/products/presentation/providers/silver_price_provider.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SilverPriceReference extends ConsumerWidget {
  const SilverPriceReference({super.key, required this.price});

  final TextEditingController price;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reference = ref.watch(silverPriceProvider).value;
    if (reference == null) return const SizedBox.shrink();

    final colors = context.casca;
    final silver = reference.perGram;

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space4),
      decoration: BoxDecoration(
        color: colors.infoSoft,
        borderRadius: CascaRadius.md,
      ),
      child: silver == null
          ? Text(
              missingSilverMessage(storeHasCity: reference.storeHasCity),
              style: Theme.of(context).textTheme.bodySmall,
            )
          : ListenableBuilder(
              listenable: price,
              builder: (context, _) => _estimate(context, silver),
            ),
    );
  }

  Widget _estimate(BuildContext context, double silver) {
    final textTheme = Theme.of(context).textTheme;
    final base = parseAmount(price.text) ?? 0;
    final silverText = '${formatMoney(silver)} de plata';

    return Row(
      spacing: CascaSpacing.space4,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Precio estimado por gramo',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: CascaFontWeight.semibold,
                ),
              ),
              Text(
                base > 0
                    ? '${formatMoney(base)} base + $silverText'
                    : silverText,
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Text(
          base > 0 ? formatMoney(base + silver) : '—',
          style: textTheme.headlineSmall?.copyWith(
            color: context.casca.info,
            fontWeight: CascaFontWeight.semibold,
          ),
        ),
      ],
    );
  }
}
