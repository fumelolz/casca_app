import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/auth/auth_controller.dart';
import 'package:casca_app/core/layout/kept_scroll.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/features/products/data/models/product_list_item_model.dart';
import 'package:casca_app/features/products/data/product_repository.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/features/products/domain/product_list_rules.dart';
import 'package:casca_app/features/products/presentation/providers/product_list_provider.dart';
import 'package:casca_app/features/products/presentation/widgets/product_label_modal.dart';
import 'package:casca_app/features/products/presentation/widgets/product_thumbnail.dart';
import 'package:casca_app/features/products/presentation/widgets/stock_level_indicator.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_filter_bar.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:casca_app/shared/ui/casca_select.dart';
import 'package:casca_app/shared/ui/casca_table.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const String _emptyValue = '—';
const double _thumbnailMinCellWidth = 200;
const double _stockColumnWidth = 92;

final _columns = <CascaTableColumn<ProductListItemModel>>[
  CascaTableColumn(
    id: ProductSortField.name.name,
    header: 'Producto',
    flex: 4,
    sortable: true,
    showOnCompact: true,
    cellBuilder: (context, product) => _NameCell(product),
  ),
  CascaTableColumn(
    id: 'price',
    header: 'Precio de venta',
    flex: 2,
    align: CascaTableAlign.end,
    cellBuilder: (context, product) => _PriceCell(product),
  ),
  CascaTableColumn(
    id: 'cost',
    header: 'Costo promedio',
    flex: 2,
    align: CascaTableAlign.end,
    cellBuilder: (context, product) => _AmountText(
      product.isCombo
          ? _emptyValue
          : product.hasVariants
          ? 'Varía'
          : '${formatMoney(product.averageCost)}${_priceNote(product)}',
    ),
  ),
  CascaTableColumn(
    id: 'margin',
    header: 'Margen',
    flex: 2,
    align: CascaTableAlign.end,
    cellBuilder: (context, product) => _MarginCell(product),
  ),
  CascaTableColumn(
    id: ProductSortField.stock.name,
    header: 'Stock',
    width: _stockColumnWidth,
    sortable: true,
    showOnCompact: true,
    cellBuilder: (context, product) =>
        product.isService || product.isCombo || !product.tracksInventory
        ? const _AmountText(_emptyValue)
        : StockLevelIndicator(
            stock: product.stock,
            minimumStock: product.minimumStock,
            maximumStock: product.maximumStock,
            unit: stockUnitLabel(product.unitOfMeasure),
          ),
  ),
];

String _priceNote(ProductListItemModel product) =>
    '${priceUnitSuffix(product.unitOfMeasure)}${includesSilver(product.includedMetal) ? '\n+ plata' : ''}';

class ProductListPage extends ConsumerStatefulWidget {
  const ProductListPage({super.key});

  @override
  ConsumerState<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends ConsumerState<ProductListPage> {
  Set<String> _selected = {};
  late final _search = TextEditingController(
    text: ref.read(productListQueryProvider).search,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(Set<String> selected) {
    if (mounted) setState(() => _selected = selected);
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(productListQueryProvider);
    final products = ref.watch(productListProvider);
    final page = products.value;
    final failed = products.hasError && page == null;
    final queryController = ref.read(productListQueryProvider.notifier);
    final session = ref.watch(authControllerProvider.select((s) => s.session));
    final canCreate = session?.hasPermission('product.create') ?? false;
    final canUpdate = session?.hasPermission('product.update') ?? false;

    return CascaRefresh(
      onRefresh: ref.read(productListProvider.notifier).refresh,
      child: KeptScroll(
        id: 'products',
        builder: (scroll) => SingleChildScrollView(
          controller: scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: pagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CascaPageHeader(
                title: 'Productos',
                subtitle: 'Consulta los productos y su inventario.',
                action: canCreate
                    ? Wrap(
                        spacing: CascaSpacing.space3,
                        runSpacing: CascaSpacing.space2,
                        children: [
                          CascaButton(
                            label: 'Nuevo combo',
                            variant: CascaButtonVariant.secondary,
                            onPressed: () => context.go(AppRoutes.comboNew),
                          ),
                          CascaButton(
                            label: 'Agregar producto',
                            onPressed: () => context.go(AppRoutes.productNew),
                          ),
                        ],
                      )
                    : null,
              ),
              const SizedBox(height: CascaSpacing.space5),
              CascaFilterBar(
                searchController: _search,
                searchHint: 'Buscar por nombre, SKU o código...',
                onSearchChanged: queryController.setSearch,
                filter: CascaSelect<bool>(
                  options: const [
                    CascaSelectOption(value: false, label: 'Activos'),
                    CascaSelectOption(value: true, label: 'Archivados'),
                  ],
                  value: query.archived,
                  onChanged: queryController.setArchived,
                ),
              ),
              const SizedBox(height: CascaSpacing.space4),
              CascaTable<ProductListItemModel>(
                columns: _columns,
                rowActions: [
                  CascaTableRowAction(
                    label: 'Imprimir etiquetas',
                    icon: CascaIcons.print,
                    onSelected: (product) =>
                        showProductLabelModal(context, [product.id]),
                  ),
                  if (canUpdate)
                    CascaTableRowAction(
                      label: 'Editar',
                      icon: CascaIcons.pencilSimple,
                      onSelected: (product) => context.go(
                        product.isCombo
                            ? AppRoutes.comboEditFor(product.id)
                            : AppRoutes.productEditFor(product.id),
                      ),
                    ),
                ],
                selectedKeys: _selected,
                onSelectionChanged: _select,
                bulkActions: [
                  CascaTableBulkAction(
                    label: 'Imprimir',
                    icon: CascaIcons.print,
                    onPressed: () => showProductLabelModal(
                      context,
                      _selected.toList(),
                      onPrinted: () => _select({}),
                    ),
                  ),
                  CascaTableBulkAction(
                    label: 'Quitar',
                    icon: CascaIcons.xmark,
                    onPressed: () => _select({}),
                  ),
                ],
                rows: page?.items ?? const [],
                rowKey: (product) => product.id,
                onRowTap: (product) =>
                    context.go(AppRoutes.productDetailFor(product.id)),
                loading: products.isLoading,
                errorMessage: failed
                    ? 'No fue posible obtener los productos.'
                    : null,
                onRetry: () => ref.invalidate(productListProvider),
                emptyTitle: query.search.isEmpty
                    ? 'No existen productos.'
                    : 'No se encontraron productos.',
                emptyMessage: query.search.isEmpty
                    ? null
                    : 'Prueba con otra búsqueda.',
                sort: query.sort == ProductSortField.created
                    ? null
                    : CascaTableSort(
                        query.sort.name,
                        query.descending
                            ? CascaSortDirection.desc
                            : CascaSortDirection.asc,
                      ),
                onSortChanged: (sort) => sort == null
                    ? queryController.resetSort()
                    : queryController.setSort(
                        ProductSortField.values.byName(sort.columnId),
                        descending: sort.direction == CascaSortDirection.desc,
                      ),
                page: query.page,
                pageSize: query.pageSize,
                totalItems: page?.totalCount,
                onPageChanged: queryController.setPage,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NameCell extends StatelessWidget {
  const _NameCell(this.product);

  final ProductListItemModel product;

  @override
  Widget build(BuildContext context) {
    final variants = product.variantCount == 1
        ? '1 variante'
        : '${product.variantCount} variantes';

    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          if (constraints.maxWidth >= _thumbnailMinCellWidth) ...[
            ProductThumbnail(image: product.image),
            const SizedBox(width: CascaSpacing.space3),
          ],
          Expanded(
            child: CascaTableTwoLineCell(
              title: product.name,
              subtitle: product.isCombo
                  ? 'Combo · ${product.sku}'
                  : product.hasVariants
                  ? '${product.sku} · $variants'
                  : product.sku,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceCell extends StatelessWidget {
  const _PriceCell(this.product);

  final ProductListItemModel product;

  @override
  Widget build(BuildContext context) {
    final maxPrice = product.maxPrice;
    final hasRange =
        product.hasVariants && maxPrice != null && maxPrice > product.price;

    final price = hasRange
        ? '${formatMoney(product.price)} – ${formatMoney(maxPrice)}'
        : formatMoney(product.price);
    return _AmountText('$price${_priceNote(product)}');
  }
}

class _MarginCell extends StatelessWidget {
  const _MarginCell(this.product);

  final ProductListItemModel product;

  @override
  Widget build(BuildContext context) {
    if (product.isCombo) return const _AmountText(_emptyValue);
    if (product.hasVariants) return const _AmountText('Varía');

    final margin = profitMargin(
      product.price,
      product.averageCost,
      allowZeroCost: product.isService || !product.tracksInventory,
    );
    if (margin == null) return const _AmountText(_emptyValue);

    final colors = context.casca;
    final sign = margin.amount < 0 ? '-' : '+';
    final percentage =
        margin.percentage == null || includesSilver(product.includedMetal)
        ? ''
        : ' (${margin.percentage}%)';

    return _AmountText(
      '$sign${formatMoney(margin.amount.abs())}${priceUnitSuffix(product.unitOfMeasure)}$percentage',
      color: switch (margin.tone) {
        ProfitTone.positive => colors.success,
        ProfitTone.negative => colors.danger,
        ProfitTone.neutral => colors.textSecondary,
      },
    );
  }
}

class _AmountText extends StatelessWidget {
  const _AmountText(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.end,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
    );
  }
}
