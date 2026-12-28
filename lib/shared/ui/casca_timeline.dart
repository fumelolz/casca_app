import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/formatters/date_formatters.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:material_ui/material_ui.dart';

const double _iconSize = 18;
const double _railWidth = 24;
const double _lineWidth = 2;
const double _stackedBelow = 420;

class CascaTimelineEntry {
  const CascaTimelineEntry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.occurredAt,
    this.danger = false,
    this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final DateTime occurredAt;
  final bool danger;
  final VoidCallback? onTap;
}

class CascaTimelineCard extends StatelessWidget {
  const CascaTimelineCard({
    super.key,
    this.title = 'Historial',
    this.entries = const [],
    this.content,
    this.footer,
  });

  final String title;
  final List<CascaTimelineEntry> entries;
  final Widget? content;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return CascaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Row(
            spacing: CascaSpacing.space2,
            children: [
              CascaIcon(CascaIcons.clock, size: _iconSize),
              Flexible(child: Text(title, style: textTheme.titleMedium)),
            ],
          ),
          ?content,
          if (entries.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, entry) in entries.indexed)
                  _TimelineEntry(
                    entry: entry,
                    isLast: index == entries.length - 1,
                  ),
              ],
            ),
          ?footer,
        ],
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({required this.entry, required this.isLast});

  final CascaTimelineEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodySmall?.copyWith(
      color: colors.textSecondary,
    );
    final iconColor = entry.danger ? colors.danger : colors.primary;

    final onTap = entry.onTap;

    final content = Stack(
      children: [
        if (!isLast)
          Positioned(
            left: (_railWidth - _lineWidth) / 2,
            top: _iconSize + CascaSpacing.space1,
            bottom: CascaSpacing.space1,
            child: Container(width: _lineWidth, color: colors.border),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : CascaSpacing.space4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space3,
            children: [
              SizedBox(
                width: _railWidth,
                child: Center(
                  child: CascaIcon(
                    entry.icon,
                    size: _iconSize,
                    color: iconColor,
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final texts = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.title, style: textTheme.bodyMedium),
                        if (entry.subtitle.isNotEmpty)
                          Text(entry.subtitle, style: secondary),
                      ],
                    );
                    final date = Text(
                      formatRelativeDateTime(entry.occurredAt),
                      style: secondary,
                    );
                    if (constraints.maxWidth < _stackedBelow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: CascaSpacing.space1,
                        children: [texts, date],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: CascaSpacing.space3,
                      children: [
                        Expanded(child: texts),
                        date,
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (onTap == null) return content;
    return Semantics(
      button: true,
      child: CascaPressable(onTap: onTap, child: content),
    );
  }
}
