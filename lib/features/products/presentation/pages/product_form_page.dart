import 'package:casca_app/shared/ui/casca_field.dart';
import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/core/routing/unsaved_changes.dart';
import 'package:casca_app/features/products/data/models/product_detail_model.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/features/products/presentation/pages/combo_form_page.dart';
import 'package:casca_app/features/products/domain/product_list_rules.dart';
import 'package:casca_app/features/products/domain/product_variant_rules.dart';
import 'package:casca_app/features/products/presentation/providers/product_variants_provider.dart';
import 'package:casca_app/features/products/presentation/widgets/product_variants_manager.dart';
import 'package:casca_app/features/products/presentation/widgets/product_variants_section.dart';
import 'package:casca_app/features/products/presentation/providers/product_form_provider.dart';
import 'package:casca_app/features/products/presentation/providers/product_photos_provider.dart';
import 'package:casca_app/features/products/presentation/widgets/product_category_field.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_fields.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_footer.dart';
import 'package:casca_app/features/products/presentation/widgets/product_form_skeleton.dart';
import 'package:casca_app/features/products/presentation/widgets/product_modifiers_card.dart';
import 'package:casca_app/features/products/presentation/widgets/product_photos_field.dart';
import 'package:casca_app/features/products/presentation/widgets/silver_price_reference.dart';
import 'package:casca_app/features/products/presentation/widgets/silver_price_type.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_barcode_scanner.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_card.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_segmented_control.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const int _maxNameLength = 50;
const int _maxDescriptionLength = 150;
const int _maxBarcodeLength = 50;

String _exitRoute(String? productId) => productId == null
    ? AppRoutes.products
    : AppRoutes.productDetailFor(productId);

class ProductFormPage extends ConsumerWidget {
  const ProductFormPage({super.key, this.productId});

  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(_exitRoute(productId));
      },
      child: _content(context, ref),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref) {
    final id = productId;
    if (id == null) return const _ProductForm();

    final detail = ref.watch(productDetailProvider(id));
    final product = detail.value;
    if (product != null && product.isCombo) {
      return ComboFormPage(comboId: product.id);
    }
    if (product != null) {
      return _ProductForm(key: ValueKey(product.id), current: product);
    }

    final error = detail.error;
    if (error == null) {
      return const ProductFormSkeleton();
    }

    return Center(
      child: Padding(
        padding: pagePadding(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              apiErrorMessage(error, 'No fue posible obtener el producto.'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: CascaSpacing.space4),
            CascaButton(
              label: 'Reintentar',
              variant: CascaButtonVariant.secondary,
              onPressed: () => ref.invalidate(productDetailProvider(id)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductForm extends ConsumerStatefulWidget {
  const _ProductForm({super.key, this.current});

  final ProductDetailModel? current;

  @override
  ConsumerState<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<_ProductForm> {
  final _formKey = GlobalKey<FormState>();

  ProductDetailModel? get _current => widget.current;
  bool get _isEdit => _current != null;

  late ProductKind _kind = ProductKind.values.firstWhere(
    (kind) => kind.code == _current?.productType,
    orElse: () => ProductKind.product,
  );
  late ProductUnit _unit = ProductUnit.values.firstWhere(
    (unit) => unit.code == _current?.baseUnit?.unitOfMeasure,
    orElse: () => ProductUnit.piece,
  );
  late bool _tracksInventory = _current?.tracksInventory ?? true;
  late List<String> _modifierGroupIds = _savedGroupIds;
  bool _optionsFailed = false;
  late bool _includesSilver = includesSilver(_current?.baseUnit?.includedMetal);
  late String? _categoryId = _current?.categoryId;
  bool _categoryMissing = false;
  String? _createdId;

  late final _name = TextEditingController(text: _current?.name);
  late final _description = TextEditingController(text: _current?.description);
  late final _barcode = TextEditingController(
    text: _current?.baseUnit?.barcode,
  );
  late final _price = _amount(_current?.baseUnit?.price);
  late final _cost = _amount(
    _current != null && !_current!.tracksInventory
        ? _current?.baseUnit?.cost
        : _current?.averageCost,
  );
  late final _initialStock = _amount(_current?.stock);
  late final _minimumStock = _amount(_current?.minimumStock);
  late final _maximumStock = _amount(_current?.maximumStock);
  late bool _showDescription =
      _current?.description?.trim().isNotEmpty ?? false;
  late bool _showMaximum = _current?.maximumStock != null;
  late bool _showBarcode = _barcode.text.trim().isNotEmpty;

  bool get _isService => _kind == ProductKind.service;
  bool get _startedUntracked => !(_current?.tracksInventory ?? true);

  List<String> get _savedGroupIds => [
    for (final group in _current?.modifierGroups ?? const []) group.id,
  ];

  bool get _soldByPiece => isSoldByPiece(
    kind: _kind,
    unit: _unit,
    current: _current,
    usesVariants: _variantsToCreate().isNotEmpty,
  );

  bool get _hasVariants => _current?.hasVariants ?? false;

  static TextEditingController _amount(double? value) {
    return TextEditingController(
      text: value == null ? '' : formatQuantity(value).replaceAll(',', ''),
    );
  }

  late final UnsavedChanges _unsavedChanges;
  late final List<Object?> _initialValues;
  bool _saved = false;
  bool _optionsSaved = false;
  String? _variantError;

  List<ProductVariantDraft> _variantsToCreate() {
    if (_isEdit || _isService) return const [];
    return ref.read(productVariantsProvider).variants;
  }

  String? _checkVariants() {
    if (_isEdit || _isService) return null;
    final state = ref.read(productVariantsProvider);
    if (state.isEditing) return 'Termina de editar la opción de variantes.';
    return _tracksInventory ? missingVariantCostMessage(state.variants) : null;
  }

  @override
  void initState() {
    super.initState();
    _initialValues = _currentValues();
    _unsavedChanges = ref.read(unsavedChangesProvider)
      ..watch(_hasUnsavedChanges);
  }

  List<Object?> _currentValues() {
    return [
      _kind,
      _unit,
      _includesSilver,
      _tracksInventory,
      _modifierGroupIds.join(','),
      _categoryId,
      for (final controller in [
        _name,
        _description,
        _barcode,
        _price,
        _cost,
        _initialStock,
        _minimumStock,
        _maximumStock,
      ])
        controller.text,
    ];
  }

  bool _hasUnsavedChanges() {
    if (_saved || _createdId != null) return false;
    if (!listEquals(_initialValues, _currentValues())) return true;
    if (_isEdit) return false;
    return ref.read(productPhotosProvider(null)).main != null ||
        ref.read(productVariantsProvider).hasChanges;
  }

  @override
  void dispose() {
    _unsavedChanges.release(_hasUnsavedChanges);
    for (final controller in [
      _name,
      _description,
      _barcode,
      _price,
      _cost,
      _initialStock,
      _minimumStock,
      _maximumStock,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final createdId = _createdId;
    if (createdId != null) return _finishCreation(createdId);

    final categoryId = _categoryId;
    final variantError = _checkVariants();
    setState(() {
      _categoryMissing = categoryId == null;
      _variantError = variantError;
    });
    final valid = _formKey.currentState!.validate();
    if (!valid || categoryId == null || variantError != null) return;

    final current = _current;
    final values = ProductFormValues(
      kind: _kind,
      name: _name.text,
      categoryId: categoryId,
      description: _description.text,
      unit: _unit,
      barcode: _barcode.text,
      price: parseAmount(_price.text) ?? 0,
      iva: IvaRate.values.firstWhere(
        (rate) => rate.code == current?.ivaRate,
        orElse: () => IvaRate.rate16,
      ),
      ieps: IepsRate.values.firstWhere(
        (rate) => rate.code == current?.iepsRate,
        orElse: () => IepsRate.none,
      ),
      iepsQuantity: current?.iepsQuantityFactor,
      cost: parseAmount(_cost.text) ?? 0,
      initialStock: parseAmount(_initialStock.text) ?? 0,
      minimumStock: parseAmount(_minimumStock.text) ?? 0,
      maximumStock: parseAmount(_maximumStock.text),
      variants: _variantsToCreate(),
      includesSilver: _includesSilver,
      tracksInventory: _tracksInventory,
    );
    setState(() => _optionsFailed = false);
    final savedId = await ref
        .read(productFormControllerProvider.notifier)
        .save(
          current == null
              ? toCreateProductRequest(values)
              : toUpdateProductRequest(values, current),
          productId: current?.id,
          defaultSaleUnit: current == null
              ? null
              : toDefaultSaleUnitUpdate(values, current),
        );
    if (savedId == null || !mounted) return;
    if (current != null) {
      if (!await _saveModifierGroups(current.id) || !mounted) return;
      _saved = true;
      return context.go(_exitRoute(current.id));
    }

    setState(() => _createdId = savedId);
    await _finishCreation(savedId);
  }

  Future<void> _finishCreation(String productId) async {
    if (await _saveModifierGroups(productId) && mounted) {
      await _uploadPhotos(productId);
    }
  }

  Future<bool> _saveModifierGroups(String productId) async {
    final groupIds = _soldByPiece ? _modifierGroupIds : const <String>[];
    if (_optionsSaved || listEquals(groupIds, _savedGroupIds)) return true;
    final saved = await ref
        .read(productFormControllerProvider.notifier)
        .assignModifierGroups(productId, groupIds);
    if (mounted) {
      setState(() {
        _optionsFailed = !saved;
        _optionsSaved = saved && !_isEdit;
      });
    }
    return saved;
  }

  Future<void> _uploadPhotos(String productId) async {
    final uploaded = await ref
        .read(productPhotosProvider(null).notifier)
        .uploadPending(productId);
    if (uploaded && mounted) {
      context.go(AppRoutes.productDetailFor(productId));
    }
  }

  Widget _informationCard() {
    return CascaCard(
      child: _FieldColumn([
        ProductPhotosField(productId: _current?.id),
        CascaField(
          label: 'Nombre',
          child: CascaInput(
            controller: _name,
            hintText: 'Nombre del producto',
            maxLength: _maxNameLength,
            textInputAction: TextInputAction.next,
            validator: validateProductName,
          ),
        ),
        CascaField(
          label: 'Tipo',
          child: CascaSegmentedControl<ProductKind>(
            segments: [
              for (final kind in ProductKind.values)
                CascaSegment(value: kind, label: kind.label),
            ],
            value: _kind,
            enabled: !_isEdit,
            onChanged: (kind) => setState(() => _kind = kind),
          ),
        ),
        ProductCategoryField(
          value: _categoryId,
          currentId: _current?.categoryId,
          currentName: _current?.categoryName,
          missing: _categoryMissing,
          onChanged: (id) => setState(() {
            _categoryId = id;
            _categoryMissing = false;
          }),
        ),
        if (_showDescription)
          CascaField(
            label: 'Descripción',
            child: CascaInput(
              controller: _description,
              hintText: 'Descripción del producto',
              maxLength: _maxDescriptionLength,
              lines: 3,
            ),
          )
        else
          _RevealLink(
            label: 'Agregar descripción',
            onTap: () => setState(() => _showDescription = true),
          ),
      ]),
    );
  }

  Widget _priceCard() {
    final current = _current;
    final unitLock = current == null ? null : unitLockReason(current);
    final textTheme = Theme.of(context).textTheme;
    final offersSilver =
        !_isService &&
        canIncludeSilver(
          _unit.code,
          businessType: ref.watch(
            authControllerProvider.select(
              (auth) => auth.session?.activeStore.businessType,
            ),
          ),
          alreadyIncluded: _includesSilver,
        );
    final addsSilver = offersSilver && _includesSilver;
    return CascaCard(
      title: 'Precio',
      child: _FieldColumn([
        if (!_isService)
          CascaField(
            label: 'Unidad de medida',
            child: CascaSelect<ProductUnit>(
              options: [
                for (final unit in ProductUnit.values)
                  CascaSelectOption(value: unit, label: unit.label),
              ],
              value: _unit,
              enabled: unitLock == null,
              onChanged: (unit) => setState(() => _unit = unit),
            ),
          ),
        if (!_isService && unitLock != null)
          Text(unitLock, style: textTheme.bodySmall),
        if (offersSilver)
          SilverPriceType(
            includesSilver: _includesSilver,
            onChanged: (value) => setState(() => _includesSilver = value),
          ),
        ProductFieldRow(
          children: [
            CascaField(
              label: addsSilver ? 'Venta base por gramo' : 'Venta',
              child: ProductAmountInput(
                controller: _price,
                hintText: '0.00',
                money: true,
                validator: validatePrice,
              ),
            ),
            CascaField(
              label: addsSilver
                  ? 'Costo base por gramo'
                  : _isEdit && !_isService && !_startedUntracked
                  ? 'Costo promedio'
                  : 'Costo',
              child: ProductAmountInput(
                controller: _cost,
                hintText: '0.00',
                money: true,
                enabled: !_isEdit,
                validator: _isEdit
                    ? null
                    : (value) => _isService || !_tracksInventory
                          ? validateOptionalAmount(value)
                          : validateCost(
                              value,
                              initialStock:
                                  parseAmount(_initialStock.text) ?? 0,
                            ),
              ),
            ),
            _ProfitField(
              price: _price,
              cost: _cost,
              isService: _isService || !_tracksInventory,
              perGram: addsSilver,
            ),
          ],
        ),
        if (addsSilver) SilverPriceReference(price: _price),
        if (!_isService && _showBarcode)
          CascaField(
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
        if (!_isService && !_showBarcode)
          _RevealLink(
            label: 'Agregar código de barras',
            onTap: () => setState(() => _showBarcode = true),
          ),
        if (_isEdit)
          Text(
            'El costo no se puede cambiar aquí.',
            style: textTheme.bodySmall,
          ),
      ]),
    );
  }

  Widget _inventoryCard({required bool showStock}) {
    final showsStock = showStock && _tracksInventory;
    final textTheme = Theme.of(context).textTheme;
    return CascaCard(
      title: 'Inventario',
      child: _FieldColumn([
        if (!_isEdit || _startedUntracked)
          Row(
            spacing: CascaSpacing.space3,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Llevar existencias', style: textTheme.titleSmall),
                    if (!_tracksInventory)
                      Text(
                        'Para lo que se prepara al momento. Se puede vender siempre.',
                        style: textTheme.bodySmall?.copyWith(
                          color: context.casca.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              CascaSwitch(
                value: _tracksInventory,
                semanticLabel: 'Llevar existencias',
                onChanged: (tracks) =>
                    setState(() => _tracksInventory = tracks),
              ),
            ],
          ),
        if (showsStock)
          ProductFieldRow(
            children: [
              CascaField(
                label: _isEdit ? 'Existencias' : 'Stock inicial',
                child: ProductAmountInput(
                  controller: _initialStock,
                  hintText: '0',
                  unit: _unit.symbol,
                  enabled: !_isEdit,
                  validator: validateOptionalAmount,
                ),
              ),
              CascaField(
                label: 'Stock mínimo',
                child: ProductAmountInput(
                  controller: _minimumStock,
                  hintText: '0',
                  unit: _unit.symbol,
                  validator: validateOptionalAmount,
                ),
              ),
              if (_showMaximum)
                CascaField(
                  label: 'Stock máximo',
                  child: ProductAmountInput(
                    controller: _maximumStock,
                    hintText: 'Opcional',
                    unit: _unit.symbol,
                    validator: (value) => validateMaximumStock(
                      value,
                      minimumStock: parseAmount(_minimumStock.text) ?? 0,
                    ),
                  ),
                ),
            ],
          ),
        if (showsStock && !_showMaximum)
          _RevealLink(
            label: 'Agregar stock máximo',
            onTap: () => setState(() => _showMaximum = true),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saveState = ref.watch(productFormControllerProvider);
    final uploading = ref.watch(
      productPhotosProvider(_current?.id).select((state) => state.busy),
    );
    final saving = saveState.isLoading || (!_isEdit && uploading);
    final error = saveState.error;
    final optionsFailed = _optionsFailed && !saving;
    final photosPending = _createdId != null && !saving && !optionsFailed;
    final showVariants = !_isEdit && !_isService;
    var usesVariants = false;
    if (!_isEdit) {
      final hasDraftVariants = ref.watch(
        productVariantsProvider.select((state) => state.variants.isNotEmpty),
      );
      usesVariants = showVariants && hasDraftVariants;
      ref.listen(productVariantsProvider, (_, _) {
        if (_variantError != null) setState(() => _variantError = null);
      });
    }
    final showInventory = !_isService && !_hasVariants;

    final information = _informationCard();
    final price = usesVariants || _hasVariants ? null : _priceCard();
    final managedId = _isService ? null : _current?.id;
    final inventory = showInventory
        ? _inventoryCard(showStock: !usesVariants)
        : null;

    final messages = [
      ?_variantError,
      if (photosPending)
        'El producto se guardó, pero algunas fotos no se subieron.',
      if (optionsFailed)
        'El producto se guardó, pero no sus opciones. Inténtalo de nuevo.'
      else if (error != null)
        apiErrorMessage(
          error,
          _isEdit
              ? 'No fue posible actualizar el producto.'
              : 'No fue posible crear el producto.',
          forbidden: 'No tienes permiso para esta acción.',
        ),
    ];

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: pagePadding(context),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: productFormMaxWidth,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CascaBreadcrumb(
                        parent: CascaCrumb(
                          label: _isEdit ? 'Producto' : 'Productos',
                          onTap: () => context.go(_exitRoute(_current?.id)),
                        ),
                        title: _isEdit ? 'Editar producto' : 'Nuevo producto',
                      ),
                      const SizedBox(height: CascaSpacing.space5),
                      _CardColumn([
                        information,
                        ?price,
                        ?inventory,
                        if (showVariants)
                          ProductVariantsSection(
                            tracksInventory: _tracksInventory,
                          ),
                        if (managedId != null)
                          ProductVariantsManager(productId: managedId),
                        if (_soldByPiece)
                          ProductModifiersCard(
                            groupIds: _modifierGroupIds,
                            onChanged: (ids) =>
                                setState(() => _modifierGroupIds = ids),
                          ),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        ProductFormFooter(
          messages: messages,
          cancelLabel: _createdId == null ? 'Cancelar' : 'Ir a la lista',
          saveLabel: optionsFailed && !_isEdit
              ? 'Reintentar'
              : _createdId == null
              ? 'Guardar'
              : 'Reintentar fotos',
          saving: saving,
          onCancel: () => context.go(_exitRoute(_current?.id)),
          onSave: _save,
        ),
      ],
    );
  }
}

class _ProfitField extends StatelessWidget {
  const _ProfitField({
    required this.price,
    required this.cost,
    required this.isService,
    required this.perGram,
  });

  final TextEditingController price;
  final TextEditingController cost;
  final bool isService;
  final bool perGram;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return CascaField(
      label: perGram ? 'Ganancia por gramo' : 'Ganancia',
      child: ListenableBuilder(
        listenable: Listenable.merge([price, cost]),
        builder: (context, _) {
          final sale = parseAmount(price.text);
          final margin = sale == null
              ? null
              : profitMargin(
                  sale,
                  parseAmount(cost.text) ?? 0,
                  allowZeroCost: isService,
                );
          final percentage = perGram ? null : margin?.percentage;
          final text = margin == null
              ? '—'
              : '${formatMoney(margin.amount)}${percentage == null ? '' : ' ($percentage%)'}';

          return SizedBox(
            height: CascaSpacing.space8,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                text,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: switch (margin?.tone) {
                    ProfitTone.positive => colors.success,
                    ProfitTone.negative => colors.danger,
                    _ => colors.textSecondary,
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FieldColumn extends StatelessWidget {
  const _FieldColumn(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(height: CascaSpacing.space4),
          child,
        ],
      ],
    );
  }
}

class _CardColumn extends StatelessWidget {
  const _CardColumn(this.cards);

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, card) in cards.indexed) ...[
          if (index > 0) const SizedBox(height: CascaSpacing.space4),
          card,
        ],
      ],
    );
  }
}

class _RevealLink extends StatelessWidget {
  const _RevealLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: CascaLink(
        label: label,
        color: context.casca.textSecondary,
        onTap: onTap,
      ),
    );
  }
}
