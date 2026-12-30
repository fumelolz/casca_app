import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_option_rows.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:material_ui/material_ui.dart';

const double _headerHeight = 48;
const double _chevronSize = 16;

class PosOptionalSection extends StatelessWidget {
  const PosOptionalSection({
    super.key,
    required this.name,
    required this.hint,
    required this.summary,
    required this.extra,
    required this.open,
    required this.onToggle,
    required this.child,
  });

  final String name;
  final String hint;
  final String summary;
  final double extra;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: colors.textSecondary);
    final detail = summary.isEmpty ? hint : summary;
    final extraLabel = extra > 0 ? '+${formatShortMoney(extra)}' : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          label: [name, detail, ?extraLabel].join(', '),
          onTap: onToggle,
          excludeSemantics: true,
          child: CascaPressable(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _headerHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: CascaSpacing.space3,
                  vertical: CascaSpacing.space2,
                ),
                child: Row(
                  spacing: CascaSpacing.space3,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: textTheme.bodyMedium),
                          Text(
                            detail,
                            style: summary.isEmpty
                                ? muted
                                : muted?.copyWith(color: colors.primary),
                          ),
                        ],
                      ),
                    ),
                    if (extraLabel != null) Text(extraLabel, style: muted),
                    RotatedBox(
                      quarterTurns: open ? 2 : 0,
                      child: CascaIcon(
                        CascaIcons.chevronDown,
                        size: _chevronSize,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CascaSpacing.space3,
              0,
              CascaSpacing.space3,
              CascaSpacing.space3,
            ),
            child: child,
          ),
      ],
    );
  }
}

class PosOptionalBox extends StatelessWidget {
  const PosOptionalBox({super.key, required this.sections});

  final List<Widget> sections;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: CascaRadius.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, section) in sections.indexed) ...[
            if (index > 0) Divider(height: 1, color: colors.border),
            section,
          ],
        ],
      ),
    );
  }
}

class PosModifierGroups extends StatefulWidget {
  const PosModifierGroups({
    super.key,
    required this.groups,
    required this.selected,
    required this.onChanged,
    this.keyFor,
    this.missingId,
    this.error,
    this.compact = false,
    this.startOpen = false,
    this.spacing = CascaSpacing.space5,
  });

  final List<PosModifierGroupModel> groups;
  final Map<String, int> selected;
  final void Function(PosModifierGroupModel group, Map<String, int> selected)
  onChanged;
  final Key Function(PosModifierGroupModel group)? keyFor;
  final String? missingId;
  final String? error;
  final bool compact;
  final bool startOpen;
  final double spacing;

  @override
  State<PosModifierGroups> createState() => _PosModifierGroupsState();
}

class _PosModifierGroupsState extends State<PosModifierGroups> {
  late final _open = {
    if (widget.startOpen)
      for (final group in widget.groups) group.id,
  };

  void _toggle(PosModifierGroupModel group) => setState(
    () =>
        _open.contains(group.id) ? _open.remove(group.id) : _open.add(group.id),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: widget.spacing,
      children: [
        for (final section in groupSections(widget.groups))
          if (isOptional(section.first))
            PosOptionalBox(
              sections: [for (final group in section) _optional(group)],
            )
          else
            _field(section.single),
      ],
    );
  }

  Widget _field(PosModifierGroupModel group) => PosModifierGroupField(
    key: widget.keyFor?.call(group),
    group: group,
    compact: widget.compact,
    selected: widget.selected,
    error: widget.missingId == group.id ? widget.error : null,
    onChanged: (selected) => widget.onChanged(group, selected),
  );

  Widget _optional(PosModifierGroupModel group) {
    final chosen = selectedModifiers([group], widget.selected);

    return PosOptionalSection(
      name: group.name,
      hint: selectionLabel(group.minSelections, group.maxSelections),
      summary: [for (final modifier in chosen) modifier.label].join(', '),
      extra: LineOptions(modifiers: chosen).total,
      open: _open.contains(group.id),
      onToggle: () => _toggle(group),
      child: _field(group),
    );
  }
}
