import 'dart:math' as math;

import 'package:casca_app/features/products/data/models/modifier_group_model.dart';

const int maxModifiers = 50;
const int maxModifierNameLength = 80;

class ModifierDraft {
  const ModifierDraft({
    required this.name,
    this.id,
    this.price = 0,
    this.isActive = true,
  });

  final String? id;
  final String name;
  final double price;
  final bool isActive;
}

class ModifierGroupDraft {
  const ModifierGroupDraft({
    required this.name,
    required this.modifiers,
    this.internalName = '',
    this.minSelections = 0,
    this.maxSelections,
    this.allowRepeat = false,
    this.isActive = true,
  });

  final String name;
  final String internalName;
  final int minSelections;
  final int? maxSelections;
  final bool allowRepeat;
  final bool isActive;
  final List<ModifierDraft> modifiers;
}

String selectionLabel(int min, int? max) {
  if (min == 0) {
    return max == null || max == 1 ? 'Opcional' : 'Opcional, hasta $max';
  }
  if (max == min) return 'Elige $min';
  return max == null ? 'Elige al menos $min' : 'Elige de $min a $max';
}

String modifierNames(ModifierGroupModel group) => [
  for (final modifier in group.modifiers)
    if (modifier.isActive) modifier.name,
].join(', ');

String? modifierGroupProblem(ModifierGroupDraft draft) {
  final min = draft.minSelections;
  final max = draft.maxSelections;
  final requiredActive = draft.allowRepeat ? math.min(min, 1) : min;
  final active = draft.modifiers.where((modifier) => modifier.isActive).length;
  final names = [
    for (final modifier in draft.modifiers) modifier.name.trim().toLowerCase(),
  ];

  if (draft.name.trim().isEmpty) return 'Escribe el nombre del grupo.';
  if (names.isEmpty) return 'Agrega al menos una opción.';
  if (names.any((name) => name.isEmpty)) {
    return 'Escribe el nombre de cada opción.';
  }
  if (names.toSet().length != names.length) {
    return 'Hay opciones con el mismo nombre.';
  }
  if (max != null && max < 1) return 'El máximo debe ser al menos 1.';
  if (max != null && max < min) {
    return 'El máximo no puede ser menor que el mínimo.';
  }
  if (active < requiredActive) {
    return requiredActive == 1
        ? 'Necesitas al menos 1 opción activa.'
        : 'Necesitas al menos $requiredActive opciones activas.';
  }
  return null;
}

String? repeatedInternalName(
  ModifierGroupDraft draft,
  Iterable<ModifierGroupModel> others,
) {
  final internalName = draft.internalName.trim();
  final reference = internalName.isEmpty ? draft.name.trim() : internalName;
  return others
      .where(
        (group) => group.internalName.toLowerCase() == reference.toLowerCase(),
      )
      .firstOrNull
      ?.internalName;
}

Map<String, Object?> toModifierGroupRequest(
  ModifierGroupDraft draft, {
  required bool isEdit,
}) {
  final internalName = draft.internalName.trim();
  return {
    'name': draft.name.trim(),
    'internalName': internalName.isEmpty ? null : internalName,
    'minSelections': draft.minSelections,
    'maxSelections': draft.maxSelections,
    'allowRepeat': draft.allowRepeat,
    if (isEdit) 'isActive': draft.isActive,
    'modifiers': [
      for (final modifier in draft.modifiers)
        {
          'id': ?modifier.id,
          'name': modifier.name.trim(),
          'price': modifier.price,
          if (isEdit) 'isActive': modifier.isActive,
        },
    ],
  };
}

typedef SelectionLimits = ({int min, int? max, bool allowRepeat});

SelectionLimits selectionLimits({
  required bool multiple,
  required bool isRequired,
  required int? min,
  required int? max,
  required bool allowRepeat,
}) {
  if (!multiple) return (min: isRequired ? 1 : 0, max: 1, allowRepeat: false);
  return (
    min: isRequired ? math.max(1, min ?? 1) : 0,
    max: max,
    allowRepeat: allowRepeat,
  );
}
