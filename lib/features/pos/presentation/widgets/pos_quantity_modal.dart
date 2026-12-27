import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

typedef WeighedQuantity = ({
  double quantity,
  double? metalPrice,
  double? customPrice,
});

class PosQuantityModal extends StatefulWidget {
  const PosQuantityModal({
    super.key,
    required this.item,
    this.canEditPrice = false,
  });

  final PosCatalogItemModel item;
  final bool canEditPrice;

  @override
  State<PosQuantityModal> createState() => _PosQuantityModalState();
}

class _PosQuantityModalState extends State<PosQuantityModal> {
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  final _amount = TextEditingController();
  final _metal = TextEditingController();
  late double? _metalPrice = widget.item.metalPrice;
  bool _quantityFromAmount = false;

  @override
  void initState() {
    super.initState();
    _useSuggestedPrice();
  }

  double? _read(TextEditingController controller, int decimals) {
    final typed = double.tryParse(controller.text);
    final value = typed == null ? null : roundTo(typed, decimals);
    return value != null && value > 0 ? value : null;
  }

  double? get _quantityValue => _read(_quantity, 3);

  double? get _priceValue => _read(_price, 2);

  bool get _metalMissing => widget.item.includesMetal && _metalPrice == null;

  double get _suggested => priceWithMetal(widget.item, _metalPrice);

  double? get _total {
    final quantity = _quantityValue;
    final price = _priceValue;
    return quantity == null || price == null
        ? null
        : estimateAmount(quantity, price);
  }

  bool get _canConfirm => _total != null && !_metalMissing;

  String _money(double? value) =>
      value == null ? '' : centsToText(toCents(value));

  void _showTotal() => setState(() => _amount.text = _money(_total));

  void _useSuggestedPrice() {
    _price.text = _metalMissing ? '' : _money(_suggested);
    _showTotal();
  }

  void _metalChanged(String _) {
    _metalPrice = _read(_metal, 2);
    _useSuggestedPrice();
  }

  void _quantityChanged(String _) {
    _quantityFromAmount = false;
    _showTotal();
  }

  void _amountChanged(String text) {
    final amount = double.tryParse(text) ?? 0;
    final quantity = _quantityValue;
    setState(() {
      if (widget.canEditPrice && quantity != null && !_quantityFromAmount) {
        _price.text = _money(priceForAmount(amount, quantity));
        return;
      }
      _quantityFromAmount = true;
      final needed = quantityForAmount(amount, _priceValue ?? 0);
      _quantity.text = needed == null
          ? ''
          : formatQuantity(needed).replaceAll(',', '');
    });
  }

  void _confirm() {
    final quantity = _quantityValue;
    final price = _priceValue;
    if (!_canConfirm || quantity == null || price == null) return;
    Navigator.of(context).pop((
      quantity: quantity,
      metalPrice: _metalPrice == widget.item.metalPrice ? null : _metalPrice,
      customPrice: toCents(price) == toCents(_suggested) ? null : price,
    ));
  }

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    _amount.dispose();
    _metal.dispose();
    super.dispose();
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    required ValueChanged<String> onChanged,
    required int decimals,
    String? prefix,
    String? suffix,
    String? help,
    bool autofocus = false,
    bool enabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        CascaInput(
          controller: controller,
          autofocus: autofocus,
          enabled: enabled,
          hintText: '0',
          prefixText: prefix,
          suffixText: suffix,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
              RegExp('^\\d*\\.?\\d{0,$decimals}'),
            ),
          ],
          onChanged: onChanged,
          onFieldSubmitted: (_) => _confirm(),
        ),
        if (help != null)
          Text(
            help,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.casca.textSecondary),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final unit = unitSymbol(item.unitOfMeasure);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.casca;
    final quantity = _quantityValue;
    final price = _priceValue;
    final metalPrice = _metalPrice;
    final total = _total;
    final adjustment = _metalMissing || price == null
        ? null
        : priceAdjustmentLabel(
            suggested: _suggested,
            price: price,
            quantity: quantity ?? 0,
            unit: unit,
          );
    final typedAmount = _read(_amount, 2);
    final detail = textTheme.bodySmall?.copyWith(color: colors.textSecondary);

    return CascaModal(
      title: item.displayName,
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        CascaButton(label: 'Agregar', onPressed: _canConfirm ? _confirm : null),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Precio sugerido', style: textTheme.titleSmall),
                    if (metalPrice != null)
                      Text(
                        'Plata ${formatMoney(metalPrice)} + base '
                        '${formatMoney(_suggested - metalPrice)}',
                        style: detail,
                      ),
                  ],
                ),
              ),
              Text(
                _metalMissing ? '--' : '${formatMoney(_suggested)} / $unit',
                style: textTheme.titleMedium,
              ),
            ],
          ),
          if (item.metalPriceMissing)
            _field(
              'Precio de la plata por gramo',
              _metal,
              onChanged: _metalChanged,
              decimals: 2,
              prefix: r'$',
              enabled: widget.canEditPrice,
              help: widget.canEditPrice ? 'Captura el precio de la plata.' : 'No hay precio de la plata registrado. Pide a un encargado que lo capture.',
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space3,
            children: [
              Expanded(
                child: _field(
                  quantityLabel(item),
                  _quantity,
                  onChanged: _quantityChanged,
                  decimals: 3,
                  suffix: unit,
                  help: quantity == null
                      ? null
                      : baseEquivalence(item, quantity),
                  autofocus: true,
                ),
              ),
              Expanded(
                child: _field(
                  'Precio de venta',
                  _price,
                  onChanged: (_) => _showTotal(),
                  decimals: 2,
                  prefix: r'$',
                  enabled: widget.canEditPrice && !_metalMissing,
                ),
              ),
            ],
          ),
          if (adjustment != null) ...[
            Text(
              adjustment,
              style: textTheme.bodySmall?.copyWith(color: colors.warning),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: CascaLink(
                label: 'Usar sugerido',
                onTap: _useSuggestedPrice,
              ),
            ),
          ],
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.primarySoft,
              borderRadius: CascaRadius.md,
            ),
            child: Padding(
              padding: const EdgeInsets.all(CascaSpacing.space4),
              child: _field(
                'Importe',
                _amount,
                onChanged: _amountChanged,
                decimals: 2,
                prefix: r'$',
                enabled: !_metalMissing,
                help: total == null
                    ? null
                    : typedAmount == total
                    ? '${formatQuantity(quantity!)} $unit × ${formatMoney(price!)}'
                    : 'Por redondeo se cobrarán ${formatMoney(total)}.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
