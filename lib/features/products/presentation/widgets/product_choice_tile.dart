import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:material_ui/material_ui.dart';

class ProductChoiceTile extends StatelessWidget {
  const ProductChoiceTile({
    super.key,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final enabled = onTap != null;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: CascaPressable(
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.5,
          duration: Duration.zero,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(CascaSpacing.space4),
            decoration: BoxDecoration(
              color: selected ? colors.primarySoft : colors.surface,
              border: Border.all(
                color: selected ? colors.primary : colors.border,
                width: selected ? 2 : 1,
              ),
              borderRadius: CascaRadius.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: CascaSpacing.space1,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    color: selected ? colors.primary : colors.text,
                  ),
                ),
                Text(
                  description,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
