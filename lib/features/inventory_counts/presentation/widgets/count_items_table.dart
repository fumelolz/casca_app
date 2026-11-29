import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/features/inventory_counts/data/models/inventory_count_model.dart';
import 'package:casca_app/features/inventory_counts/domain/inventory_count_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/formatters/quantity_input_formatter.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
import 'package:material_ui/material_ui.dart';

const double _wideBreakpoint = 820;
const double _quantityWidth = 112;
const String _emptyValue = '—';

String _optional(double? value) {
  return value == null ? _emptyValue : formatQuantity(value);
}

class CountItemsTable extends StatelessWidget {
  const CountItemsTable({
    super.key,
    required this.items,
    required this.pending,
    required this.editable,
    required this.showExpected,
    required this.showFirstRound,
    required this.showLossReason,
    required this.focusNodeFor,
    required this.onChanged,
  });

  final List<InventoryCountItemModel> items;
  final PendingQuantities pending;
  final bool editable;
  final bool showExpected;
  final bool showFirstRound;
  final bool showLossReason;
  final FocusNode Function(String key) focusNodeFor;
  final void Function(InventoryCountItemModel item, double? quantity) onChanged;

  CascaTableColumn<InventoryCountItemModel> _text(
    String id,
    String header,
    String Function(InventoryCountItemModel item) value,
  ) {
    return CascaTableColumn(
      id: id,
      header: header,
      flex: 2,
      align: CascaTableAlign.end,
      cellBuilder: (context, item) =>
          Text(value(item), style: Theme.of(context).textTheme.bodyMedium),
    );
  }

  Widget _counted(BuildContext context, InventoryCountItemModel item) {
    if (!editable) {
      return Text(
        formatQuantity(item.countedQuantity),
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(fontWeight: CascaFontWeight.semibold),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space1),
      child: SizedBox(
        width: _quantityWidth,
        child: _QuantityField(
          key: ValueKey(item.key),
          value: countedOf(item, pending),
          subject: item.productName,
          focusNode: focusNodeFor(item.key),
          onChanged: (quantity) => onChanged(item, quantity),
        ),
      ),
    );
  }

  List<CascaTableColumn<InventoryCountItemModel>> _columns(bool wide) {
    return [
      CascaTableColumn(
        id: 'product',
        header: 'Producto',
        flex: wide ? 4 : 3,
        showOnCompact: true,
        cellBuilder: (context, item) => Padding(
          padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.productName,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: CascaFontWeight.medium),
              ),
              if (item.variantName case final variant?)
                Text(variant, style: Theme.of(context).textTheme.bodySmall),
              if (!wide && showExpected)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: CascaSpacing.space2,
                  children: [
                    Flexible(
                      child: Text(
                        'Existencia ${_optional(item.expectedQuantity)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    CountDifference(differenceOf(item, pending), small: true),
                  ],
                ),
              if (!wide && showFirstRound)
                Text(
                  '1ª vuelta ${_optional(item.firstRoundQuantity)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (!wide && showLossReason && differenceOf(item, pending) < 0)
                Text(
                  lossReasonLabel(item.lossReason),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
      if (wide) ...[
        CascaTableColumn(
          id: 'by',
          header: 'Contó',
          flex: 2,
          cellBuilder: (context, item) => Text(
            item.lastCountedByName ?? _emptyValue,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.casca.textSecondary),
          ),
        ),
        if (showExpected)
          _text(
            'expected',
            'Existencia',
            (item) => _optional(item.expectedQuantity),
          ),
        if (showFirstRound)
          _text(
            'firstRound',
            '1ª vuelta',
            (item) => _optional(item.firstRoundQuantity),
          ),
      ],
      CascaTableColumn(
        id: 'counted',
        header: 'Contado',
        flex: 2,
        align: CascaTableAlign.end,
        showOnCompact: true,
        cellBuilder: _counted,
      ),
      if (wide && showExpected)
        CascaTableColumn(
          id: 'difference',
          header: 'Diferencia',
          flex: 2,
          align: CascaTableAlign.end,
          cellBuilder: (context, item) =>
              CountDifference(differenceOf(item, pending)),
        ),
      if (wide && showLossReason)
        CascaTableColumn(
          id: 'reason',
          header: 'Motivo',
          flex: 3,
          cellBuilder: (context, item) => Text(
            differenceOf(item, pending) < 0
                ? lossReasonLabel(item.lossReason)
                : _emptyValue,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => CascaTable<InventoryCountItemModel>(
        columns: _columns(constraints.maxWidth >= _wideBreakpoint),
        rows: items,
        rowKey: (item) => item.key,
        pageSize: items.isEmpty ? 1 : items.length,
        emptyTitle: 'Aún no hay productos contados',
        emptyMessage: editable
            ? 'Escanea un código de barras o busca un producto para comenzar.'
            : null,
      ),
    );
  }
}

class CountDifference extends StatelessWidget {
  const CountDifference(this.value, {super.key, this.small = false});

  final double value;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final color = value == 0
        ? colors.textSecondary
        : value > 0
        ? colors.success
        : colors.danger;

    return Text(
      '${value > 0 ? '+' : ''}${formatQuantity(value)}',
      style: (small ? textTheme.labelMedium : textTheme.bodyMedium)?.copyWith(
        color: color,
        fontWeight: CascaFontWeight.semibold,
      ),
    );
  }
}

class _QuantityField extends StatefulWidget {
  const _QuantityField({
    super.key,
    required this.value,
    required this.subject,
    required this.focusNode,
    required this.onChanged,
  });

  final double? value;
  final String subject;
  final FocusNode focusNode;
  final ValueChanged<double?> onChanged;

  @override
  State<_QuantityField> createState() => _QuantityFieldState();
}

class _QuantityFieldState extends State<_QuantityField> {
  late final _controller = TextEditingController(text: _format(widget.value));

  static String _format(double? value) {
    return value == null ? '' : formatQuantity(value).replaceAll(',', '');
  }

  @override
  void didUpdateWidget(_QuantityField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || double.tryParse(_controller.text) == widget.value) {
        return;
      }
      _controller.text = _format(widget.value);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cantidad contada de ${widget.subject}',
      child: CascaInput(
        controller: _controller,
        focusNode: widget.focusNode,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.done,
        inputFormatters: [quantityInputFormatter],
        validator: (text) =>
            double.tryParse(text ?? '') == null ? 'Requerida' : null,
        onChanged: (text) => widget.onChanged(double.tryParse(text)),
      ),
    );
  }
}
