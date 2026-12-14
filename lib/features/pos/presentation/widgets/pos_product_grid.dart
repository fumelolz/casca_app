import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/appearance/pos_show_images_controller.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/variant_picker_rules.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_catalog_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_cart_provider.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _targetCardWidth = 140;
const double _detailsHeight = 76;
const double _imageHeightRatio = 0.75;
const double _unavailableOpacity = 0.5;
const double _pressedScale = 0.96;
const Duration _pressDuration = Duration(milliseconds: 100);
const int _skeletonCount = 8;
const int _presentationSkeletonCount = 3;
const Duration _folderDuration = Duration(milliseconds: 220);
const double _folderScale = 0.94;

class PosProductGrid extends ConsumerStatefulWidget {
  const PosProductGrid({
    super.key,
    required this.items,
    required this.loading,
    required this.hasNextPage,
    required this.quantityOf,
    required this.onAdd,
    required this.onLoadMore,
  });

  final List<PosCatalogItemModel> items;
  final bool loading;
  final bool hasNextPage;
  final double Function(PosCatalogItemModel item) quantityOf;
  final Future<void> Function(PosCatalogItemModel item) onAdd;
  final VoidCallback onLoadMore;

  @override
  ConsumerState<PosProductGrid> createState() => _PosProductGridState();
}

class _PosProductGridState extends ConsumerState<PosProductGrid> {
  PosCatalogItemModel? _open;
  PosCatalogItemModel? _product;
  Map<String, String> _selection = const {};

  @override
  void didUpdateWidget(PosProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.items, widget.items)) {
      _open = null;
      _product = null;
    }
  }

  void _close() => setState(() {
    if (_open != null) {
      _open = null;
    } else {
      _product = null;
      _selection = const {};
    }
  });

  void _toggleOption(String name, String value) => setState(() {
    _selection = _selection[name] == value
        ? ({..._selection}..remove(name))
        : {..._selection, name: value};
  });

  void _tap(PosCatalogItemModel item) {
    if (item.hasVariants) {
      setState(() {
        _product = item;
        _selection = const {};
      });
      return;
    }
    if (item.hasPresentations && item.productVariantId != null) {
      setState(() => _open = item);
      return;
    }
    widget.onAdd(item);
  }

  Future<void> _addPresentation(PosCatalogItemModel item) => widget.onAdd(item);

  @override
  Widget build(BuildContext context) {
    final open = _open;
    final product = _product;
    final showImages = ref.watch(posShowImagesProvider);

    return PopScope(
      canPop: open == null && product == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = (constraints.maxWidth / _targetCardWidth)
              .floor()
              .clamp(2, 8);
          final cardWidth =
              (constraints.maxWidth - CascaSpacing.space3 * (columns - 1)) /
              columns;
          final delegate = SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: CascaSpacing.space3,
            mainAxisSpacing: CascaSpacing.space3,
            mainAxisExtent:
                (showImages ? cardWidth * _imageHeightRatio : 0) +
                _detailsHeight,
          );

          final animate = !MediaQuery.disableAnimationsOf(context);
          return AnimatedSwitcher(
            duration: animate ? _folderDuration : Duration.zero,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: _folderScale, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: open != null
                ? _presentations(open, delegate)
                : product != null
                ? _variants(product, delegate)
                : _catalog(delegate),
          );
        },
      ),
    );
  }

  Widget _catalog(SliverGridDelegate delegate) {
    final showImages = ref.watch(posShowImagesProvider);
    final items = widget.items;
    final lines = ref.watch(cartProvider.select((cart) => cart.lines));
    final showSkeleton = widget.loading && items.isEmpty;

    return CustomScrollView(
      key: const PageStorageKey('pos-catalog'),
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverGrid.builder(
          gridDelegate: delegate,
          itemCount: showSkeleton ? _skeletonCount : items.length,
          itemBuilder: (context, index) {
            if (showSkeleton) {
              return const CascaSkeleton(
                height: double.infinity,
                borderRadius: CascaRadius.md,
              );
            }
            final item = items[index];
            if (item.hasVariants) {
              return _ProductCard(
                showImage: showImages,
                key: ValueKey('pos-item-${item.id}'),
                item: item,
                title: item.productName ?? item.displayName,
                priceText: groupPriceText(item),
                quantity: variantsInCart(lines, item).toDouble(),
                onTap: groupHasStock(item) ? () => _tap(item) : null,
              );
            }
            final grouped = item.hasPresentations;
            return _ProductCard(
              showImage: showImages,
              key: ValueKey('pos-item-${item.id}'),
              item: item,
              title: grouped ? item.groupName ?? item.displayName : null,
              tag: grouped ? '${item.presentationCount} presentaciones' : null,
              priceUnit: grouped ? presentationLabel(item) : null,
              quantity: grouped
                  ? presentationsInCart(lines, item).toDouble()
                  : widget.quantityOf(item),
              onTap: (grouped ? hasStock(item) : isAvailable(item))
                  ? () => _tap(item)
                  : null,
            );
          },
        ),
        if (widget.hasNextPage && !showSkeleton)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(CascaSpacing.space4),
              child: Center(
                child: CascaButton(
                  label: 'Cargar más',
                  variant: CascaButtonVariant.secondary,
                  loading: widget.loading,
                  onPressed: widget.onLoadMore,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _presentations(
    PosCatalogItemModel group,
    SliverGridDelegate delegate,
  ) {
    final showImages = ref.watch(posShowImagesProvider);
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final presentations = ref.watch(
      posPresentationsProvider(group.productVariantId!),
    );
    final items = presentations.value ?? const <PosCatalogItemModel>[];
    final loading = presentations.isLoading && !presentations.hasValue;

    return CustomScrollView(
      key: ValueKey('pos-presentations-${group.productVariantId}'),
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverGrid.builder(
          gridDelegate: delegate,
          itemCount: 1 + (loading ? _presentationSkeletonCount : items.length),
          itemBuilder: (context, index) {
            if (index == 0) return _BackCard(onTap: _close);
            if (loading) {
              return const CascaSkeleton(
                height: double.infinity,
                borderRadius: CascaRadius.md,
              );
            }
            final item = items[index - 1];
            final available = isAvailable(item);
            return _ProductCard(
              showImage: showImages,
              key: ValueKey('pos-presentation-${item.id}'),
              item: item,
              title: presentationLabel(item),
              note: _availability(item, available),
              quantity: widget.quantityOf(item),
              onTap: available ? () => _addPresentation(item) : null,
            );
          },
        ),
        if (presentations.hasError)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(CascaSpacing.space4),
              child: Text(
                'No fue posible cargar las presentaciones.',
                style: textTheme.bodyMedium?.copyWith(color: colors.danger),
              ),
            ),
          ),
      ],
    );
  }

  Widget _variants(PosCatalogItemModel group, SliverGridDelegate delegate) {
    final showImages = ref.watch(posShowImagesProvider);
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final lines = ref.watch(cartProvider.select((cart) => cart.lines));
    final variants = ref.watch(posProductVariantsProvider(group.productId));
    final all = variants.value ?? const <PosCatalogItemModel>[];
    final loading = variants.isLoading && !variants.hasValue;
    final shown = variantsMatching(all, _selection);

    return CustomScrollView(
      key: ValueKey('pos-variants-${group.productId}'),
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        for (final option in optionGroupsOf(all))
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: CascaSpacing.space3),
              child: Wrap(
                spacing: CascaSpacing.space2,
                runSpacing: CascaSpacing.space2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(option.name, style: textTheme.labelMedium),
                  for (final value in option.values)
                    _OptionChip(
                      key: ValueKey('pos-option-${option.name}-$value'),
                      label: value,
                      selected: _selection[option.name] == value,
                      onTap:
                          canSelectOption(
                            all,
                            {..._selection}..remove(option.name),
                            option.name,
                            value,
                          )
                          ? () => _toggleOption(option.name, value)
                          : null,
                    ),
                ],
              ),
            ),
          ),
        SliverGrid.builder(
          gridDelegate: delegate,
          itemCount: 1 + (loading ? _presentationSkeletonCount : shown.length),
          itemBuilder: (context, index) {
            if (index == 0) return _BackCard(onTap: _close);
            if (loading) {
              return const CascaSkeleton(
                height: double.infinity,
                borderRadius: CascaRadius.md,
              );
            }
            final item = shown[index - 1];
            final grouped = item.hasPresentations;
            final available = grouped ? hasStock(item) : isAvailable(item);
            return _ProductCard(
              showImage: showImages,
              key: ValueKey('pos-variant-${item.id}'),
              item: item,
              title: variantLabel(item),
              tag: grouped ? '${item.presentationCount} presentaciones' : null,
              note: available && item.affectsInventory
                  ? 'Quedan ${formatQuantity(item.quantity)}'
                  : null,
              quantity: grouped
                  ? presentationsInCart(lines, item).toDouble()
                  : widget.quantityOf(item),
              onTap: !available
                  ? null
                  : grouped
                  ? () => setState(() => _open = item)
                  : () => widget.onAdd(item),
            );
          },
        ),
        if (variants.hasError)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(CascaSpacing.space4),
              child: Text(
                'No fue posible cargar las variantes.',
                style: textTheme.bodyMedium?.copyWith(color: colors.danger),
              ),
            ),
          ),
      ],
    );
  }

  String? _availability(PosCatalogItemModel item, bool available) {
    if (!item.affectsInventory) return null;
    if (!available) {
      return 'Necesita ${formatQuantity(item.conversionFactor)}';
    }
    final count = formatQuantity(presentationsAvailable(item));
    return item.allowsDecimalQuantity
        ? 'Hay $count ${unitSymbol(item.unitOfMeasure)}'
        : 'Alcanza para $count';
  }
}

class _BackCard extends StatelessWidget {
  const _BackCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Semantics(
      button: true,
      label: 'Volver a los productos',
      excludeSemantics: true,
      child: Material(
        color: colors.backgroundHover,
        shape: RoundedRectangleBorder(
          borderRadius: CascaRadius.md,
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: CascaSpacing.space2,
            children: [
              CascaIcon(
                CascaIcons.arrowLeft,
                size: CascaSpacing.space6,
                color: colors.text,
              ),
              Text('Volver', style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatefulWidget {
  const _ProductCard({
    super.key,
    required this.item,
    required this.quantity,
    required this.onTap,
    this.title,
    this.tag,
    this.note,
    this.priceUnit,
    this.showImage = true,
    this.priceText,
  });

  final PosCatalogItemModel item;
  final double quantity;
  final VoidCallback? onTap;
  final String? title;
  final String? tag;
  final String? note;
  final String? priceUnit;
  final bool showImage;
  final String? priceText;

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  bool _pressed = false;

  void _setPressed(bool pressed) {
    if (mounted) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final quantity = widget.quantity;
    final onTap = widget.onTap;
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final available = onTap != null;
    final selected = quantity > 0;
    final title = widget.title ?? item.displayName;
    final tag = widget.tag;
    final note = widget.note;
    final price =
        widget.priceText ??
        (widget.priceUnit == null
            ? formatMoney(item.price)
            : '${formatMoney(item.price)} / ${widget.priceUnit}');

    return Semantics(
      button: true,
      enabled: available,
      label:
          '$title, $price'
          '${tag == null ? '' : ', $tag'}'
          '${note == null ? '' : ', $note'}'
          '${available ? '' : ', agotado'}',
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _pressed && !MediaQuery.disableAnimationsOf(context)
            ? _pressedScale
            : 1,
        duration: _pressDuration,
        child: Opacity(
          opacity: available ? 1 : _unavailableOpacity,
          child: Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: CascaRadius.md,
              side: BorderSide(color: colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              onHighlightChanged: _setPressed,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.showImage)
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(
                            color: colors.backgroundHover,
                            child: widget.showImage
                                ? CascaRemoteImage(
                                    paths: item.thumbnailPaths,
                                    iconSize: CascaSpacing.space7,
                                  )
                                : null,
                          ),
                          if (tag != null)
                            Positioned(
                              top: CascaSpacing.space2,
                              left: CascaSpacing.space2,
                              child: _Tag(tag),
                            ),
                          if (note != null)
                            Positioned(
                              left: CascaSpacing.space2,
                              bottom: CascaSpacing.space2,
                              child: _Tag(note),
                            ),
                          if (selected)
                            Positioned(
                              top: CascaSpacing.space2,
                              right: CascaSpacing.space2,
                              child: _Badge(formatQuantity(quantity)),
                            ),
                        ],
                      ),
                    ),
                  SizedBox(
                    height: _detailsHeight,
                    child: Padding(
                      padding: const EdgeInsets.all(CascaSpacing.space3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall,
                                  ),
                                ),
                                if (selected && !widget.showImage)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: CascaSpacing.space2,
                                    ),
                                    child: _Badge(formatQuantity(quantity)),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            available ? price : 'Agotado',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: CascaFontWeight.semibold,
                              color: available ? null : colors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: CascaSpacing.space2,
        vertical: CascaSpacing.space1,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: CascaRadius.lg,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: colors.textSecondary),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Container(
      constraints: const BoxConstraints(minWidth: CascaSpacing.space6),
      padding: const EdgeInsets.symmetric(
        horizontal: CascaSpacing.space2,
        vertical: CascaSpacing.space1,
      ),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: CascaRadius.lg,
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: colors.onPrimary,
          fontWeight: CascaFontWeight.semibold,
        ),
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? _unavailableOpacity : 1,
        child: CascaPressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: _pressDuration,
            padding: const EdgeInsets.symmetric(
              horizontal: CascaSpacing.space3,
              vertical: CascaSpacing.space2,
            ),
            decoration: BoxDecoration(
              color: selected ? colors.primarySoft : colors.surface,
              borderRadius: CascaRadius.lg,
              border: Border.all(
                color: selected ? colors.primary : colors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: selected ? CascaFontWeight.semibold : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
