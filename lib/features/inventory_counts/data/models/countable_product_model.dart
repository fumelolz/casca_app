class CountableProductModel {
  const CountableProductModel({
    required this.productId,
    required this.displayName,
    required this.sku,
    required this.affectsInventory,
    this.productVariantId,
  });

  factory CountableProductModel.fromJson(Map<String, dynamic> json) {
    return CountableProductModel(
      productId: json['productId'] as String,
      productVariantId: json['productVariantId'] as String?,
      displayName: json['displayName'] as String,
      sku: json['sku'] as String? ?? '',
      affectsInventory: json['affectsInventory'] as bool,
    );
  }

  final String productId;
  final String? productVariantId;
  final String displayName;
  final String sku;
  final bool affectsInventory;

  String get key => '$productId:${productVariantId ?? ''}';
}

class CountCategoryModel {
  const CountCategoryModel({required this.id, required this.label});

  factory CountCategoryModel.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String;
    final parent = json['parentCategoryName'] as String?;
    return CountCategoryModel(
      id: json['id'] as String,
      label: parent == null || parent.isEmpty ? name : '$parent › $name',
    );
  }

  final String id;
  final String label;
}
