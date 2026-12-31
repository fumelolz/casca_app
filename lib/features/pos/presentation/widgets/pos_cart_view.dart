import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/cash_registers/current_shift_providers.dart';
import 'package:casca_app/features/pos/data/models/sale_model.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/data/pos_catalog_source.dart';
import 'package:casca_app/core/sales/sale_combo.dart';
import 'package:casca_app/features/pos/domain/combo_rules.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_cart_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_customer_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_price_list_provider.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_customer_field.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_combo_panel.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_options_panel.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_price_list_field.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_price_modal.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_referrer_field.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/shared/ui/casca_action_menu.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:casca_app/shared/ui/casca_pressable.dart';
import 'package:casca_app/shared/ui/casca_quantity_stepper.dart';
import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:casca_app/shared/ui/casca_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const double _imageSize = 44;
const double _menuSize = 44;
const double _totalSkeletonWidth = 112;
const int _ivaRated = 0;
const int _ivaZero = 1;
const int _ivaExempt = 2;
const int _iepsRate = 1;
const int _iepsFee = 2;

class PosCartLines extends ConsumerWidget {
  const PosCartLines({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final cart = ref.watch(cartProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PosCustomerField(),
        const PosReferrerField(),
        const PosPriceListField(),
        if (cart.lines.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space7),
            child: Column(
              spacing: CascaSpacing.space2,
              children: [
                CascaIcon(
                  CascaIcons.basketShopping,
                  size: CascaSpacing.space7,
                  color: colors.textMuted,
                ),
                Text('Tu venta está vacía', style: textTheme.titleMedium),
                Text(
                  'Agrega productos para iniciar la venta.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          for (final line in cart.lines)
            _CartLineTile(
              key: ValueKey('cart-line-${line.key}'),
              line: line,
              preview: cart.previewFor(line),
              error: cart.lineErrors[line.key],
            ),
      ],
    );
  }
}

class _CartLineTile extends ConsumerWidget {
  const _CartLineTile({
    super.key,
    required this.line,
    required this.preview,
    required this.error,
  });

  final CartLine line;
  final SalePreviewLineModel? preview;
  final String? error;

  List<String> _taxes() {
    final preview = this.preview;
    if (preview == null) return const [];
    final iva = formatMoney(preview.lineIva);
    final ieps = formatMoney(preview.lineIeps);
    final ivaRate = formatQuantity((preview.ivaRateValue ?? 0) * 100);

    return [
      if (preview.ivaType == _ivaRated) 'IVA $ivaRate% · $iva',
      if (preview.ivaType == _ivaZero) 'IVA tasa cero · $iva',
      if (preview.ivaType == _ivaExempt) 'IVA exento · $iva',
      if (preview.iepsFactorType == _iepsRate)
        'IEPS ${formatQuantity((preview.iepsRateValue ?? 0) * 100)}% · $ieps',
      if (preview.iepsFactorType == _iepsFee)
        'IEPS cuota ${formatMoney(preview.iepsRateValue ?? 0)} · $ieps',
    ];
  }

  Future<void> _changePrice(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(cartProvider.notifier);
    final pricing = await showCascaModal<LinePricing>(
      context: context,
      size: CascaModalSize.sm,
      builder: (_) => PosPriceModal(line: line),
    );
    if (pricing != null) controller.setLinePricing(line, pricing);
  }

  Future<PosCatalogItemModel> _latestCombo(WidgetRef ref) async {
    try {
      final latest = await ref
          .read(posCatalogSourceProvider)
          .findByCode(
            line.item.sku,
            priceListId: ref.read(cartProvider).priceListId,
          );
      return latest.combo != null && latest.productId == line.item.productId
          ? latest
          : line.item;
    } catch (_) {
      return line.item;
    }
  }

  Future<void> _editCombo(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(cartProvider.notifier);
    final unitPrice = preview?.unitPrice ?? line.unitPrice;
    final item = await _latestCombo(ref);
    if (!context.mounted) return;
    final chosen = await showPosCombo(
      context,
      item: item,
      unitPrice: roundTo(unitPrice - line.extrasTotal, 2),
      quantity: line.quantity,
      selections: line.combo,
      isEdit: true,
    );
    if (chosen == null) return;
    controller.updateCombo(line, item, chosen.selections, chosen.quantity);
  }

  Future<void> _editOptions(BuildContext context, WidgetRef ref) async {
    if (line.isCombo) return _editCombo(context, ref);
    final controller = ref.read(cartProvider.notifier);
    final unitPrice = preview?.unitPrice ?? line.unitPrice;
    final chosen = await showPosOptions(
      context,
      item: line.item,
      unitPrice: roundTo(unitPrice - line.options.total, 2),
      quantity: line.quantity,
      options: line.options,
      isEdit: true,
    );
    if (chosen == null) return;
    controller.updateOptions(line, chosen.options, chosen.quantity);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: colors.textSecondary);
    final controller = ref.read(cartProvider.notifier);
    final lists = ref.watch(posPriceListsProvider).value ?? const [];
    final offline = ref.watch(offlineModeProvider);
    final canEditPrice =
        !offline && (ref.watch(canCustomPriceProvider) || lists.isNotEmpty);
    final salePriceListId = ref.watch(
      cartProvider.select((cart) => cart.priceListId),
    );
    final priceListId = line.priceListId ?? salePriceListId;
    final priceLabel = line.customPrice != null
        ? 'Personalizado'
        : priceListId == publicPriceListId
        ? 'Público'
        : lists.where((list) => list.id == priceListId).firstOrNull?.name;
    final name = line.item.displayName;
    final error = this.error;
    final total = preview?.lineTotal;
    final unitPrice = preview?.unitPrice ?? line.unitPrice;
    final byGram = line.item.unitOfMeasure == 3;
    final metalPrice = preview?.metalPrice;
    final canOnlyAddNote =
        !line.isCombo &&
        line.options.isEmpty &&
        line.item.modifierGroups.isEmpty;
    final atStockLimit =
        (line.isCombo || line.item.stockLimits) &&
        !controller.canIncrease(line);

    final price = Text.rich(
      TextSpan(
        text: '${formatMoney(unitPrice)} ${byGram ? 'por gramo' : 'c/u'}',
        children: [
          if (priceLabel != null)
            TextSpan(
              text: ' · $priceLabel',
              style: TextStyle(
                color: colors.info,
                fontWeight: CascaFontWeight.medium,
              ),
            ),
        ],
      ),
      style: muted,
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: CascaSpacing.space4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CascaSpacing.space3,
        children: [
          ClipRRect(
            borderRadius: CascaRadius.sm,
            child: SizedBox.square(
              dimension: _imageSize,
              child: ColoredBox(
                color: colors.backgroundHover,
                child: CascaRemoteImage(paths: line.item.thumbnailPaths),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: CascaSpacing.space3,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: CascaSpacing.space1,
                        children: [
                          Text(
                            name,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: CascaFontWeight.medium,
                            ),
                          ),
                          if (canEditPrice)
                            Semantics(
                              button: true,
                              label: 'Cambiar precio de $name',
                              value: [
                                '${formatMoney(unitPrice)} ${byGram ? 'por gramo' : 'por unidad'}',
                                ?priceLabel,
                              ].join(', '),
                              onTap: () => _changePrice(context, ref),
                              excludeSemantics: true,
                              child: MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: CascaPressable(
                                  onTap: () => _changePrice(context, ref),
                                  child: price,
                                ),
                              ),
                            )
                          else
                            price,
                          if (metalPrice != null)
                            Text(
                              'Plata ${formatMoney(metalPrice)}/g',
                              style: muted,
                            ),
                          for (final tax in _taxes()) Text(tax, style: muted),
                          if (!canOnlyAddNote)
                            _LineOptionsLink(
                              line: line,
                              onTap: offline
                                  ? null
                                  : () => _editOptions(context, ref),
                            ),
                        ],
                      ),
                    ),
                    CascaActionMenu(
                      semanticLabel: 'Acciones de $name',
                      sections: [
                        CascaActionMenuSection(
                          items: [
                            if (canOnlyAddNote && !offline)
                              CascaActionMenuItem(
                                id: 'note',
                                label: 'Agregar nota',
                                icon: CascaIcons.clipboardList,
                                onSelected: () => _editOptions(context, ref),
                              ),
                            if (canEditPrice)
                              CascaActionMenuItem(
                                id: 'price',
                                label: 'Cambiar precio',
                                icon: CascaIcons.pencilSimple,
                                onSelected: () => _changePrice(context, ref),
                              ),
                            if (offline && !hasPublicPrice(line))
                              CascaActionMenuItem(
                                id: 'public-price',
                                label: 'Usar precio público',
                                icon: CascaIcons.tags,
                                onSelected: () =>
                                    controller.usePublicPrices(line),
                              ),
                            if (offline &&
                                !line.isCombo &&
                                !line.options.isEmpty)
                              CascaActionMenuItem(
                                id: 'clear-options',
                                label: 'Quitar opciones y nota',
                                icon: CascaIcons.xmark,
                                onSelected: () => controller.updateOptions(
                                  line,
                                  const LineOptions(),
                                  line.quantity,
                                ),
                              ),
                            CascaActionMenuItem(
                              id: 'remove',
                              label: 'Quitar',
                              icon: CascaIcons.trash,
                              danger: true,
                              onSelected: () => controller.remove(line),
                            ),
                          ],
                        ),
                      ],
                      child: SizedBox.square(
                        dimension: _menuSize,
                        child: Center(
                          child: CascaIcon(
                            CascaIcons.dotsThreeVertical,
                            size: CascaSpacing.space5,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: CascaSpacing.space3,
                  children: [
                    CascaQuantityStepper(
                      value: line.quantity,
                      subject: name,
                      decimals: line.item.allowsDecimalQuantity,
                      removesOnDecrease: line.quantity <= 1,
                      onChanged: (typed) => controller.type(line, typed),
                      onDecrease: () => controller.decrease(line),
                      onIncrease: controller.canIncrease(line)
                          ? () => controller.increase(line)
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        total == null ? '--' : formatMoney(total),
                        textAlign: TextAlign.end,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: CascaFontWeight.semibold,
                        ),
                      ),
                    ),
                  ],
                ),
                if (atStockLimit)
                  Text(
                    'Máximo disponible',
                    style: textTheme.bodySmall?.copyWith(color: colors.warning),
                  ),
                if (error != null)
                  Text(
                    error,
                    style: textTheme.bodySmall?.copyWith(color: colors.danger),
                  ),
                if (error != null && line.isCombo && !offline)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: CascaLink(
                      label: 'Revisar combo',
                      onTap: () => _editCombo(context, ref),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LineOptionsLink extends StatelessWidget {
  const _LineOptionsLink({required this.line, required this.onTap});

  final CartLine line;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tap = onTap;
    final options = line.options;
    final empty = options.isEmpty && !line.isCombo;
    if (empty && tap == null) return const SizedBox.shrink();

    final label = line.isCombo
        ? [
            for (final (:text, :price) in comboPieceDetails(
              selectionPieces(line.combo),
            ))
              price > 0 ? '$text +${formatShortMoney(price)}' : text,
          ].join('\n')
        : empty
        ? 'Agregar opciones, nota'
        : [
            if (options.modifiers.isNotEmpty)
              options.modifiers.map((modifier) => modifier.label).join(', '),
            if (options.note case final note?) 'Nota: $note',
          ].join('\n');
    final text = Text(
      label,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: context.casca.textSecondary),
    );
    if (tap == null) return text;

    return Semantics(
      button: true,
      label: empty
          ? '$label a ${line.item.displayName}'
          : line.isCombo
          ? 'Editar lo elegido en ${line.item.displayName}'
          : 'Cambiar opciones de ${line.item.displayName}',
      value: empty ? null : label,
      onTap: tap,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: CascaPressable(onTap: tap, child: text),
      ),
    );
  }
}

class PosCartFooter extends ConsumerWidget {
  const PosCartFooter({super.key, required this.onCheckout});

  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final cart = ref.watch(cartProvider);
    final taxesShown =
        cart.preview != null &&
        (cart.preview!.ivaTotal != 0 || cart.preview!.iepsTotal != 0);
    final shiftOpen = ref.watch(currentShiftProvider).value != null;
    final preview = cart.preview;
    final total = cart.payableTotal;
    final block = ref.watch(offlineModeProvider) && cart.lines.isNotEmpty
        ? offlineSaleBlock(
            cart.lines,
            priceListId: cart.priceListId,
            hasCustomer: ref.watch(saleCustomerProvider) != null,
            timeLeft: ref.watch(offlineTimeLeftProvider),
          )
        : null;

    Widget row(String label, double amount, {bool strong = false}) {
      final style = strong
          ? textTheme.titleLarge
          : textTheme.bodySmall?.copyWith(color: colors.textSecondary);
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(formatMoney(amount), style: style),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CascaSpacing.space2,
      children: [
        if (cart.calculating)
          Semantics(
            label: 'Calculando total',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total', style: textTheme.titleLarge),
                const CascaSkeleton(
                  width: _totalSkeletonWidth,
                  height: CascaSpacing.space6,
                ),
              ],
            ),
          ),
        if (block != null)
          Text(
            block,
            style: textTheme.bodySmall?.copyWith(color: colors.warning),
          )
        else if (cart.previewError != null) ...[
          Text(
            'No fue posible calcular el total.',
            style: textTheme.bodySmall?.copyWith(color: colors.danger),
          ),
          CascaButton(
            label: 'Reintentar',
            variant: CascaButtonVariant.secondary,
            onPressed: ref.read(cartProvider.notifier).retryPreview,
          ),
        ],
        if (preview != null) ...[
          if (taxesShown) ...[
            row('Subtotal', preview.subtotal),
            if (preview.discountTotal != 0)
              row('Descuento', preview.discountTotal),
            row('IVA', preview.ivaTotal),
            if (preview.iepsTotal != 0) row('IEPS', preview.iepsTotal),
            if (preview.roundingAdjustment != 0)
              row('Ajuste por redondeo', preview.roundingAdjustment),
          ],
          row('Total', preview.finalTotal, strong: true),
        ],
        CascaButton(
          label: total == null ? 'Cobrar' : 'Cobrar ${formatMoney(total)}',
          size: CascaButtonSize.lg,
          fullWidth: true,
          onPressed: total == null || !shiftOpen || block != null
              ? null
              : onCheckout,
        ),
      ],
    );
  }
}
