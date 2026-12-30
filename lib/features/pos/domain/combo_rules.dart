import 'dart:math' as math;

import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/sales/sale_combo.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';

const double maxCombos = 999;

class ComboSelection {
  const ComboSelection({
    required this.comboPartId,
    required this.sellableItemId,
    required this.name,
    this.extraPrice = 0,
    this.options = const LineOptions(),
  });

  final String comboPartId;
  final String sellableItemId;
  final String name;
  final double extraPrice;
  final LineOptions options;

  ComboSelection withNote(String? note) => ComboSelection(
    comboPartId: comboPartId,
    sellableItemId: sellableItemId,
    name: name,
    extraPrice: extraPrice,
    options: LineOptions(modifiers: options.modifiers, note: note),
  );

  String get key => '$comboPartId|$sellableItemId|${options.key}';
}

class ComboPiece {
  const ComboPiece({
    required this.key,
    required this.comboPartId,
    required this.choice,
    this.modifiers = const {},
  });

  final int key;
  final String comboPartId;
  final PosComboChoiceModel choice;
  final Map<String, int> modifiers;

  ComboPiece copyWith({required Map<String, int> modifiers}) {
    return ComboPiece(
      key: key,
      comboPartId: comboPartId,
      choice: choice,
      modifiers: modifiers,
    );
  }
}

typedef MissingComboChoice = ({
  String comboPartId,
  int? pieceKey,
  String? groupId,
  String message,
});

bool isFixedPart(PosComboPartModel part) =>
    part.isRequired && part.choices.length == 1;

bool needsComboPanel(PosComboModel combo) => combo.parts.any(
  (part) =>
      !isFixedPart(part) ||
      part.choices.any((choice) => choice.modifierGroups.isNotEmpty),
);

String partTitle(PosComboPartModel part) {
  final hint = selectionLabel(
    part.isRequired ? part.quantity : 0,
    part.quantity,
  );
  final repeatsProduct =
      part.choices.length == 1 && part.choices.single.name == part.name;
  return repeatsProduct ? hint : '${part.name} · $hint';
}

String fixedPartName(PosComboPartModel part) {
  final name = part.choices.single.name;
  return part.quantity > 1 ? '${part.quantity} × $name' : name;
}

({String summary, double extra}) chosenSummary(
  PosComboPartModel part,
  List<ComboPiece> pieces,
) {
  final names = [
    for (final choice in part.choices)
      if (piecesOf(pieces, part.id, choice.sellableItemId).length
          case final count when count > 0)
        formatCounted(count, choice.name),
  ];
  final extra = piecesOf(pieces, part.id).fold(
    0.0,
    (total, piece) =>
        total +
        piece.choice.extraPrice +
        LineOptions(
          modifiers: selectedModifiers(
            piece.choice.modifierGroups,
            piece.modifiers,
          ),
        ).total,
  );
  return (summary: names.join(', '), extra: extra);
}

List<ComboPiece> piecesOf(
  List<ComboPiece> pieces,
  String comboPartId, [
  String? sellableItemId,
]) => [
  for (final piece in pieces)
    if (piece.comboPartId == comboPartId &&
        (sellableItemId == null ||
            piece.choice.sellableItemId == sellableItemId))
      piece,
];

bool _hasStockFor(PosComboChoiceModel choice, List<ComboPiece> pieces) {
  final available = choice.availableQuantity;
  if (available == null) return true;
  final used = pieces.where(
    (piece) => piece.choice.sellableItemId == choice.sellableItemId,
  );
  return used.length < available;
}

bool canAddPiece(
  PosComboPartModel part,
  PosComboChoiceModel choice,
  List<ComboPiece> pieces,
) =>
    piecesOf(pieces, part.id).length < part.quantity &&
    _hasStockFor(choice, pieces);

List<ComboPiece> _withPiece(
  List<ComboPiece> pieces,
  String comboPartId,
  PosComboChoiceModel choice, {
  Map<String, int> modifiers = const {},
}) {
  final last = pieces.fold(0, (highest, piece) => math.max(highest, piece.key));
  return [
    ...pieces,
    ComboPiece(
      key: last + 1,
      comboPartId: comboPartId,
      choice: choice,
      modifiers: modifiers,
    ),
  ];
}

List<ComboPiece> addPiece(
  PosComboPartModel part,
  PosComboChoiceModel choice,
  List<ComboPiece> pieces,
) {
  if (!canAddPiece(part, choice, pieces)) return pieces;
  return _withPiece(pieces, part.id, choice);
}

List<ComboPiece> removePiece(
  PosComboPartModel part,
  PosComboChoiceModel choice,
  List<ComboPiece> pieces,
) {
  final last = piecesOf(pieces, part.id, choice.sellableItemId).lastOrNull;
  return [
    for (final piece in pieces)
      if (piece != last) piece,
  ];
}

List<ComboPiece> setPieceCount(
  PosComboPartModel part,
  PosComboChoiceModel choice,
  List<ComboPiece> pieces,
  int count,
) {
  var next = pieces;
  int current() => piecesOf(next, part.id, choice.sellableItemId).length;
  while (current() > count) {
    next = removePiece(part, choice, next);
  }
  while (current() < count && canAddPiece(part, choice, next)) {
    next = addPiece(part, choice, next);
  }
  return next;
}

List<ComboPiece> togglePiece(
  PosComboPartModel part,
  PosComboChoiceModel choice,
  List<ComboPiece> pieces,
) {
  if (piecesOf(pieces, part.id, choice.sellableItemId).isNotEmpty) {
    return part.isRequired ? pieces : removePiece(part, choice, pieces);
  }
  final others = [
    for (final piece in pieces)
      if (piece.comboPartId != part.id) piece,
  ];
  return _hasStockFor(choice, others)
      ? _withPiece(others, part.id, choice)
      : pieces;
}

Map<String, int> _availableModifiers(
  PosComboChoiceModel choice,
  List<LineModifier> modifiers,
) {
  final available = {
    for (final group in choice.modifierGroups)
      for (final modifier in group.modifiers) modifier.id,
  };
  return {
    for (final modifier in modifiers)
      if (available.contains(modifier.id)) modifier.id: modifier.quantity,
  };
}

List<ComboPiece> initialPieces(
  PosComboModel combo, [
  List<ComboSelection> selections = const [],
]) {
  var pieces = const <ComboPiece>[];
  for (final part in combo.parts) {
    final saved = selections
        .where((selection) => selection.comboPartId == part.id)
        .take(part.quantity);
    for (final selection in saved) {
      final choice = part.choices
          .where((choice) => choice.sellableItemId == selection.sellableItemId)
          .firstOrNull;
      if (choice == null) continue;
      if (!isFixedPart(part) && !canAddPiece(part, choice, pieces)) continue;
      pieces = _withPiece(
        pieces,
        part.id,
        choice,
        modifiers: _availableModifiers(choice, selection.options.modifiers),
      );
    }
    if (!isFixedPart(part)) continue;
    while (piecesOf(pieces, part.id).length < part.quantity) {
      pieces = _withPiece(pieces, part.id, part.choices.single);
    }
  }
  return pieces;
}

MissingComboChoice? missingChoice(
  PosComboModel combo,
  List<ComboPiece> pieces,
) {
  for (final part in combo.parts) {
    final chosen = piecesOf(pieces, part.id);
    if (part.isRequired && chosen.length < part.quantity) {
      return (
        comboPartId: part.id,
        pieceKey: null,
        groupId: null,
        message: part.quantity == 1
            ? 'Elige una opción de ${part.name}'
            : 'Elige ${part.quantity} de ${part.name}',
      );
    }
    for (final piece in chosen) {
      final group = missingGroup(piece.choice.modifierGroups, piece.modifiers);
      if (group == null) continue;
      return (
        comboPartId: part.id,
        pieceKey: piece.key,
        groupId: group.id,
        message: missingGroupMessage(group),
      );
    }
  }
  return null;
}

List<ComboSelection> comboSelections(
  PosComboModel combo,
  List<ComboPiece> pieces, [
  String note = '',
]) {
  final selections = [
    for (final part in combo.parts)
      for (final choice in part.choices)
        for (final piece in piecesOf(pieces, part.id, choice.sellableItemId))
          ComboSelection(
            comboPartId: part.id,
            sellableItemId: choice.sellableItemId,
            name: choice.name,
            extraPrice: choice.extraPrice,
            options: LineOptions(
              modifiers: selectedModifiers(
                choice.modifierGroups,
                piece.modifiers,
              ),
            ),
          ),
  ];
  final firstKey = selections.firstOrNull?.key;
  return [
    for (final selection in selections)
      selection.key == firstKey
          ? selection.withNote(normalizeNote(note))
          : selection,
  ];
}

String comboNote(List<ComboSelection> selections) =>
    selections
        .map((selection) => selection.options.note)
        .nonNulls
        .firstOrNull ??
    '';

double comboExtrasTotal(List<ComboSelection> selections) =>
    selections.fold(
      0,
      (cents, selection) =>
          cents +
          (selection.extraPrice * 100).round() +
          (selection.options.total * 100).round(),
    ) /
    100;

String comboSelectionsKey(List<ComboSelection> selections) =>
    ([for (final selection in selections) selection.key]..sort()).join('&');

List<ComboPieceSummary> selectionPieces(List<ComboSelection> selections) {
  final counts = <String, int>{};
  final first = <String, ComboSelection>{};
  for (final selection in selections) {
    counts.update(selection.key, (count) => count + 1, ifAbsent: () => 1);
    first.putIfAbsent(selection.key, () => selection);
  }
  return [
    for (final MapEntry(:key, value: selection) in first.entries)
      ComboPieceSummary(
        name: selection.name,
        quantity: counts[key]!,
        extraPrice: selection.extraPrice,
        note: selection.options.note,
        modifiers: [
          for (final modifier in selection.options.modifiers)
            TicketModifier(
              name: modifier.name,
              price: modifier.price,
              quantity: modifier.quantity,
            ),
        ],
      ),
  ];
}

int comboPieceCount(List<ComboSelection> selections, String sellableItemId) =>
    selections
        .where((selection) => selection.sellableItemId == sellableItemId)
        .length;
