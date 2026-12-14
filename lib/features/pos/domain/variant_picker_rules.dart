import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';

class VariantOptionGroup {
  const VariantOptionGroup(this.name, this.values);

  final String name;
  final List<String> values;
}

List<VariantOptionGroup> optionGroupsOf(List<PosCatalogItemModel> variants) {
  final options = [for (final variant in variants) ...variant.options]
    ..sort((a, b) {
      final byOption = a.optionPosition.compareTo(b.optionPosition);
      return byOption != 0
          ? byOption
          : a.valuePosition.compareTo(b.valuePosition);
    });
  final groups = <String, List<String>>{};
  for (final option in options) {
    final values = groups.putIfAbsent(option.name, () => []);
    if (!values.contains(option.value)) values.add(option.value);
  }
  return [
    for (final entry in groups.entries)
      VariantOptionGroup(entry.key, entry.value),
  ];
}

bool _hasOption(PosCatalogItemModel variant, String name, String value) =>
    variant.options.any(
      (option) => option.name == name && option.value == value,
    );

List<PosCatalogItemModel> variantsMatching(
  List<PosCatalogItemModel> variants,
  Map<String, String> selection,
) {
  return [
    for (final variant in variants)
      if (selection.entries.every(
        (entry) => _hasOption(variant, entry.key, entry.value),
      ))
        variant,
  ];
}

bool canSelectOption(
  List<PosCatalogItemModel> variants,
  Map<String, String> selection,
  String name,
  String value,
) {
  return variantsMatching(variants, {...selection, name: value}).isNotEmpty;
}

String variantLabel(PosCatalogItemModel variant) {
  if (variant.options.isEmpty) return variant.displayName;
  return variant.options.map((option) => option.value).join(' · ');
}

String groupPriceText(PosCatalogItemModel item) {
  final min = item.minPrice;
  final max = item.maxPrice;
  if (min == null || max == null || min == max) return formatMoney(item.price);
  return 'Desde ${formatMoney(min)}';
}

bool groupHasStock(PosCatalogItemModel item) =>
    !item.affectsInventory || (item.productQuantity ?? item.quantity) > 0;

int variantsInCart(List<CartLine> lines, PosCatalogItemModel group) => lines
    .where((line) => line.item.productId == group.productId)
    .map((line) => line.item.productVariantId)
    .toSet()
    .length;

bool isListedInStock(PosCatalogItemModel item) =>
    item.hasVariants ? groupHasStock(item) : isAvailable(item);
