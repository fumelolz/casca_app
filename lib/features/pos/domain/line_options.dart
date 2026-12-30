import 'dart:math' as math;

import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';

const int noteMaxLength = 140;
const int maxRepeatedSelections = 99;

class LineModifier {
  const LineModifier({
    required this.id,
    required this.groupName,
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  final String id;
  final String groupName;
  final String name;
  final double price;
  final int quantity;

  String get label => formatCounted(quantity, name);
}

class LineOptions {
  const LineOptions({this.modifiers = const [], this.note});

  final List<LineModifier> modifiers;
  final String? note;

  bool get isEmpty => modifiers.isEmpty && note == null;

  double get total =>
      modifiers.fold(
        0,
        (cents, modifier) =>
            cents + (modifier.price * 100).round() * modifier.quantity,
      ) /
      100;

  List<String> get modifierIds => [
    for (final modifier in modifiers)
      for (var i = 0; i < modifier.quantity; i++) modifier.id,
  ];

  String get key {
    if (isEmpty) return '';
    final ids = modifierIds..sort();
    return '${ids.join(',')}#${note ?? ''}';
  }
}

bool requiresOptions(List<PosModifierGroupModel> groups) =>
    groups.any((group) => group.minSelections > 0);

String? normalizeNote(String note) {
  final text = note.trim();
  return text.isEmpty ? null : text;
}

String groupTitle(PosModifierGroupModel group) =>
    '${group.name} · ${selectionLabel(group.minSelections, group.maxSelections)}';

bool isOptional(PosModifierGroupModel group) => group.minSelections == 0;

List<List<PosModifierGroupModel>> groupSections(
  List<PosModifierGroupModel> groups,
) {
  final sections = <List<PosModifierGroupModel>>[];
  for (final group in groups) {
    final last = sections.lastOrNull;
    if (last != null && isOptional(group) && isOptional(last.first)) {
      last.add(group);
    } else {
      sections.add([group]);
    }
  }
  return sections;
}

const int _maxInlineOptions = 4;
const double _inlineWidth = 320;
const double _inlineGap = 8;
const double _inlinePadding = 24;
const double _inlineMarkWidth = 24;
const double _inlineCharacterWidth = 8;

bool choosesOnlyOne(PosModifierGroupModel group) => group.maxSelections == 1;

double inlineOptionWidth(
  PosModifierGroupModel group,
  PosModifierModel modifier,
) {
  final price = modifier.price > 0
      ? ' +${formatShortMoney(modifier.price)}'
      : '';
  return (modifier.name.length + price.length) * _inlineCharacterWidth +
      _inlinePadding +
      (choosesOnlyOne(group) ? 0 : _inlineMarkWidth);
}

bool fitsInline(PosModifierGroupModel group) {
  if (canRepeat(group) || group.modifiers.length > _maxInlineOptions) {
    return false;
  }
  final width = group.modifiers.fold(
    _inlineGap * (group.modifiers.length - 1),
    (total, modifier) => total + inlineOptionWidth(group, modifier),
  );
  return width <= _inlineWidth;
}

int _selectedIn(PosModifierGroupModel group, Map<String, int> selected) => group
    .modifiers
    .fold(0, (total, modifier) => total + (selected[modifier.id] ?? 0));

bool canRepeat(PosModifierGroupModel group) =>
    group.allowRepeat && group.maxSelections != 1;

bool canAddModifier(PosModifierGroupModel group, Map<String, int> selected) =>
    _selectedIn(group, selected) <
    (group.maxSelections ?? maxRepeatedSelections);

Map<String, int> setModifierQuantity(
  PosModifierGroupModel group,
  Map<String, int> selected,
  String modifierId,
  int quantity,
) {
  final others = {...selected}..remove(modifierId);
  final available =
      (group.maxSelections ?? maxRepeatedSelections) -
      _selectedIn(group, others);
  final accepted = math.min(quantity, available);
  return {...others, if (accepted > 0) modifierId: accepted};
}

bool canToggleModifier(
  PosModifierGroupModel group,
  Map<String, int> selected,
  String modifierId,
) {
  final max = group.maxSelections;
  return selected.containsKey(modifierId) ||
      max == null ||
      max == 1 ||
      _selectedIn(group, selected) < max;
}

Map<String, int> toggleModifier(
  PosModifierGroupModel group,
  Map<String, int> selected,
  String modifierId,
) {
  if (!canToggleModifier(group, selected, modifierId)) return selected;
  final onlyOne = group.maxSelections == 1;
  if (selected.containsKey(modifierId)) {
    return onlyOne && group.minSelections > 0
        ? selected
        : ({...selected}..remove(modifierId));
  }
  final replaced = {
    if (onlyOne)
      for (final modifier in group.modifiers) modifier.id,
  };
  return {
    ...{...selected}..removeWhere((id, _) => replaced.contains(id)),
    modifierId: 1,
  };
}

PosModifierGroupModel? missingGroup(
  List<PosModifierGroupModel> groups,
  Map<String, int> selected,
) => groups
    .where((group) => _selectedIn(group, selected) < group.minSelections)
    .firstOrNull;

String missingGroupMessage(PosModifierGroupModel group) =>
    group.minSelections == 1
    ? 'Elige una opción de ${group.name}'
    : 'Elige al menos ${group.minSelections} opciones de ${group.name}';

List<LineModifier> selectedModifiers(
  List<PosModifierGroupModel> groups,
  Map<String, int> selected,
) => [
  for (final group in groups)
    for (final modifier in group.modifiers)
      if (selected[modifier.id] case final quantity?)
        LineModifier(
          id: modifier.id,
          groupName: group.name,
          name: modifier.name,
          price: modifier.price,
          quantity: quantity,
        ),
];
