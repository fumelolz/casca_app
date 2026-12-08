import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/appearance/pos_show_images_controller.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_catalog_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_cart_provider.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _targetCardWidth = 140;
const double _detailsHeight = 76;
const double _imageHeightRatio = 0.75;
const double _compactHeaderHeight = CascaSpacing.space8;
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

  @override
  void didUpdateWidget(PosProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.items, widget.items)) _open = null;
  }

  void _close() => setState(() => _open = null);

  void _tap(PosCatalogItemModel item) {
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
    final showImages = ref.watch(posShowImagesProvider);

    return PopScope(
      canPop: open == null,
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
                (showImages
                    ? cardWidth * _imageHeightRatio
                    : _compactHeaderHeight) +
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
            child: open == null
                ? _catalog(delegate)
                : _presentations(open, delegate),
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
  });

  final PosCatalogItemModel item;
  final double quantity;
  final VoidCallback? onTap;
  final String? title;
  final String? tag;
  final String? note;
  final String? priceUnit;
  final bool showImage;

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
    final price = widget.priceUnit == null
        ? formatMoney(item.price)
        : '${formatMoney(item.price)} / ${widget.priceUnit}';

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
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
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
