import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/layout/sidebar_controller.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:material_ui/material_ui.dart';

class CascaCrumb {
  const CascaCrumb({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;
}

class CascaBreadcrumb extends StatelessWidget {
  const CascaBreadcrumb({super.key, required this.parent, this.title});

  final CascaCrumb parent;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final current = title;
    final style = textTheme.titleMedium?.copyWith(
      color: colors.textSecondary,
      fontWeight: CascaFontWeight.regular,
    );
    Widget icon(String asset, Color color) {
      return CascaIcon(asset, size: CascaSpacing.space4, color: color);
    }

    final compact = MediaQuery.sizeOf(context).width <= mobileBreakpoint;
    final alone = current == null || compact;
    final link = Semantics(
      button: true,
      label: 'Volver a ${parent.label.toLowerCase()}',
      excludeSemantics: true,
      onTap: parent.onTap,
      child: InkWell(
        onTap: parent.onTap,
        borderRadius: CascaRadius.sm,
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: compact ? CascaSpacing.space1 : CascaSpacing.space2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: CascaSpacing.space2,
            children: [
              icon(CascaIcons.arrowLeft, colors.textSecondary),
              Flexible(
                child: Text(
                  compact ? current ?? parent.label : parent.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: compact && current != null
                      ? style?.copyWith(color: colors.text)
                      : style,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (alone) return link;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: CascaSpacing.space2,
      children: [
        link,
        icon(CascaIcons.chevronRight, colors.textMuted),
        Text(current, style: style?.copyWith(color: colors.text)),
      ],
    );
  }
}
