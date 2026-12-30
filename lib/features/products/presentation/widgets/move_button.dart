import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:material_ui/material_ui.dart';

const double _moveSize = 44;

class MoveButton extends StatelessWidget {
  const MoveButton({
    super.key,
    required this.label,
    required this.up,
    required this.onPressed,
  });

  final String label;
  final bool up;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onPressed,
        radius: _moveSize / 2,
        child: SizedBox.square(
          dimension: _moveSize,
          child: Center(
            child: RotatedBox(
              quarterTurns: up ? 2 : 0,
              child: CascaIcon(
                CascaIcons.chevronDown,
                size: CascaSpacing.space4,
                color: onPressed == null ? colors.border : colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
