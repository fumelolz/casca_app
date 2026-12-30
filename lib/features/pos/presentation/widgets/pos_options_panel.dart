import 'dart:async';
import 'dart:math' as math;

import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_option_rows.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_optional_section.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_panel_product.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_quantity_stepper.dart';
import 'package:material_ui/material_ui.dart';

const Duration optionsScrollDuration = Duration(milliseconds: 250);

class ConfirmedOptions {
  const ConfirmedOptions(this.options, this.quantity);

  final LineOptions options;
  final double quantity;
}

Future<ConfirmedOptions?> showPosOptions(
  BuildContext context, {
  required PosCatalogItemModel item,
  required double unitPrice,
  double quantity = 1,
  LineOptions options = const LineOptions(),
  bool isEdit = false,
}) {
  return showCascaModal<ConfirmedOptions>(
    context: context,
    size: CascaModalSize.sm,
    position: CascaModalPosition.side,
    builder: (_) => PosOptionsPanel(
      item: item,
      unitPrice: unitPrice,
      quantity: quantity,
      options: options,
      isEdit: isEdit,
    ),
  );
}

class PosOptionsPanel extends StatefulWidget {
  const PosOptionsPanel({
    super.key,
    required this.item,
    required this.unitPrice,
    this.quantity = 1,
    this.options = const LineOptions(),
    this.isEdit = false,
  });

  final PosCatalogItemModel item;
  final double unitPrice;
  final double quantity;
  final LineOptions options;
  final bool isEdit;

  @override
  State<PosOptionsPanel> createState() => _PosOptionsPanelState();
}

class _PosOptionsPanelState extends State<PosOptionsPanel> {
  late final _groupKeys = {for (final group in _groups) group.id: GlobalKey()};
  late final _note = TextEditingController(text: widget.options.note);
  late bool _showNote = widget.options.note != null || _groups.isEmpty;
  late double _quantity = widget.quantity;
  late Map<String, int> _selected = _availableSelection();
  PosModifierGroupModel? _missing;

  List<PosModifierGroupModel> get _groups => widget.item.modifierGroups;

  Map<String, int> _availableSelection() {
    final available = {
      for (final group in _groups)
        for (final modifier in group.modifiers) modifier.id,
    };
    return {
      for (final modifier in widget.options.modifiers)
        if (available.contains(modifier.id)) modifier.id: modifier.quantity,
    };
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _select(PosModifierGroupModel group, Map<String, int> selected) {
    setState(() {
      _selected = selected;
      if (_missing?.id == group.id) _missing = null;
    });
  }

  double _setQuantity(double quantity) {
    if (!isValidQuantity(widget.item, quantity)) return _quantity;
    setState(() => _quantity = roundQuantity(quantity));
    return _quantity;
  }

  void _confirm() {
    final missing = missingGroup(_groups, _selected);
    if (missing != null) {
      setState(() => _missing = missing);
      final target = _groupKeys[missing.id]?.currentContext;
      if (target != null) {
        unawaited(
          Scrollable.ensureVisible(target, duration: optionsScrollDuration),
        );
      }
      return;
    }

    Navigator.of(context).pop(
      ConfirmedOptions(
        LineOptions(
          modifiers: selectedModifiers(_groups, _selected),
          note: normalizeNote(_note.text),
        ),
        _quantity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final extras = LineOptions(
      modifiers: selectedModifiers(_groups, _selected),
    );
    final total = estimateAmount(_quantity, widget.unitPrice + extras.total);

    return CascaModal(
      title: widget.isEdit ? 'Editar producto' : 'Agregar producto',
      actions: [
        Row(
          spacing: CascaSpacing.space3,
          children: [
            CascaQuantityStepper(
              value: _quantity,
              subject: item.displayName,
              decimals: item.allowsDecimalQuantity,
              onChanged: _setQuantity,
              onDecrease: () => _setQuantity(math.max(1, _quantity - 1)),
              onIncrease: () => _setQuantity(_quantity + 1),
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
          if (_groups.isNotEmpty)
            PosModifierGroups(
              groups: _groups,
              selected: _selected,
              keyFor: (group) => _groupKeys[group.id]!,
              missingId: _missing?.id,
              error: switch (_missing) {
                final group? => missingGroupMessage(group),
                null => null,
              },
              onChanged: _select,
            ),
          PosNoteField(
            controller: _note,
            open: _showNote,
            onOpen: () => setState(() => _showNote = true),
          ),
        ],
      ),
    );
  }
}
