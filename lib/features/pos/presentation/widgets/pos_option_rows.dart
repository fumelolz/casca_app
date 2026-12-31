import 'package:casca_app/app/theme/casca_colors.dart';
import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_photo.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:casca_app/shared/ui/casca_quantity_stepper.dart';
import 'package:material_ui/material_ui.dart';

const double _optionHeight = 48;
const double _inlineHeight = 44;
const double _photoSize = 40;
const double _markSize = 18;
const double _markStroke = 1.5;

class PosNoteField extends StatelessWidget {
  const PosNoteField({
    super.key,
    required this.controller,
    required this.open,
    required this.onOpen,
  });

  final TextEditingController controller;
  final bool open;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    if (open) {
      return CascaField(
        label: 'Nota',
        child: CascaInput(
          controller: controller,
          hintText: 'Escribe un detalle de este producto',
          maxLength: noteMaxLength,
          lines: 2,
        ),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: CascaLink(
        label: 'Agregar nota',
        color: context.casca.textSecondary,
        onTap: onOpen,
      ),
    );
  }
}

class PosModifierGroupField extends StatelessWidget {
  const PosModifierGroupField({
    super.key,
    required this.group,
    required this.selected,
    required this.error,
    required this.onChanged,
    this.compact = false,
  });

  final PosModifierGroupModel group;
  final Map<String, int> selected;
  final String? error;
  final ValueChanged<Map<String, int>> onChanged;
  final bool compact;

  VoidCallback? _toggle(PosModifierModel modifier) =>
      canToggleModifier(group, selected, modifier.id)
      ? () => onChanged(toggleModifier(group, selected, modifier.id))
      : null;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final error = this.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        if (!isOptional(group))
          Text(groupTitle(group), style: textTheme.titleSmall),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: textTheme.bodySmall?.copyWith(color: colors.danger),
            ),
          ),
        if (compact && fitsInline(group))
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: CascaSpacing.space2,
              children: [
                for (final modifier in group.modifiers)
                  Expanded(
                    flex: inlineOptionWidth(group, modifier).round(),
                    child: _InlineOption(
                      name: modifier.name,
                      price: modifier.price,
                      onlyOne: choosesOnlyOne(group),
                      checked: selected.containsKey(modifier.id),
                      onTap: _toggle(modifier),
                    ),
                  ),
              ],
            ),
          )
        else
          for (final modifier in group.modifiers)
            if (canRepeat(group))
              PosCountedOptionRow(
                name: modifier.name,
                price: modifier.price,
                quantity: selected[modifier.id] ?? 0,
                canAdd: canAddModifier(group, selected),
                onChanged: (quantity) {
                  final next = setModifierQuantity(
                    group,
                    selected,
                    modifier.id,
                    quantity,
                  );
                  onChanged(next);
                  return next[modifier.id] ?? 0;
                },
              )
            else
              PosOptionRow(
                name: modifier.name,
                price: modifier.price,
                checked: selected.containsKey(modifier.id),
                onlyOne: choosesOnlyOne(group),
                onTap: _toggle(modifier),
              ),
      ],
    );
  }
}

class PosChoiceMark extends StatelessWidget {
  const PosChoiceMark({
    super.key,
    required this.onlyOne,
    required this.checked,
    this.onPrimary = false,
  });

  final bool onlyOne;
  final bool checked;
  final bool onPrimary;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final fill = onPrimary ? colors.onPrimary : colors.primary;

    return Container(
      width: _markSize,
      height: _markSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: checked && !onlyOne ? fill : colors.surface,
        shape: onlyOne ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: onlyOne
            ? null
            : BorderRadius.circular(CascaSpacing.space1),
        border: Border.all(
          color: checked ? fill : colors.textMuted,
          width: _markStroke,
        ),
      ),
      child: !checked
          ? null
          : onlyOne
          ? Container(
              width: CascaSpacing.space2,
              height: CascaSpacing.space2,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
            )
          : CascaIcon(
              CascaIcons.check,
              size: CascaSpacing.space3,
              color: onPrimary ? colors.primary : colors.onPrimary,
            ),
    );
  }
}

class _InlineOption extends StatelessWidget {
  const _InlineOption({
    required this.name,
    required this.price,
    required this.onlyOne,
    required this.checked,
    required this.onTap,
  });

  final String name;
  final double price;
  final bool onlyOne;
  final bool checked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final detail = _detail(price, null, '');

    return Semantics(
      checked: checked,
      inMutuallyExclusiveGroup: onlyOne,
      enabled: onTap != null,
      label: [name, if (detail.isNotEmpty) detail].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: CascaPressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: _inlineHeight),
          padding: const EdgeInsets.all(CascaSpacing.space2),
          decoration: BoxDecoration(
            color: checked ? colors.primary : colors.surface,
            border: Border.all(color: checked ? colors.primary : colors.border),
            borderRadius: CascaRadius.sm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: CascaSpacing.space1,
            children: [
              if (!onlyOne)
                PosChoiceMark(
                  onlyOne: false,
                  checked: checked,
                  onPrimary: checked,
                ),
              Flexible(
                child: Text(
                  [name, if (detail.isNotEmpty) detail].join(' '),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: checked
                        ? colors.onPrimary
                        : onTap == null
                        ? colors.textMuted
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.name,
    required this.detail,
    required this.chosen,
    this.leading,
    this.trailing,
    this.thumbnailPaths = const [],
    this.enabled = true,
    this.flat = false,
  });

  final String name;
  final String detail;
  final bool chosen;
  final Widget? leading;
  final Widget? trailing;
  final List<String> thumbnailPaths;
  final bool enabled;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(minHeight: _optionHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: CascaSpacing.space3,
        vertical: CascaSpacing.space2,
      ),
      decoration: flat ? null : posChoiceDecoration(colors, chosen: chosen),
      child: Row(
        spacing: CascaSpacing.space3,
        children: [
          ?leading,
          if (thumbnailPaths.isNotEmpty)
            PosPhoto(paths: thumbnailPaths, size: _photoSize),
          Expanded(
            child: Text(
              name,
              style: textTheme.bodyMedium?.copyWith(
                color: enabled ? null : colors.textMuted,
              ),
            ),
          ),
          if (detail.isNotEmpty)
            Text(
              detail,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ?trailing,
        ],
      ),
    );
  }
}

BoxDecoration posChoiceDecoration(CascaColors colors, {required bool chosen}) =>
    BoxDecoration(
      color: chosen ? colors.primarySoft : colors.surface,
      border: Border.all(color: chosen ? colors.primary : colors.border),
      borderRadius: CascaRadius.sm,
    );

String _detail(double price, String? note, String freeLabel) =>
    note ?? (price > 0 ? '+${formatShortMoney(price)}' : freeLabel);

class PosCountedOptionRow extends StatelessWidget {
  const PosCountedOptionRow({
    super.key,
    required this.name,
    required this.price,
    required this.quantity,
    required this.canAdd,
    required this.onChanged,
    this.thumbnailPaths = const [],
    this.note,
    this.freeLabel = '',
    this.flat = false,
  });

  final String name;
  final double price;
  final int quantity;
  final bool canAdd;
  final int Function(int quantity) onChanged;
  final List<String> thumbnailPaths;
  final String? note;
  final String freeLabel;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    return _OptionCard(
      name: name,
      detail: _detail(price, note, freeLabel),
      chosen: quantity > 0,
      thumbnailPaths: thumbnailPaths,
      enabled: note == null,
      flat: flat,
      trailing: CascaQuantityStepper(
        value: quantity.toDouble(),
        subject: name,
        onChanged: (typed) => onChanged(typed.toInt()).toDouble(),
        onDecrease: quantity == 0 ? null : () => onChanged(quantity - 1),
        onIncrease: canAdd ? () => onChanged(quantity + 1) : null,
      ),
    );
  }
}

class PosOptionRow extends StatelessWidget {
  const PosOptionRow({
    super.key,
    required this.name,
    required this.price,
    required this.checked,
    required this.onlyOne,
    required this.onTap,
    this.thumbnailPaths = const [],
    this.markAtEnd = false,
    this.note,
    this.freeLabel = '',
    this.flat = false,
  });

  final String name;
  final double price;
  final bool checked;
  final bool onlyOne;
  final VoidCallback? onTap;
  final List<String> thumbnailPaths;
  final bool markAtEnd;
  final String? note;
  final String freeLabel;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final detail = _detail(price, note, freeLabel);
    final mark = PosChoiceMark(onlyOne: onlyOne, checked: checked);

    return Semantics(
      checked: checked,
      inMutuallyExclusiveGroup: onlyOne,
      enabled: onTap != null,
      label: [name, if (detail.isNotEmpty) detail].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: CascaPressable(
        onTap: onTap,
        child: _OptionCard(
          name: name,
          detail: detail,
          chosen: checked,
          enabled: onTap != null,
          flat: flat,
          thumbnailPaths: thumbnailPaths,
          leading: markAtEnd ? null : mark,
          trailing: markAtEnd ? mark : null,
        ),
      ),
    );
  }
}
