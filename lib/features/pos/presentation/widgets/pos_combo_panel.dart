import 'dart:async';
import 'dart:math' as math;

import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/combo_rules.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_option_rows.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_optional_section.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_options_panel.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_panel_product.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_photo.dart';
import 'package:casca_app/features/products/domain/modifier_group_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_quantity_stepper.dart';
import 'package:material_ui/material_ui.dart';

const double _photoSize = 48;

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
  final Set<String> _open = {};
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
      setState(() {
        _missing = missing;
        _open.add(missing.comboPartId);
      });
      final target = missing.groupId == null
          ? missing.comboPartId
          : '${missing.pieceKey}-${missing.groupId}';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final context = _keys[target]?.currentContext;
        if (context == null) return;
        unawaited(
          Scrollable.ensureVisible(context, duration: optionsScrollDuration),
        );
      });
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
          PosPanelProduct(item: item, price: widget.unitPrice),
          for (final part in _combo.parts)
            if (!part.isRequired)
              _optionalPart(part)
            else ...[
              Divider(height: 1, color: context.casca.border),
              if (isFixedPart(part)) _fixedPart(part) else _part(part),
            ],
          PosNoteField(
            controller: _note,
            open: _noteOpen,
            onOpen: () => setState(() => _noteOpen = true),
          ),
        ],
      ),
    );
  }

  Widget _fixedPart(PosComboPartModel part) {
    final textTheme = Theme.of(context).textTheme;
    final choice = part.choices.single;

    return Column(
      key: _keyFor(part.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space3,
      children: [
        Row(
          spacing: CascaSpacing.space3,
          children: [
            if (choice.thumbnailPaths.isNotEmpty)
              PosPhoto(paths: choice.thumbnailPaths, size: _photoSize),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(fixedPartName(part), style: textTheme.titleSmall),
                  Text(
                    choice.isSoldOut ? 'Agotado' : 'Incluido en el combo',
                    style: textTheme.bodySmall?.copyWith(
                      color: context.casca.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ..._details(part, choice),
      ],
    );
  }

  Widget _optionalPart(PosComboPartModel part) {
    final (:summary, :extra) = chosenSummary(part, _pieces);

    return PosOptionalBox(
      key: _keyFor(part.id),
      sections: [
        PosOptionalSection(
          name: part.name,
          hint: selectionLabel(0, part.quantity),
          summary: summary,
          extra: extra,
          open: _open.contains(part.id),
          onToggle: () => setState(
            () => _open.contains(part.id)
                ? _open.remove(part.id)
                : _open.add(part.id),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CascaSpacing.space2,
            children: _choices(part),
          ),
        ),
      ],
    );
  }

  Widget _part(PosComboPartModel part) {
    final textTheme = Theme.of(context).textTheme;
    final missing = _missing;

    return Column(
      key: _keyFor(part.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        Text(partTitle(part), style: textTheme.titleSmall),
        if (missing != null &&
            missing.comboPartId == part.id &&
            missing.pieceKey == null)
          Semantics(
            liveRegion: true,
            child: Text(
              missing.message,
              style: textTheme.bodySmall?.copyWith(color: context.casca.danger),
            ),
          ),
        ..._choices(part),
      ],
    );
  }

  List<Widget> _choices(PosComboPartModel part) => [
    for (final choice in part.choices)
      choice.modifierGroups.isEmpty
          ? _choice(part, choice)
          : _nestedChoice(part, choice),
  ];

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
        thumbnailPaths: choice.thumbnailPaths,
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
      thumbnailPaths: choice.thumbnailPaths,
      markAtEnd: true,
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
            bottom: isFixedPart(part) ? 0 : CascaSpacing.space3,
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
              PosModifierGroups(
                groups: choice.modifierGroups,
                compact: true,
                spacing: CascaSpacing.space3,
                selected: piece.modifiers,
                keyFor: (group) => _keyFor('${piece.key}-${group.id}'),
                missingId: missing?.pieceKey == piece.key
                    ? missing?.groupId
                    : null,
                error: missing?.message,
                onChanged: (_, selected) =>
                    _setModifiers(part, piece, selected),
              ),
            ],
          ),
        ),
    ];
  }
}
