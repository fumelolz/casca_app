import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/features/products/data/models/combo_model.dart';
import 'package:casca_app/features/products/domain/combo_form_rules.dart';
import 'package:casca_app/features/products/presentation/providers/combo_providers.dart';
import 'package:casca_app/features/products/presentation/providers/product_form_provider.dart';
import 'package:casca_app/features/products/presentation/widgets/combo_product_photo.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_barcode_scanner.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:casca_app/shared/ui/casca_quantity_stepper.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _photoSize = 56;
const double _narrowWidth = 440;
const double _loadMoreDistance = 240;
const int _skeletonRows = 4;
const double _modalMaxHeight = 620;
const double _listMinHeight =
    _skeletonRows * (_photoSize + CascaSpacing.space4);

typedef PickedComboProduct = ({ComboChoiceModel choice, int pieces});

Future<List<PickedComboProduct>> pickComboProducts(
  BuildContext context, {
  required int limit,
  int minimum = 1,
  bool choosing = false,
  Set<String> added = const {},
}) async {
  final picked = await showCascaModal<List<PickedComboProduct>>(
    context: context,
    size: CascaModalSize.lg,
    builder: (_) => ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: _modalMaxHeight),
      child: ComboProductModal(
        added: added,
        choosing: choosing,
        limit: limit,
        minimum: minimum,
      ),
    ),
  );
  return picked ?? const [];
}

class ComboProductModal extends ConsumerStatefulWidget {
  const ComboProductModal({
    super.key,
    required this.added,
    required this.choosing,
    required this.limit,
    this.minimum = 1,
  });

  final Set<String> added;
  final bool choosing;
  final int limit;
  final int minimum;

  @override
  ConsumerState<ComboProductModal> createState() => _ComboProductModalState();
}

class _ComboProductModalState extends ConsumerState<ComboProductModal> {
  final _search = TextEditingController();
  final _picked = <String, ({ComboProductModel product, int pieces})>{};

  ComboProductSearchController get _catalog =>
      ref.read(comboProductSearchProvider.notifier);

  @override
  void initState() {
    super.initState();
    _search.addListener(() => _catalog.setText(_search.text));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  int _pieces(ComboProductModel product) =>
      _picked[product.sellableItemId]?.pieces ?? 0;

  bool get _isFull => _picked.length >= widget.limit;

  void _setPieces(ComboProductModel product, int pieces) {
    setState(() {
      if (pieces <= 0) {
        _picked.remove(product.sellableItemId);
      } else {
        _picked[product.sellableItemId] = (
          product: product,
          pieces: pieces.clamp(1, maxPartQuantity),
        );
      }
    });
  }

  void _toggle(ComboProductModel product) {
    if (_pieces(product) == 0) {
      if (!_isFull) _setPieces(product, 1);
    } else if (widget.choosing) {
      _setPieces(product, 0);
    }
  }

  void _confirm() {
    Navigator.of(context).pop(<PickedComboProduct>[
      for (final (:product, :pieces) in _picked.values)
        (
          choice: ComboChoiceModel(
            sellableItemId: product.sellableItemId,
            name: product.name,
            photoPaths: product.photoPaths,
          ),
          pieces: pieces,
        ),
    ]);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < _loadMoreDistance) {
      _catalog.loadMore();
    }
    return false;
  }

  Widget _filters(BuildContext context) {
    final selected = ref.watch(
      comboProductSearchProvider.select((search) => search.categoryId),
    );
    final categories = mainCategories(
      ref.watch(productCategoryOptionsProvider).value ?? const [],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space3,
      children: [
        CascaInput(
          controller: _search,
          hintText: 'Buscar por nombre, SKU o código...',
          iconStart: CascaIcons.magnifyingGlass,
          clearable: true,
          textInputAction: TextInputAction.search,
          action: cascaScanButton(
            context,
            ref,
            controller: _search,
            maxLength: comboBarcodeMaxLength,
          ),
        ),
        if (categories.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: CascaSpacing.space2,
              children: [
                _CategoryChip(
                  label: 'Todos',
                  selected: selected == null,
                  onTap: () => _catalog.setCategory(null),
                ),
                for (final category in categories)
                  _CategoryChip(
                    label: category.name,
                    selected: selected == category.id,
                    onTap: () => _catalog.setCategory(category.id),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _summary(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final total = _picked.values.fold<double>(
      0,
      (total, entry) => total + entry.product.price * entry.pieces,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _picked.length < widget.minimum && widget.minimum > 1
              ? 'Elige al menos ${widget.minimum} productos'
              : pickedProductsLabel(_picked.length),
          style: textTheme.titleSmall?.copyWith(
            fontWeight: CascaFontWeight.semibold,
          ),
        ),
        if (!widget.choosing && total > 0)
          Text(
            'Por separado: ${formatMoney(total)}',
            style: textTheme.bodySmall?.copyWith(
              color: context.casca.textSecondary,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: CascaModal(
        title: widget.choosing
            ? 'Productos que puede elegir'
            : 'Agregar productos al combo',
        pinned: _filters(context),
        summary: _summary(context),
        actions: [
          CascaButton(
            label: 'Cancelar',
            variant: CascaButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
          CascaButton(
            label: widget.choosing ? 'Agregar' : 'Agregar al combo',
            onPressed: _picked.length < widget.minimum ? null : _confirm,
          ),
        ],
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _listMinHeight),
          child: _products(context),
        ),
      ),
    );
  }

  Widget _products(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final search = ref.watch(comboProductSearchProvider);

    if (search.products.isLoading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CascaSpacing.space4,
        children: [
          for (var row = 0; row < _skeletonRows; row++)
            const CascaSkeleton(height: _photoSize),
        ],
      );
    }
    if (search.products.error case final error?) {
      return Column(
        spacing: CascaSpacing.space3,
        children: [
          Text(
            apiErrorMessage(error, 'No fue posible obtener los productos.'),
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: colors.danger),
          ),
          CascaButton(
            label: 'Reintentar',
            variant: CascaButtonVariant.secondary,
            onPressed: _catalog.retry,
          ),
        ],
      );
    }

    final products = [
      for (final product
          in search.products.value ?? const <ComboProductModel>[])
        if (product.isAllowed && !widget.added.contains(product.sellableItemId))
          product,
    ];
    if (products.isEmpty && !search.hasNextPage) {
      return Text(
        'No se encontraron productos.',
        textAlign: TextAlign.center,
        style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final product in products)
          _ProductRow(
            key: ValueKey(product.sellableItemId),
            product: product,
            pieces: _pieces(product),
            choosing: widget.choosing,
            enabled: _pieces(product) > 0 || !_isFull,
            onToggle: () => _toggle(product),
            onPieces: (pieces) => _setPieces(product, pieces),
          ),
        if (search.hasNextPage)
          Padding(
            padding: const EdgeInsets.only(top: CascaSpacing.space3),
            child: CascaButton(
              label: 'Ver más',
              variant: CascaButtonVariant.text,
              loading: search.loadingMore,
              onPressed: _catalog.loadMore,
            ),
          ),
      ],
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    super.key,
    required this.product,
    required this.pieces,
    required this.choosing,
    required this.enabled,
    required this.onToggle,
    required this.onPieces,
  });

  final ComboProductModel product;
  final int pieces;
  final bool choosing;
  final bool enabled;
  final VoidCallback onToggle;
  final ValueChanged<int> onPieces;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final selected = pieces > 0;
    final price = Text(
      formatMoney(product.price),
      style: textTheme.bodyMedium?.copyWith(fontWeight: CascaFontWeight.medium),
    );

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space2),
      decoration: BoxDecoration(
        color: selected ? colors.primarySoft : null,
        borderRadius: CascaRadius.sm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < _narrowWidth;
          return Row(
            spacing: CascaSpacing.space3,
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: enabled ? onToggle : null,
                  child: Row(
                    spacing: CascaSpacing.space3,
                    children: [
                      ComboProductPhoto(
                        paths: product.photoPaths,
                        size: _photoSize,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.title,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: CascaFontWeight.semibold,
                              ),
                            ),
                            if (product.detail.isNotEmpty)
                              Text(
                                product.detail,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            if (narrow) price,
                          ],
                        ),
                      ),
                      if (!narrow) price,
                    ],
                  ),
                ),
              ),
              if (selected && !choosing)
                CascaQuantityStepper(
                  value: pieces.toDouble(),
                  subject: product.name,
                  onChanged: (typed) {
                    final accepted = typed.toInt().clamp(1, maxPartQuantity);
                    onPieces(accepted);
                    return accepted.toDouble();
                  },
                  onDecrease: () => onPieces(pieces - 1),
                  onIncrease: pieces < maxPartQuantity
                      ? () => onPieces(pieces + 1)
                      : null,
                )
              else
                _AddButton(
                  label: '${selected ? 'Quitar' : 'Agregar'} ${product.name}',
                  selected: selected,
                  onPressed: enabled ? onToggle : null,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final accent = onPressed == null ? colors.textMuted : colors.primary;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: CascaPressable(
        onTap: onPressed,
        child: Container(
          width: CascaSpacing.space8,
          height: CascaSpacing.space8,
          decoration: BoxDecoration(
            color: selected ? accent : colors.surface,
            borderRadius: CascaRadius.sm,
            border: Border.all(color: accent),
          ),
          child: Center(
            child: CascaIcon(
              selected ? CascaIcons.check : CascaIcons.plus,
              size: CascaSpacing.space4,
              color: selected ? colors.onPrimary : accent,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: CascaPressable(
        onTap: onTap,
        child: Container(
          height: CascaSpacing.space8,
          padding: const EdgeInsets.symmetric(horizontal: CascaSpacing.space4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.surface,
            borderRadius: BorderRadius.circular(CascaSpacing.space8),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: selected ? colors.onPrimary : colors.text),
          ),
        ),
      ),
    );
  }
}
