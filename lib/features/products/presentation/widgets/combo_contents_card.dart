import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/products/domain/combo_form_rules.dart';
import 'package:casca_app/features/products/presentation/providers/combo_providers.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ComboContentsCard extends ConsumerWidget {
  const ComboContentsCard({super.key, required this.comboId});

  final String comboId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(comboProvider(comboId));
    final combo = state.value;

    return CascaCard(
      title: 'Qué lleva',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          if (combo == null && state.hasError)
            Text(
              'No fue posible obtener lo que lleva el combo.',
              style: textTheme.bodyMedium?.copyWith(color: colors.danger),
            )
          else if (combo == null) ...const [
            CascaSkeleton(),
            CascaSkeleton(),
          ] else
            for (final part in combo.parts)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: CascaSpacing.space4,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(detailTitle(part), style: textTheme.titleSmall),
                        Text(
                          partSummary(part),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Text(
                      choicesLabel(part),
                      textAlign: TextAlign.end,
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
        ],
      ),
    );
  }
}
