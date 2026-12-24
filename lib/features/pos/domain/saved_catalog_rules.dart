import 'dart:math' as math;

import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';

const Map<String, String> _plainLetters = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
};

String _plain(String text) => text.toLowerCase().replaceAllMapped(
  RegExp('[áéíóúü]'),
  (match) => _plainLetters[match.group(0)]!,
);

int _byName(PosCatalogItemModel a, PosCatalogItemModel b) =>
    _plain(a.displayName).compareTo(_plain(b.displayName));

List<PosCatalogItemModel> searchSaved(
  List<PosCatalogItemModel> items,
  String search,
) {
  final text = _plain(search.trim());
  return [
    for (final item in items)
      if (_plain(item.displayName).contains(text) ||
          _plain(item.sku).contains(text) ||
          _plain(item.barcode ?? '').contains(text))
        item,
  ]..sort(_byName);
}

List<PosCatalogItemModel> groupSaved(List<PosCatalogItemModel> items) {
  final products = <String, List<PosCatalogItemModel>>{};
  for (final item in items) {
    if (item.isBaseUnit) (products[item.productId] ??= []).add(item);
  }
  return [for (final variants in products.values) _summary(variants)]
    ..sort(_byName);
}

PosCatalogItemModel _summary(List<PosCatalogItemModel> variants) {
  final sorted = [...variants]..sort(_byName);
  if (sorted.length == 1) return sorted.single;
  final prices = sorted.map((item) => item.price);
  return sorted.first.withVariants(
    count: sorted.length,
    minPrice: prices.reduce(math.min),
    maxPrice: prices.reduce(math.max),
    quantity: sorted.fold(0, (sum, item) => sum + item.quantity),
  );
}

List<PosCatalogItemModel> savedVariants(
  List<PosCatalogItemModel> items,
  String productId,
) => [
  for (final item in items)
    if (item.productId == productId && item.isBaseUnit) item,
]..sort(_byName);

List<PosCatalogItemModel> savedPresentations(
  List<PosCatalogItemModel> items,
  String variantId,
) => [
  for (final item in items)
    if (item.productVariantId == variantId) item,
]..sort((a, b) => a.conversionFactor.compareTo(b.conversionFactor));

PosCatalogItemModel? savedByCode(List<PosCatalogItemModel> items, String code) {
  final text = code.toLowerCase();
  return items
      .where(
        (item) =>
            item.sku.toLowerCase() == text ||
            item.barcode?.toLowerCase() == text,
      )
      .firstOrNull;
}
