import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/products/data/models/modifier_group_model.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:material_ui/material_ui.dart';

class ModifierFields {
  ModifierFields([ModifierModel? modifier])
    : id = modifier?.id,
      isActive = modifier?.isActive ?? true,
      name = TextEditingController(text: modifier?.name),
      price = TextEditingController(
        text: modifier == null || modifier.price == 0
            ? ''
            : formatQuantity(modifier.price).replaceAll(',', ''),
      );

  final String? id;
  final TextEditingController name;
  final TextEditingController price;
  final FocusNode nameFocus = FocusNode();
  bool isActive;

  void dispose() {
    name.dispose();
    price.dispose();
    nameFocus.dispose();
  }
}

class ModifierGroupFields {
  ModifierGroupFields([this.group])
    : name = TextEditingController(text: group?.name),
      internalName = TextEditingController(
        text: (group?.hasInternalName ?? false) ? group?.internalName : null,
      ),
      showMore = group?.hasInternalName ?? false,
      isActive = group?.isActive ?? true,
      multiple = group?.maxSelections != 1,
      isRequired = (group?.minSelections ?? 0) > 0,
      allowRepeat = group?.allowRepeat ?? false,
      min = TextEditingController(
        text: switch (group?.minSelections) {
          final min? when min > 0 => '$min',
          _ => '1',
        },
      ),
      max = TextEditingController(
        text: switch (group?.maxSelections) {
          final max? when max != 1 => '$max',
          _ => '',
        },
      ),
      modifiers = [
        for (final modifier in group?.modifiers ?? const <ModifierModel>[])
          ModifierFields(modifier),
        if (group == null) ModifierFields(),
      ];

  final ModifierGroupModel? group;
  final TextEditingController name;
  final TextEditingController internalName;
  final TextEditingController min;
  final TextEditingController max;
  final List<ModifierFields> modifiers;
  bool showMore;
  bool isActive;
  bool multiple;
  bool isRequired;
  bool allowRepeat;

  SelectionLimits get limits => selectionLimits(
    multiple: multiple,
    isRequired: isRequired,
    min: int.tryParse(min.text),
    max: int.tryParse(max.text),
    allowRepeat: allowRepeat,
  );

  ModifierGroupDraft get draft {
    final limits = this.limits;
    return ModifierGroupDraft(
      name: name.text,
      internalName: internalName.text,
      minSelections: limits.min,
      maxSelections: limits.max,
      allowRepeat: limits.allowRepeat,
      isActive: isActive,
      modifiers: [
        for (final modifier in modifiers)
          ModifierDraft(
            id: modifier.id,
            name: modifier.name.text,
            price: parseAmount(modifier.price.text) ?? 0,
            isActive: modifier.isActive,
          ),
      ],
    );
  }

  PosModifierGroupModel get preview {
    final limits = this.limits;
    final title = name.text.trim();
    return PosModifierGroupModel(
      id: 'preview',
      name: title.isEmpty ? 'Opciones' : title,
      minSelections: limits.min,
      maxSelections: limits.max,
      allowRepeat: limits.allowRepeat,
      modifiers: [
        for (final modifier in modifiers)
          if (modifier.isActive && modifier.name.text.trim().isNotEmpty)
            PosModifierModel(
              id: '${identityHashCode(modifier)}',
              name: modifier.name.text.trim(),
              price: parseAmount(modifier.price.text) ?? 0,
            ),
      ],
    );
  }

  String? problem(Iterable<ModifierGroupModel> groups) {
    final draft = this.draft;
    final invalidPrice = modifiers.any(
      (modifier) => validateOptionalAmount(modifier.price.text) != null,
    );
    return modifierGroupProblem(draft) ??
        (invalidPrice ? 'Revisa los precios de las opciones.' : null) ??
        _repeatedNameProblem(draft, groups);
  }

  String? _repeatedNameProblem(
    ModifierGroupDraft draft,
    Iterable<ModifierGroupModel> groups,
  ) {
    final repeated = repeatedInternalName(
      draft,
      groups.where((other) => other.id != group?.id),
    );
    if (repeated == null) return null;
    showMore = true;
    final other = internalName.text.trim().isEmpty ? 'un' : 'otro';
    return 'Ya tienes un grupo «$repeated». Ponle $other nombre interno para distinguirlo.';
  }

  void dispose() {
    for (final controller in [name, internalName, min, max]) {
      controller.dispose();
    }
    for (final modifier in modifiers) {
      modifier.dispose();
    }
  }
}
