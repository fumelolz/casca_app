import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:material_ui/material_ui.dart';

const double _trackWidth = 40;
const double _trackHeight = 24;
const double _thumbSize = 18;
const double _tapHeight = 44;
const double _disabledOpacity = 0.5;
const Duration _transition = Duration(milliseconds: 160);

class CascaSwitch extends StatelessWidget {
  const CascaSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final change = onChanged;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _transition;

    return Semantics(
      toggled: value,
      enabled: change != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: change == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        child: CascaPressable(
          onTap: change == null ? null : () => change(!value),
          child: Opacity(
            opacity: change == null ? _disabledOpacity : 1,
            child: SizedBox(
              height: _tapHeight,
              child: Center(
                child: AnimatedContainer(
                  duration: duration,
                  width: _trackWidth,
                  height: _trackHeight,
                  padding: const EdgeInsets.all(
                    (_trackHeight - _thumbSize) / 2,
                  ),
                  decoration: BoxDecoration(
                    color: value ? colors.primary : colors.textMuted,
                    borderRadius: BorderRadius.circular(_trackHeight / 2),
                  ),
                  child: AnimatedAlign(
                    duration: duration,
                    alignment: value
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: _thumbSize,
                      height: _thumbSize,
                      decoration: BoxDecoration(
                        color: colors.onPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
