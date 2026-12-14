import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:material_ui/material_ui.dart';

const double _size = CascaSpacing.space8;
const double _hoverMix = 0.18;

class CascaMoreButton extends StatefulWidget {
  const CascaMoreButton({super.key});

  @override
  State<CascaMoreButton> createState() => _CascaMoreButtonState();
}

class _CascaMoreButtonState extends State<CascaMoreButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: _hovered
              ? Color.lerp(colors.surfaceHover, colors.border, _hoverMix)
              : colors.surfaceHover,
          borderRadius: CascaRadius.sm,
          border: Border.all(color: colors.border),
        ),
        child: Center(
          child: CascaIcon(
            CascaIcons.dotsThreeVertical,
            size: CascaSpacing.space5,
            color: colors.text,
          ),
        ),
      ),
    );
  }
}
