import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:material_ui/material_ui.dart';

const double _labelLetterSpacing = 0.72;
const double _iconBoxSize = CascaSpacing.space8 + CascaSpacing.space2;
const double _stackBelowWidth = 480;

class CascaSettingsGroup extends StatelessWidget {
  const CascaSettingsGroup({super.key, required this.rows, this.label});

  final String? label;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final title = label;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        if (title != null)
          Text(
            title.toUpperCase(),
            semanticsLabel: title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.textMuted,
              fontSize: CascaFontSize.xs,
              fontWeight: CascaFontWeight.semibold,
              letterSpacing: _labelLetterSpacing,
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: CascaRadius.md,
            border: Border.all(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, color: colors.border),
                rows[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class CascaSettingsRow extends StatelessWidget {
  const CascaSettingsRow({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.trailing,
    this.footer,
    this.stackTrailing = false,
    this.onTap,
  });

  final String title;
  final String? description;
  final String? icon;
  final Widget? trailing;
  final Widget? footer;
  final bool stackTrailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final details = description;
    final asset = icon;
    final action = trailing;
    final below = footer;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: CascaSpacing.space1,
      children: [
        Text(title, style: textTheme.titleSmall),
        if (details != null)
          Text(
            details,
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ?below,
      ],
    );

    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: CascaSpacing.space4,
        vertical: CascaSpacing.space3,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              stackTrailing && constraints.maxWidth < _stackBelowWidth;
          final heading = Row(
            spacing: CascaSpacing.space3,
            children: [
              if (asset != null) _IconBox(asset),
              Expanded(child: text),
              if (action != null && !stacked) action,
            ],
          );
          if (!stacked || action == null) return heading;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space3,
            children: [heading, action],
          );
        },
      ),
    );
    final tap = onTap;
    if (tap == null) return row;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: CascaPressable(onTap: tap, child: row),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.asset);

  final String asset;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Container(
      width: _iconBoxSize,
      height: _iconBoxSize,
      decoration: BoxDecoration(
        color: colors.backgroundHover,
        borderRadius: CascaRadius.sm,
      ),
      child: Center(
        child: CascaIcon(
          asset,
          size: CascaSpacing.space5,
          color: colors.textSecondary,
        ),
      ),
    );
  }
}
