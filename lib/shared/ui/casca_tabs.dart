import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:material_ui/material_ui.dart';

const double _indicatorThickness = 2;
const Duration _transition = Duration(milliseconds: 160);

class CascaTab<T> {
  const CascaTab({required this.value, required this.label});

  final T value;
  final String label;
}

class CascaTabs<T> extends StatelessWidget {
  const CascaTabs({
    super.key,
    required this.tabs,
    required this.value,
    required this.onChanged,
  });

  final List<CascaTab<T>> tabs;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.casca.border)),
      ),
      child: Row(
        spacing: CascaSpacing.space5,
        children: [for (final tab in tabs) _tab(context, tab)],
      ),
    );
  }

  Widget _tab(BuildContext context, CascaTab<T> tab) {
    final colors = context.casca;
    final selected = tab.value == value;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _transition;

    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: CascaPressable(
          onTap: selected ? null : () => onChanged(tab.value),
          child: AnimatedContainer(
            duration: duration,
            padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space3),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  width: _indicatorThickness,
                  color: selected
                      ? colors.text
                      : colors.text.withValues(alpha: 0),
                ),
              ),
            ),
            child: Text(
              tab.label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: selected ? colors.text : colors.textSecondary,
                fontWeight: selected
                    ? CascaFontWeight.semibold
                    : CascaFontWeight.medium,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
