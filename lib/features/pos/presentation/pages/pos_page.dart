import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/core/appearance/pos_only_in_stock_controller.dart';
import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/layout/fullscreen_controller.dart';
import 'package:casca_app/core/layout/sidebar_controller.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:casca_app/features/pos/domain/variant_picker_rules.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_cart_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_catalog_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_sale_provider.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_add_item.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_cart_view.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_scanner.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_shift_status.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_payment_modal.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_product_grid.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_success_modal.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_barcode_scanner.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_icon_button.dart';
import 'package:casca_app/shared/ui/casca_input.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _sidePanelBreakpoint = 840;
const double _panelWidth = 420;
const Set<String> _tapMessages = {
  offlineNoPriceMessage,
  offlineRequiredOptionsMessage,
};

class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key});

  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  String? _codeMessage;
  late final FullscreenController _fullscreen;

  @override
  void initState() {
    super.initState();
    _fullscreen = ref.read(fullscreenProvider.notifier);
    Future(() {
      if (mounted) ref.read(sidebarProvider.notifier).collapseWithoutSaving();
    });
  }

  @override
  void dispose() {
    if (_fullscreen.active) Future(_fullscreen.exit);
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _add(PosCatalogItemModel item) async {
    final outcome = await addItemToCart(context, ref, item);
    if (!mounted) return;
    final message = outcome?.message;
    setState(
      () => _codeMessage = _tapMessages.contains(message) ? message : null,
    );
  }

  Future<void> _submitCode(String text) async {
    if (text.trim().isEmpty) return;
    final outcome = await addCodeToCart(context, ref, text);
    if (!mounted || outcome == null) return;

    if (outcome.added) {
      _search.clear();
      ref.read(posCatalogProvider.notifier).setSearch('');
      _searchFocus.requestFocus();
    }
    setState(
      () => _codeMessage = outcome.added || outcome.notFound
          ? null
          : outcome.message,
    );
  }

  Future<void> _scan() {
    return showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (_) => const PosScanner(),
    );
  }

  Future<void> _openCart() async {
    final checkout = await showCascaModal<bool>(
      context: context,
      builder: (sheetContext) =>
          _CartSheet(onCheckout: () => Navigator.of(sheetContext).pop(true)),
    );
    if ((checkout ?? false) && mounted) await _checkout();
  }

  Future<void> _checkout() async {
    final total = ref.read(cartProvider).payableTotal;
    if (total == null) return;
    ref.read(saleProvider.notifier).reset();

    final completed = await showCascaModal<CompletedSale>(
      context: context,
      dismissible: false,
      builder: (_) => PosPaymentModal(totalCents: toCents(total)),
    );
    if (!mounted) return;
    ref.read(posCatalogProvider.notifier).reload();
    ref.invalidate(currentShiftProvider);

    if (completed != null) {
      await showCascaModal<void>(
        context: context,
        builder: (_) => PosSuccessModal(completed: completed),
      );
    }
  }

  Future<void> _refresh() {
    ref.invalidate(currentShiftProvider);
    return ref.read(posCatalogProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final catalog = ref.watch(posCatalogProvider);
    final cart = ref.watch(cartProvider);
    final controller = ref.read(posCatalogProvider.notifier);
    final canScan = ref.watch(barcodeCameraProvider) != null;
    final codeMessage = _codeMessage;
    final fullscreen = ref.watch(fullscreenProvider);
    final onlyInStock =
        ref.watch(posOnlyInStockProvider) && catalog.search.isEmpty;
    final items = onlyInStock
        ? catalog.items.where(isListedInStock).toList()
        : catalog.items;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _sidePanelBreakpoint;
        final error = catalog.error;

        final products = Padding(
          padding: const EdgeInsets.all(CascaSpacing.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CascaSpacing.space3,
            children: [
              if (!wide) const PosShiftStatus(),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: CascaSpacing.space2,
                  children: [
                    Expanded(
                      child: CascaInput(
                        controller: _search,
                        hintText: 'Buscar por nombre, SKU o código de barras',
                        iconStart: CascaIcons.magnifyingGlass,
                        clearable: true,
                        textInputAction: TextInputAction.search,
                        focusNode: _searchFocus,
                        onChanged: (text) {
                          if (_codeMessage != null) {
                            setState(() => _codeMessage = null);
                          }
                          controller.setSearch(text);
                        },
                        onFieldSubmitted: _submitCode,
                        action: canScan
                            ? CascaInputButton(
                                label: 'Escanear código de barras',
                                icon: CascaIcons.barcode,
                                onPressed: _scan,
                              )
                            : null,
                      ),
                    ),
                    AspectRatio(
                      aspectRatio: 1,
                      child: CascaIconButton(
                        icon: fullscreen
                            ? CascaIcons.arrowsIn
                            : CascaIcons.arrowsOut,
                        label: fullscreen
                            ? 'Salir de pantalla completa'
                            : 'Pantalla completa',
                        size: null,
                        onPressed: _fullscreen.toggle,
                      ),
                    ),
                  ],
                ),
              ),
              if (codeMessage != null)
                Text(
                  codeMessage,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.danger),
                ),
              if (!wide && cart.notice != null)
                Text(
                  cart.notice!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.warning),
                ),
              if (error != null) ...[
                Text(
                  apiErrorMessage(error, 'No fue posible obtener el catálogo.'),
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: colors.danger),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: CascaButton(
                    label: 'Reintentar',
                    variant: CascaButtonVariant.secondary,
                    onPressed: controller.reload,
                  ),
                ),
              ],
              Expanded(
                child: CascaRefresh(
                  onRefresh: _refresh,
                  child:
                      items.isEmpty && !catalog.loading && !catalog.hasNextPage
                      ? error != null
                            ? const _Pullable(child: SizedBox.shrink())
                            : _Pullable(
                                child: Text(
                                  catalog.search.isNotEmpty
                                      ? 'No se encontraron productos.'
                                      : onlyInStock && catalog.items.isNotEmpty
                                      ? 'No hay productos con existencias.'
                                      : 'Aún no hay productos en tu catálogo.',
                                  textAlign: TextAlign.center,
                                ),
                              )
                      : PosProductGrid(
                          items: items,
                          loading: catalog.loading,
                          hasNextPage: catalog.hasNextPage,
                          quantityOf: cart.quantityOf,
                          onAdd: _add,
                          onLoadMore: controller.loadMore,
                        ),
                ),
              ),
            ],
          ),
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: products),
              _CartPanel(onCheckout: _checkout),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: products),
            if (cart.lines.isNotEmpty) _CartBar(onPressed: _openCart),
          ],
        );
      },
    );
  }
}

class _Pullable extends StatelessWidget {
  const _Pullable({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(hasScrollBody: false, child: Center(child: child)),
      ],
    );
  }
}

class _CartPanel extends ConsumerWidget {
  const _CartPanel({required this.onCheckout});

  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final hasLines = ref.watch(cartProvider.select((c) => c.lines.isNotEmpty));

    return Container(
      width: _panelWidth,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(left: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(CascaSpacing.space4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Venta actual',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (hasLines)
                  CascaButton(
                    label: 'Vaciar',
                    size: CascaButtonSize.sm,
                    variant: CascaButtonVariant.text,
                    onPressed: ref.read(cartProvider.notifier).clear,
                  ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(
              CascaSpacing.space4,
              0,
              CascaSpacing.space4,
              CascaSpacing.space4,
            ),
            child: PosShiftStatus(),
          ),
          const Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: CascaSpacing.space4),
              child: PosCartLines(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(CascaSpacing.space4),
            child: PosCartFooter(onCheckout: onCheckout),
          ),
        ],
      ),
    );
  }
}

class _CartSheet extends ConsumerWidget {
  const _CartSheet({required this.onCheckout});

  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasLines = ref.watch(cartProvider.select((c) => c.lines.isNotEmpty));

    return CascaModal(
      title: 'Venta actual',
      actions: [
        if (hasLines)
          CascaButton(
            label: 'Vaciar',
            variant: CascaButtonVariant.text,
            onPressed: ref.read(cartProvider.notifier).clear,
          ),
        SizedBox(
          width: double.infinity,
          child: PosCartFooter(onCheckout: onCheckout),
        ),
      ],
      child: const PosCartLines(),
    );
  }
}

class _CartBar extends ConsumerWidget {
  const _CartBar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final cart = ref.watch(cartProvider);
    final count = cart.lines.length;
    final total = cart.preview?.finalTotal;
    final summary =
        '$count ${count == 1 ? 'producto' : 'productos'}'
        '${total == null ? '' : ' · ${formatMoney(total)}'}';

    return Container(
      padding: const EdgeInsets.all(CascaSpacing.space3),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: CascaButton(
        label: 'Ver venta · $summary',
        size: CascaButtonSize.lg,
        fullWidth: true,
        onPressed: onPressed,
      ),
    );
  }
}
