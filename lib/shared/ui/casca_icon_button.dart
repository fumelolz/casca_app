import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:casca_app/shared/ui/casca_tooltip.dart';
import 'package:material_ui/material_ui.dart';

const double _hoverMix = 0.18;

class CascaIconButton extends StatefulWidget {
  const CascaIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = CascaSpacing.space8,
  });

  final String icon;
  final String label;
  final VoidCallback? onPressed;
  final double? size;

  @override
  State<CascaIconButton> createState() => _CascaIconButtonState();
}

class _CascaIconButtonState extends State<CascaIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final enabled = widget.onPressed != null;

    return CascaTooltip(
      message: widget.label,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.label,
        excludeSemantics: true,
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: CascaPressable(
            onTap: widget.onPressed,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: _hovered && enabled
                    ? Color.lerp(colors.surfaceHover, colors.border, _hoverMix)
                    : colors.surfaceHover,
                borderRadius: CascaRadius.sm,
                border: Border.all(color: colors.border),
              ),
              child: Center(
                child: CascaIcon(
                  widget.icon,
                  size: CascaSpacing.space5,
                  color: enabled ? colors.text : colors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
