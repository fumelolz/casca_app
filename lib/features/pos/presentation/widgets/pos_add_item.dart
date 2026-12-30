import 'dart:async';

import 'package:casca_app/core/errors/api_error_message.dart';
import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/data/pos_catalog_source.dart';
import 'package:casca_app/core/sync/offline_mode.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/combo_rules.dart';
import 'package:casca_app/features/pos/domain/line_options.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:casca_app/core/utils/scan_rules.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_cart_provider.dart';
import 'package:casca_app/features/pos/presentation/providers/pos_price_list_provider.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_combo_panel.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_options_panel.dart';
import 'package:casca_app/features/pos/presentation/widgets/pos_quantity_modal.dart';
import 'package:casca_app/shared/ui/casca_modal.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const int _notFoundStatus = 404;

class AddOutcome {
  const AddOutcome(this.message, {this.added = false, this.notFound = false});

  final String message;
  final bool added;
  final bool notFound;
}

Future<AddOutcome?> addItemToCart(
  BuildContext context,
  WidgetRef ref,
  PosCatalogItemModel item,
) async {
  final name = item.displayName;
  final offline = ref.read(offlineModeProvider);
  final combo = item.combo;
  if (offline && combo != null) return const AddOutcome(offlineComboMessage);
  if (offline && item.metalPriceMissing) {
    return const AddOutcome(offlineNoMetalPriceMessage);
  }
  if (offline && item.price <= 0) {
    return const AddOutcome(offlineNoPriceMessage);
  }
  if (offline && requiresOptions(item.modifierGroups)) {
    return const AddOutcome(offlineRequiredOptionsMessage);
  }
  if (!isAvailable(item)) return AddOutcome('$name está agotado.');
  final controller = ref.read(cartProvider.notifier);

  var quantity = 1.0;
  double? metalPrice;
  double? customPrice;
  if (item.allowsDecimalQuantity) {
    final typed = await showCascaModal<WeighedQuantity>(
      context: context,
      size: CascaModalSize.sm,
      builder: (_) => PosQuantityModal(
        item: item,
        canEditPrice: !offline && ref.read(canCustomPriceProvider),
      ),
    );
    if (typed == null || !context.mounted) return null;
    quantity = typed.quantity;
    metalPrice = typed.metalPrice;
    customPrice = typed.customPrice;
  }

  var options = const LineOptions();
  if (!offline && item.modifierGroups.isNotEmpty) {
    final chosen = await showPosOptions(
      context,
      item: item,
      unitPrice: customPrice ?? priceWithMetal(item, metalPrice),
      quantity: quantity,
    );
    if (chosen == null || !context.mounted) return null;
    options = chosen.options;
    quantity = chosen.quantity;
  }

  var selections = const <ComboSelection>[];
  if (combo != null && needsComboPanel(combo)) {
    final chosen = await showPosCombo(
      context,
      item: item,
      unitPrice: item.price,
    );
    if (chosen == null || !context.mounted) return null;
    selections = chosen.selections;
    quantity = chosen.quantity;
  } else if (combo != null) {
    selections = comboSelections(combo, initialPieces(combo));
  }

  final before = ref.read(cartProvider).quantityOf(item);
  controller.add(item, quantity, metalPrice, customPrice, options, selections);
  if (ref.read(cartProvider).quantityOf(item) <= before) {
    return AddOutcome('No hay más existencias de $name.');
  }
  unawaited(HapticFeedback.lightImpact());
  return AddOutcome('Agregado: $name', added: true);
}

Future<AddOutcome?> addCodeToCart(
  BuildContext context,
  WidgetRef ref,
  String raw,
) async {
  final code = normalizeScannedCode(raw);
  final PosCatalogItemModel item;
  try {
    item = await ref
        .read(posCatalogSourceProvider)
        .findByCode(code, priceListId: ref.read(cartProvider).priceListId);
  } catch (error) {
    final notFound =
        error is ApiException && error.statusCode == _notFoundStatus;
    return AddOutcome(
      notFound
          ? 'No hay un producto con el código $code.'
          : apiErrorMessage(error, 'No fue posible buscar el código.'),
      notFound: notFound,
    );
  }
  if (!context.mounted) return null;
  return addItemToCart(context, ref, item);
}
