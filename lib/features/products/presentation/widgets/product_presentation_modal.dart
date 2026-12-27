import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/products/data/models/product_detail_model.dart';
import 'package:casca_app/features/products/data/product_repository.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/features/products/domain/product_presentation_rules.dart';
import 'package:casca_app/features/products/presentation/providers/product_detail_providers.dart';
import 'package:casca_app/features/products/presentation/widgets/product_choice_tile.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_fields.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_barcode_scanner.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_delete_modal.dart';
import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const _maxBarcodeLength = 50;

class ProductPresentationModal extends ConsumerStatefulWidget {
  const ProductPresentationModal({
    super.key,
    required this.product,
    required this.variantId,
  });

  final ProductDetailModel product;
  final String variantId;

  @override
  ConsumerState<ProductPresentationModal> createState() =>
      _ProductPresentationModalState();
}

class _ProductPresentationModalState
    extends ConsumerState<ProductPresentationModal> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _currentName = TextEditingController();
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  final _barcode = TextEditingController();
  bool _showBarcode = false;
  PresentationSize? _size;
  ProductUnit _unit = ProductUnit.piece;
  late String _containsId = _base?.id ?? '';

  List<ProductSaleUnitModel> get _units => widget.product.saleUnits;
  ProductSaleUnitModel? get _base => baseUnitOf(_units);
  String get _baseName => _base == null ? 'Pieza' : presentationName(_base!);
  bool get _baseHasName => _base?.name?.trim().isNotEmpty ?? false;
  bool get _loose => _size == PresentationSize.smaller;
  bool get _measuredDifferently =>
      !_loose && isMeasuredDifferently(_unit.code, _base);
  String get _baseSymbol => unitSymbolOf(_base?.unitOfMeasure ?? 0);

  String? _text(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  String? get _currentBaseName =>
      _baseHasName ? _baseName : _text(_currentName);

  List<ProductSaleUnitModel> get _containable => [
    for (final unit in [
      ..._units,
    ]..sort((a, b) => a.conversionFactor.compareTo(b.conversionFactor)))
      if (unit.unitOfMeasure == (_base?.unitOfMeasure ?? 0)) unit,
  ];

  ProductSaleUnitModel? get _contains {
    for (final unit in _units) {
      if (unit.id == _containsId) return unit;
    }
    return _base;
  }

  @override
  void initState() {
    super.initState();
    for (final controller in [_name, _currentName, _quantity]) {
      controller.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final controller in [
      _name,
      _currentName,
      _quantity,
      _price,
      _barcode,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _validQuantity(double? quantity) => _measuredDifferently
      ? quantity != null && quantity > 0
      : isWholeQuantityAboveOne(quantity);

  double _factorFor(double quantity) => _measuredDifferently
      ? quantity
      : largerPresentationFactor(quantity, _contains?.conversionFactor ?? 1);

  String? get _equation {
    final quantity = parseAmount(_quantity.text);
    final name = _text(_name);
    if (name == null || !_validQuantity(quantity)) return null;
    final amount = formatQuantity(quantity!);
    if (_loose) {
      final current = _currentBaseName;
      return current == null ? null : '1 $current = $amount $name';
    }
    if (!_measuredDifferently) {
      final containsName = _contains == null
          ? _baseName
          : presentationName(_contains!);
      return '1 $name = $amount $containsName';
    }
    if (_unit == ProductUnit.piece) return '1 $name = $amount $_baseSymbol';
    return '1 ${_unit.symbol} ≈ $amount $_baseName';
  }

  String? get _warning {
    final quantity = parseAmount(_quantity.text);
    if (!_validQuantity(quantity)) return null;
    if (_loose) {
      final name = _text(_name) ?? 'la nueva presentación';
      final stock = widget.product.stock;
      final current = _currentBaseName;
      final change = stock == null || current == null
          ? ''
          : ': ${formatQuantity(stock)} $current → ${formatQuantity(stock * quantity!)} $name';
      return 'Tu existencia se contará en $name$change.';
    }
    if (_measuredDifferently && _unit != ProductUnit.piece) {
      return 'Es un promedio: si no cuadra, corrígelo con un conteo.';
    }
    return null;
  }

  String? _validateName(String? text) => validateNewPresentationName(text, [
    for (final unit in _units) presentationName(unit),
    if (_loose) ?_text(_currentName),
  ]);

  String? _validateCurrentName(String? text) =>
      validateNewPresentationName(text, [
        for (final unit in _units)
          if (!unit.isInventoryBaseUnit) presentationName(unit),
      ]);

  String? _validateQuantity(String? text) => _validQuantity(parseAmount(text))
      ? null
      : _measuredDifferently
      ? 'Escribe un número mayor que 0'
      : 'Escribe un número entero mayor que 1';

  String? _validatePrice(String? text) {
    final price = parseAmount(text);
    if (price == null) return 'Escribe el precio';
    return price < 0 ? 'El precio no puede ser negativo' : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final product = widget.product;
    final quantity = parseAmount(_quantity.text)!;
    final price = parseAmount(_price.text)!;
    final repository = ref.read(productRepositoryProvider);

    final saved = await ref
        .read(productPresentationControllerProvider.notifier)
        .run(
          product.id,
          () => _loose
              ? repository.splitBaseUnit(
                  product.id,
                  widget.variantId,
                  toSplitBaseUnitRequest(
                    newUnitName: _name.text,
                    currentUnitName: _baseHasName ? null : _currentName.text,
                    unitsPerCurrentUnit: quantity,
                    price: price,
                    barcode: _barcode.text,
                    version: product.version,
                  ),
                )
              : repository.addPresentation(
                  product.id,
                  widget.variantId,
                  toAddPresentationRequest(
                    name: _name.text,
                    unitOfMeasure: _unit.code,
                    conversionFactor: _factorFor(quantity),
                    price: price,
                    barcode: _barcode.text,
                    version: product.version,
                  ),
                ),
        );
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  List<Widget> _bulkFields() {
    final units = presentationUnitsFor(_base);
    return [
      CascaField(
        key: const ValueKey('name'),
        label: 'Nombre',
        child: CascaInput(
          controller: _name,
          hintText: _unit == ProductUnit.piece
              ? 'Ej. Caja, Reja o Paquete'
              : 'Ej. Kilo',
          maxLength: presentationNameMaxLength,
          validator: _validateName,
        ),
      ),
      if (units.length > 1)
        CascaField(
          key: const ValueKey('unit'),
          label: 'Se cobra',
          child: CascaSelect<ProductUnit>(
            options: [
              for (final unit in units)
                CascaSelectOption(
                  value: unit,
                  label: 'Por ${unit.label.toLowerCase()}',
                ),
            ],
            value: _unit,
            onChanged: (unit) => setState(() => _unit = unit),
          ),
        ),
      if (_measuredDifferently)
        CascaField(
          key: const ValueKey('quantity'),
          label: _unit == ProductUnit.piece
              ? 'Trae ($_baseSymbol)'
              : '1 ${_unit.symbol} trae aproximadamente ($_baseName)',
          child: ProductAmountInput(
            controller: _quantity,
            hintText: 'Ej. 25',
            validator: _validateQuantity,
          ),
        )
      else
        CascaField(
          key: const ValueKey('quantity'),
          label: 'Trae',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CascaSpacing.space2,
            children: [
              Expanded(
                child: ProductAmountInput(
                  controller: _quantity,
                  hintText: 'Ej. 12',
                  validator: _validateQuantity,
                ),
              ),
              Expanded(
                child: CascaSelect<String>(
                  options: [
                    for (final unit in _containable)
                      CascaSelectOption(
                        value: unit.id,
                        label: presentationName(unit),
                      ),
                  ],
                  value: _containsId,
                  onChanged: (id) => setState(() => _containsId = id),
                ),
              ),
            ],
          ),
        ),
    ];
  }

  String _looseQuantityLabel(String? newName) {
    final current = _currentBaseName;
    final what = newName == null ? '¿Cuántos' : '¿Cuántos $newName';
    return current == null ? '$what trae cada uno?' : '$what trae un $current?';
  }

  List<Widget> _looseFields() {
    final newName = _text(_name);
    return [
      if (!_baseHasName)
        CascaField(
          key: const ValueKey('currentName'),
          label: 'Hoy lo vendes como',
          child: CascaInput(
            controller: _currentName,
            hintText: 'Ej. Caja, Reja o Paquete',
            maxLength: presentationNameMaxLength,
            validator: _validateCurrentName,
          ),
        ),
      CascaField(
        key: const ValueKey('name'),
        label: 'Lo vas a vender por',
        child: CascaInput(
          controller: _name,
          hintText: 'Ej. Pieza, Rollo o Sobre',
          maxLength: presentationNameMaxLength,
          validator: _validateName,
        ),
      ),
      CascaField(
        key: const ValueKey('quantity'),
        label: _looseQuantityLabel(newName),
        child: ProductAmountInput(
          controller: _quantity,
          hintText: 'Ej. 12',
          validator: _validateQuantity,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(productPresentationControllerProvider);
    final saving = state.isLoading;
    final error = state.error;
    final muted = textTheme.bodySmall?.copyWith(color: colors.textSecondary);
    final canSplit = canSellLoose(_units);
    final stock = widget.product.stock;
    final equation = _equation;
    final warning = _warning;
    final newName = _text(_name);

    return CascaModal(
      title: 'Agregar presentación',
      actions: [
        CascaButton(
          label: 'Cancelar',
          variant: CascaButtonVariant.secondary,
          onPressed: saving ? null : () => Navigator.of(context).pop(false),
        ),
        CascaButton(
          label: 'Agregar',
          loading: saving,
          onPressed: _size == null ? null : _save,
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space4,
          children: [
            Text(
              '¿Cómo quieres vender ${widget.product.name}?',
              style: textTheme.titleSmall,
            ),
            Text(
              stock == null
                  ? 'Hoy cuentas tu inventario en $_baseName.'
                  : 'Hoy cuentas tu inventario en $_baseName · ${formatQuantity(stock)} en existencia.',
              style: muted,
            ),
            ProductFieldRow(
              children: [
                ProductChoiceTile(
                  title: 'Por paquete o caja',
                  description: 'Varias juntas, ej. una caja de 12',
                  selected: _size == PresentationSize.larger,
                  onTap: saving
                      ? null
                      : () => setState(() => _size = PresentationSize.larger),
                ),
                ProductChoiceTile(
                  title: 'Suelto',
                  description:
                      'Abrir y vender por separado, ej. rollos de un paquete',
                  selected: _loose,
                  onTap: saving || !canSplit
                      ? null
                      : () => setState(() => _size = PresentationSize.smaller),
                ),
              ],
            ),
            if (!canSplit)
              Text(
                _units.length > 1
                    ? 'Suelto solo aplica si registraste el producto como paquete y todavía no tiene otras presentaciones.'
                    : 'Solo se puede vender suelto lo que hoy se vende por pieza.',
                style: muted,
              ),
            if (_loose)
              Text(
                'Úsalo si cada $_baseName que registraste es en realidad un paquete y quieres vender lo que trae adentro.',
                style: muted,
              ),
            if (_size != null) ...[
              if (_loose) ..._looseFields() else ..._bulkFields(),
              if (equation != null)
                Text(
                  equation,
                  key: const ValueKey('equation'),
                  style: textTheme.titleMedium,
                ),
              CascaField(
                key: const ValueKey('price'),
                label: _loose && newName != null
                    ? 'Precio por $newName'
                    : 'Precio de venta',
                child: ProductAmountInput(
                  controller: _price,
                  hintText: '0.00',
                  money: true,
                  validator: _validatePrice,
                ),
              ),
              if (!_showBarcode)
                Align(
                  alignment: Alignment.centerLeft,
                  child: CascaLink(
                    key: const ValueKey('add-barcode'),
                    label: 'Agregar código de barras',
                    color: context.casca.textSecondary,
                    onTap: () => setState(() => _showBarcode = true),
                  ),
                )
              else
                CascaField(
                  key: const ValueKey('barcode'),
                  label: 'Código de barras',
                  child: CascaInput(
                    controller: _barcode,
                    hintText: 'Escanea o escribe el código',
                    maxLength: _maxBarcodeLength,
                    action: cascaScanButton(
                      context,
                      ref,
                      controller: _barcode,
                      maxLength: _maxBarcodeLength,
                    ),
                  ),
                ),
              if (warning != null)
                Text(
                  warning,
                  style: textTheme.bodyMedium?.copyWith(
                    color: _loose ? colors.warning : colors.textSecondary,
                  ),
                ),
            ],
            if (error != null)
              Text(
                apiErrorMessage(
                  error,
                  'No fue posible guardar la presentación.',
                  forbidden: 'No tienes permiso para editar productos.',
                ),
                style: textTheme.bodyMedium?.copyWith(color: colors.danger),
              ),
          ],
        ),
      ),
    );
  }
}

class ProductPresentationRemoveModal extends ConsumerWidget {
  const ProductPresentationRemoveModal({
    super.key,
    required this.product,
    required this.variantId,
    required this.row,
  });

  final ProductDetailModel product;
  final String variantId;
  final PresentationRow row;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final removed = await ref
        .read(productPresentationControllerProvider.notifier)
        .run(
          product.id,
          () => ref
              .read(productRepositoryProvider)
              .removePresentation(
                product.id,
                variantId,
                row.id,
                product.version,
              ),
        );
    if (removed && context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(productPresentationControllerProvider);
    final error = state.error;

    return CascaDeleteModal(
      title: '¿Quitar la presentación ${row.name}?',
      message: 'Dejará de venderse en el punto de venta. Las ventas anteriores conservan su información.',
      deleting: state.isLoading,
      errorMessage: error == null
          ? null
          : apiErrorMessage(
              error,
              'No fue posible quitar la presentación.',
              forbidden: 'No tienes permiso para editar productos.',
            ),
      onConfirm: () => _remove(context, ref),
    );
  }
}
