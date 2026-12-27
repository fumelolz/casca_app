import 'dart:math' as math;

import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';
import 'package:casca_app/features/pos/data/models/sale_model.dart';

const int _quantityDecimals = 3;
const int _amountDecimals = 2;

const String publicPriceListId = '00000000-0000-0000-0000-000000000000';

class LinePricing {
  const LinePricing({this.customPrice, this.priceListId});

  final double? customPrice;
  final String? priceListId;
}

class CartLine {
  const CartLine({
    required this.item,
    required this.quantity,
    this.customPrice,
    this.priceListId,
    this.metalPrice,
  });

  final PosCatalogItemModel item;
  final double quantity;
  final double? customPrice;
  final String? priceListId;
  final double? metalPrice;

  double get catalogPrice => priceWithMetal(item, metalPrice);

  double get unitPrice => customPrice ?? catalogPrice;

  String get key => [
    item.productId,
    item.productVariantId ?? '',
    item.sellableItemId,
    customPrice ?? '',
    customPrice == null ? priceListId ?? '' : '',
    metalPrice ?? '',
  ].join('|');

  CartLine withQuantity(double quantity) {
    return CartLine(
      item: item,
      quantity: quantity,
      customPrice: customPrice,
      priceListId: priceListId,
      metalPrice: metalPrice,
    );
  }

  CartLine withPricing(LinePricing pricing) {
    return CartLine(
      item: item,
      quantity: quantity,
      customPrice: pricing.customPrice,
      priceListId: pricing.priceListId,
      metalPrice: metalPrice,
    );
  }
}

double priceWithMetal(PosCatalogItemModel item, double? metalPrice) {
  if (!item.includesMetal || metalPrice == null) return item.price;
  return roundTo(item.price - (item.metalPrice ?? 0) + metalPrice, 2);
}

bool includesMetal(List<CartLine> lines) =>
    lines.any((line) => line.item.includesMetal);

bool canTotalLocally(List<CartLine> lines, String? salePriceListId) {
  return salePriceListId == null &&
      lines.every(
        (line) => line.priceListId == null && !line.item.fromPriceList,
      );
}

List<CartLine> repriceLine(
  List<CartLine> lines,
  CartLine line,
  LinePricing pricing, {
  String? salePriceListId,
}) {
  final result = <CartLine>[];
  for (final other in lines) {
    final next = other.key == line.key
        ? other.withPricing(
            _withoutRedundantPrice(other, pricing, salePriceListId),
          )
        : other;
    final index = result.indexWhere((added) => added.key == next.key);
    if (index == -1) {
      result.add(next);
    } else {
      result[index] = result[index].withQuantity(
        roundQuantity(result[index].quantity + next.quantity),
      );
    }
  }
  return result;
}

LinePricing _withoutRedundantPrice(
  CartLine line,
  LinePricing pricing,
  String? salePriceListId,
) {
  final usesCatalogPrice =
      salePriceListId == null &&
      pricing.priceListId == null &&
      !line.item.fromPriceList;
  return usesCatalogPrice && pricing.customPrice == line.catalogPrice
      ? const LinePricing()
      : pricing;
}

bool isAvailable(PosCatalogItemModel item) {
  if (!item.stockLimits) return true;
  return item.allowsDecimalQuantity
      ? item.quantity > 0
      : item.quantity + 1e-6 >= item.conversionFactor;
}

bool hasStock(PosCatalogItemModel item) =>
    !item.stockLimits || item.quantity > 0;

int presentationsInCart(List<CartLine> lines, PosCatalogItemModel group) =>
    lines
        .where((line) => _sharesStock(line.item, group))
        .map((line) => line.item.sellableItemId)
        .toSet()
        .length;

bool _sharesStock(PosCatalogItemModel a, PosCatalogItemModel b) {
  final variant = a.productVariantId;
  return variant == null || variant.isEmpty
      ? a.id == b.id
      : variant == b.productVariantId;
}

double presentationsAvailable(PosCatalogItemModel item) {
  if (item.conversionFactor <= 0) return 0;
  final available = item.quantity / item.conversionFactor;
  final precision = item.allowsDecimalQuantity ? 1000 : 1;
  return math.max(0, (available * precision + 1e-6).floor() / precision);
}

String unitSymbol(int unitOfMeasure) => switch (unitOfMeasure) {
  1 => 'kg',
  2 => 'm',
  3 => 'g',
  _ => 'pz',
};

String presentationLabel(PosCatalogItemModel item) {
  final name = item.presentationName?.trim() ?? '';
  if (name.isNotEmpty) return name;
  return switch (item.unitOfMeasure) {
    1 => 'Kilogramo',
    2 => 'Metro',
    3 => 'Gramo',
    _ => 'Pieza',
  };
}

bool isValidQuantity(PosCatalogItemModel item, double quantity) {
  return quantity.isFinite &&
      quantity > 0 &&
      (item.allowsDecimalQuantity || quantity == quantity.roundToDouble());
}

double roundTo(double value, int decimals) {
  final factor = math.pow(10, decimals);
  return (value * factor).round() / factor;
}

double roundQuantity(double quantity) {
  return roundTo(quantity, _quantityDecimals);
}

double estimateAmount(double quantity, double unitPrice) {
  return roundTo(quantity * unitPrice, _amountDecimals);
}

double? quantityForAmount(double amount, double unitPrice) {
  if (unitPrice <= 0) return null;
  final quantity = roundQuantity(amount / unitPrice);
  return quantity > 0 ? quantity : null;
}

double? priceForAmount(double amount, double quantity) {
  if (quantity <= 0) return null;
  final price = roundTo(amount / quantity, _amountDecimals);
  return price > 0 ? price : null;
}

String? priceAdjustmentLabel({
  required double suggested,
  required double price,
  required double quantity,
  required String unit,
}) {
  final perUnit = roundTo((price - suggested).abs(), _amountDecimals);
  if (suggested <= 0 || perUnit == 0) return null;
  final isDiscount = price < suggested;
  final sign = isDiscount ? '−' : '+';
  final total =
      (estimateAmount(quantity, price) - estimateAmount(quantity, suggested))
          .abs();
  final percent = formatQuantity(roundTo(perUnit / suggested * 100, 1));
  return '${isDiscount ? 'Descuento' : 'Aumento'} '
      '$sign${formatMoney(perUnit)}/$unit · $sign${formatMoney(total)} '
      '($sign$percent%)';
}

double maxQuantity(List<CartLine> lines, PosCatalogItemModel item, String key) {
  if (!item.stockLimits || item.conversionFactor <= 0) {
    return double.infinity;
  }

  final reservedByOthers = lines
      .where((line) => line.key != key && _sharesStock(line.item, item))
      .fold(
        0.0,
        (sum, line) => sum + line.quantity * line.item.conversionFactor,
      );
  final available = (item.quantity - reservedByOthers) / item.conversionFactor;
  final precision = item.allowsDecimalQuantity ? 1000 : 1;

  return math.max(0, (available * precision + 1e-6).floor() / precision);
}

// El servidor redondea la suma y no cada renglón: con pesos puede variar un
// centavo y rechazar el pago exacto. Con enteros el resultado es el mismo.
double _exactTotal(List<CartLine> lines) {
  final thousandthsOfCent = lines.fold(0, (sum, line) {
    return sum +
        (line.unitPrice * 100).round() * (line.quantity * 1000).round();
  });
  return (thousandthsOfCent + 500) ~/ 1000 / 100;
}

SalePreviewModel untaxedPreview(List<CartLine> lines) {
  final items = [
    for (final line in lines)
      SalePreviewLineModel(
        productId: line.item.productId,
        productVariantId: line.item.productVariantId,
        sellableItemId: line.item.sellableItemId,
        unitPrice: line.unitPrice,
        lineTotal: estimateAmount(line.quantity, line.unitPrice),
        metalPrice: line.metalPrice ?? line.item.metalPrice,
      ),
  ];
  final total = _exactTotal(lines);

  return SalePreviewModel(items: items, subtotal: total, finalTotal: total);
}

String? measureSymbol(PosCatalogItemModel item) => switch (item.unitOfMeasure) {
  1 => 'kg',
  2 => 'm',
  3 => 'g',
  _ => null,
};

String quantityLabel(PosCatalogItemModel item) => switch (item.unitOfMeasure) {
  1 || 3 => 'Peso',
  2 => 'Largo',
  _ => 'Cantidad',
};

double baseQuantityFor(PosCatalogItemModel item, double quantity) {
  final base = roundQuantity(quantity * item.conversionFactor);
  if (item.baseAllowsDecimals || base == base.truncateToDouble()) return base;
  return math.max(1, base.roundToDouble());
}

String? baseEquivalence(PosCatalogItemModel item, double quantity) {
  if (!item.affectsInventory ||
      item.conversionFactor == 1 ||
      item.unitOfMeasure == item.baseUnitOfMeasure) {
    return null;
  }
  final name = item.baseUnitName?.trim() ?? '';
  final unit = name.isNotEmpty ? name : unitSymbol(item.baseUnitOfMeasure);
  return '≈ ${formatQuantity(baseQuantityFor(item, quantity))} $unit';
}
