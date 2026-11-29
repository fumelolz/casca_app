import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:casca_app/features/inventory_counts/domain/inventory_count_rules.dart';
import 'package:casca_app/shared/ui/casca_checkbox.dart';
import 'package:casca_app/shared/ui/casca_status_chip.dart';
import 'package:material_ui/material_ui.dart';

class CountStatusChip extends StatelessWidget {
  const CountStatusChip(this.status, {super.key});

  final InventoryCountStatus status;

  @override
  Widget build(BuildContext context) {
    return CascaStatusChip(
      label: inventoryCountStatusLabel(status),
      tone: switch (status) {
        InventoryCountStatus.inProgress => CascaChipTone.info,
        InventoryCountStatus.completed => CascaChipTone.success,
        InventoryCountStatus.cancelled ||
        InventoryCountStatus.unknown => CascaChipTone.neutral,
      },
    );
  }
}

class CountNotice extends StatelessWidget {
  const CountNotice(this.message, {super.key, this.tone = CascaChipTone.info});

  final String message;
  final CascaChipTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final (background, foreground) = switch (tone) {
      CascaChipTone.success => (colors.successSoft, colors.success),
      CascaChipTone.warning => (colors.warningSoft, colors.warning),
      CascaChipTone.danger => (colors.dangerSoft, colors.danger),
      CascaChipTone.info => (colors.infoSoft, colors.info),
      CascaChipTone.neutral => (colors.backgroundHover, colors.textSecondary),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(CascaSpacing.space3),
        decoration: BoxDecoration(
          color: background,
          borderRadius: CascaRadius.md,
        ),
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: foreground),
        ),
      ),
    );
  }
}

class CountOption extends StatelessWidget {
  const CountOption({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final change = onChanged;

    return InkWell(
      onTap: change == null ? null : () => change(!value),
      borderRadius: CascaRadius.md,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          CascaSpacing.space1,
          CascaSpacing.space1,
          CascaSpacing.space3,
          CascaSpacing.space3,
        ),
        decoration: BoxDecoration(
          color: value ? colors.primarySoft : null,
          borderRadius: CascaRadius.md,
          border: Border.all(color: value ? colors.primary : colors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CascaCheckbox(
              value: value,
              semanticLabel: title,
              onChanged: change,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: CascaSpacing.space3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: CascaSpacing.space1,
                  children: [
                    Text(title, style: textTheme.titleSmall),
                    Text(description, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CountField extends StatelessWidget {
  const CountField({
    super.key,
    required this.label,
    required this.child,
    this.hint,
  });

  final String label;
  final Widget child;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final help = hint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space1,
      children: [
        Text(label, style: textTheme.titleSmall),
        child,
        if (help != null) Text(help, style: textTheme.bodySmall),
      ],
    );
  }
}
