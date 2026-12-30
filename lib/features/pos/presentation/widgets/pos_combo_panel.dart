import 'dart:async';
import 'dart:math' as math;

import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/combo_rules.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_option_rows.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_options_panel.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_panel_product.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_quantity_stepper.dart';
import 'package:material_ui/material_ui.dart';

class ConfirmedCombo {
  const ConfirmedCombo(this.selections, this.quantity);

  final List<ComboSelection> selections;
  final double quantity;
}

Future<ConfirmedCombo?> showPosCombo(
  BuildContext context, {
  required PosCatalogItemModel item,
  required double unitPrice,
  double quantity = 1,
  List<ComboSelection> selections = const [],
  bool isEdit = false,
}) {
  return showCascaModal<ConfirmedCombo>(
    context: context,
    size: CascaModalSize.sm,
    position: CascaModalPosition.side,
    builder: (_) => PosComboPanel(
      item: item,
      unitPrice: unitPrice,
      quantity: quantity,
      selections: selections,
      isEdit: isEdit,
    ),
  );
}

class PosComboPanel extends StatefulWidget {
  const PosComboPanel({
    super.key,
    required this.item,
    required this.unitPrice,
    this.quantity = 1,
    this.selections = const [],
    this.isEdit = false,
  });

  final PosCatalogItemModel item;
  final double unitPrice;
  final double quantity;
  final List<ComboSelection> selections;
  final bool isEdit;

  @override
  State<PosComboPanel> createState() => _PosComboPanelState();
}

class _PosComboPanelState extends State<PosComboPanel> {
  final Map<String, GlobalKey> _keys = {};
  late List<ComboPiece> _pieces = initialPieces(_combo, widget.selections);
  late final _note = TextEditingController(text: comboNote(widget.selections));
  late bool _noteOpen = _note.text.isNotEmpty;
  late double _quantity = widget.quantity;
  MissingComboChoice? _missing;

  PosComboModel get _combo => widget.item.combo!;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  void _change(PosComboPartModel part, List<ComboPiece> pieces) {
    setState(() {
      _pieces = pieces;
      if (_missing?.comboPartId == part.id) _missing = null;
    });
  }

  void _setModifiers(
    PosComboPartModel part,
    ComboPiece piece,
    Map<String, int> modifiers,
  ) => _change(part, [
    for (final current in _pieces)
      current.key == piece.key
          ? current.copyWith(modifiers: modifiers)
          : current,
  ]);

  double _setQuantity(double quantity) {
    if (!isValidQuantity(widget.item, quantity)) return _quantity;
    setState(() => _quantity = math.min(maxCombos, quantity));
    return _quantity;
  }

  void _confirm() {
    final missing = missingChoice(_combo, _pieces);
    if (missing != null) {
      setState(() => _missing = missing);
      final target = missing.groupId == null
          ? missing.comboPartId
          : '${missing.pieceKey}-${missing.groupId}';
      final context = _keys[target]?.currentContext;
      if (context != null) {
        unawaited(
          Scrollable.ensureVisible(context, duration: optionsScrollDuration),
        );
      }
      return;
    }
    Navigator.of(context).pop(
      ConfirmedCombo(comboSelections(_combo, _pieces, _note.text), _quantity),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final extras = comboExtrasTotal(comboSelections(_combo, _pieces));
    final total = estimateAmount(_quantity, widget.unitPrice + extras);

    return CascaModal(
      title: widget.isEdit ? 'Editar combo' : 'Agregar combo',
      actions: [
        Row(
          spacing: CascaSpacing.space3,
          children: [
            CascaQuantityStepper(
              value: _quantity,
              subject: item.displayName,
              onChanged: _setQuantity,
              onDecrease: () => _setQuantity(math.max(1, _quantity - 1)),
              onIncrease: _quantity < maxCombos
                  ? () => _setQuantity(_quantity + 1)
                  : null,
            ),
            Expanded(
              child: CascaButton(
                label:
                    '${widget.isEdit ? 'Guardar' : 'Agregar'} · ${formatShortMoney(total)}',
                size: CascaButtonSize.lg,
                fullWidth: true,
                onPressed: _confirm,
              ),
            ),
          ],
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space5,
        children: [
          PosPanelProduct(
            item: item,
            price: widget.unitPrice,
            included: includedLabel(_combo),
          ),
          for (final part in _combo.parts)
            if (!isFixedPart(part) ||
                part.choices.single.modifierGroups.isNotEmpty)
              _part(part),
          PosNoteField(
            controller: _note,
            open: _noteOpen,
            onOpen: () => setState(() => _noteOpen = true),
          ),
        ],
      ),
    );
  }

  Widget _part(PosComboPartModel part) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final missing = _missing;

    return Column(
      key: _keyFor(part.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        if (!isFixedPart(part))
          Text(partTitle(part), style: textTheme.titleSmall)
        else if (part.quantity == 1)
          Text(part.choices.single.name, style: textTheme.titleSmall),
        if (missing != null &&
            missing.comboPartId == part.id &&
            missing.pieceKey == null)
          Semantics(
            liveRegion: true,
            child: Text(
              missing.message,
              style: textTheme.bodySmall?.copyWith(color: colors.danger),
            ),
          ),
        for (final choice in part.choices) ...[
          if (isFixedPart(part))
            ..._details(part, choice)
          else if (choice.modifierGroups.isEmpty)
            _choice(part, choice)
          else
            _nestedChoice(part, choice),
        ],
      ],
    );
  }

  Widget _nestedChoice(PosComboPartModel part, PosComboChoiceModel choice) {
    final colors = context.casca;
    final chosen = piecesOf(_pieces, part.id, choice.sellableItemId).isNotEmpty;

    return Container(
      decoration: posChoiceDecoration(colors, chosen: chosen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _choice(part, choice, flat: true),
          for (final detail in _details(part, choice))
            Padding(
              key: detail.key,
              padding: const EdgeInsets.symmetric(
                horizontal: CascaSpacing.space3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: CascaSpacing.space3,
                children: [
                  Divider(height: 1, color: colors.border),
                  detail,
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _choice(
    PosComboPartModel part,
    PosComboChoiceModel choice, {
    bool flat = false,
  }) {
    final note = choice.isSoldOut ? 'Agotado' : null;
    final count = piecesOf(_pieces, part.id, choice.sellableItemId).length;

    if (part.quantity > 1) {
      return PosCountedOptionRow(
        name: choice.name,
        note: note,
        flat: flat,
        freeLabel: 'Incluido',
        price: choice.extraPrice,
        quantity: count,
        canAdd: canAddPiece(part, choice, _pieces),
        onChanged: (quantity) {
          final next = setPieceCount(part, choice, _pieces, quantity);
          _change(part, next);
          return piecesOf(next, part.id, choice.sellableItemId).length;
        },
      );
    }
    return PosOptionRow(
      name: choice.name,
      price: choice.extraPrice,
      note: note,
      freeLabel: 'Incluido',
      checked: count > 0,
      onlyOne: true,
      flat: flat,
      onTap: choice.isSoldOut
          ? null
          : () => _change(part, togglePiece(part, choice, _pieces)),
    );
  }

  List<Widget> _details(PosComboPartModel part, PosComboChoiceModel choice) {
    if (choice.modifierGroups.isEmpty) return const [];
    final shown = piecesOf(_pieces, part.id, choice.sellableItemId);
    final missing = _missing;

    return [
      for (final (index, piece) in shown.indexed)
        Padding(
          key: ValueKey('combo-piece-${piece.key}'),
          padding: EdgeInsets.only(
            bottom: isFixedPart(part)
                ? CascaSpacing.space2
                : CascaSpacing.space3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CascaSpacing.space3,
            children: [
              if (shown.length > 1)
                Text(
                  '${choice.name} ${index + 1}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              for (final group in choice.modifierGroups)
                PosModifierGroupField(
                  key: _keyFor('${piece.key}-${group.id}'),
                  group: group,
                  compact: true,
                  selected: piece.modifiers,
                  error:
                      missing?.pieceKey == piece.key &&
                          missing?.groupId == group.id
                      ? missing?.message
                      : null,
                  onChanged: (selected) => _setModifiers(part, piece, selected),
                ),
            ],
          ),
        ),
    ];
  }
}
