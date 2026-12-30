double _amount(Object? value) => (value as num?)?.toDouble() ?? 0;

List<String> _photoPaths(Object? image) => [
  if (image is Map<String, dynamic>)
    for (final key in ['webpThumbnailUrl', 'thumbnailUrl', 'webpUrl'])
      if (image[key] case final String path when path.isNotEmpty) path,
];

class ComboChoiceModel {
  const ComboChoiceModel({
    required this.sellableItemId,
    required this.name,
    this.extraPrice = 0,
    this.isActive = true,
    this.photoPaths = const [],
  });

  factory ComboChoiceModel.fromJson(Map<String, dynamic> json) {
    return ComboChoiceModel(
      sellableItemId: json['sellableItemId'] as String,
      name: json['name'] as String,
      extraPrice: _amount(json['extraPrice']),
      isActive: json['isActive'] as bool? ?? true,
      photoPaths: _photoPaths(json['image']),
    );
  }

  final String sellableItemId;
  final String name;
  final double extraPrice;
  final bool isActive;
  final List<String> photoPaths;
}

class ComboPartModel {
  const ComboPartModel({
    required this.id,
    required this.name,
    required this.quantity,
    required this.isRequired,
    required this.choices,
  });

  factory ComboPartModel.fromJson(Map<String, dynamic> json) {
    return ComboPartModel(
      id: json['id'] as String,
      name: json['name'] as String,
      quantity: (json['quantity'] as num).toInt(),
      isRequired: json['isRequired'] as bool,
      choices: [
        for (final choice in json['choices'] as List? ?? const [])
          ComboChoiceModel.fromJson(choice as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String name;
  final int quantity;
  final bool isRequired;
  final List<ComboChoiceModel> choices;
}

class ComboModel {
  const ComboModel({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.price,
    required this.version,
    required this.parts,
    this.categoryName,
    this.description,
    this.barcode,
  });

  factory ComboModel.fromJson(Map<String, dynamic> json) {
    return ComboModel(
      id: json['id'] as String,
      name: json['name'] as String,
      categoryId: json['categoryId'] as String,
      categoryName: json['categoryName'] as String?,
      description: json['description'] as String?,
      barcode: json['barcode'] as String?,
      price: _amount(json['price']),
      version: json['version'] as int,
      parts: [
        for (final part in json['parts'] as List? ?? const [])
          ComboPartModel.fromJson(part as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String name;
  final String categoryId;
  final String? categoryName;
  final String? description;
  final String? barcode;
  final double price;
  final int version;
  final List<ComboPartModel> parts;
}

class ComboPreviewModel {
  const ComboPreviewModel({
    required this.separatePriceMin,
    required this.separatePriceMax,
    required this.savingsMin,
    required this.savingsMax,
    required this.profitMin,
    required this.profitMax,
    this.productsWithoutCost = const [],
  });

  factory ComboPreviewModel.fromJson(Map<String, dynamic> json) {
    return ComboPreviewModel(
      separatePriceMin: _amount(json['separatePriceMin']),
      separatePriceMax: _amount(json['separatePriceMax']),
      savingsMin: _amount(json['savingsMin']),
      savingsMax: _amount(json['savingsMax']),
      profitMin: _amount(json['profitMin']),
      profitMax: _amount(json['profitMax']),
      productsWithoutCost: (json['productsWithoutCost'] as List? ?? const [])
          .cast<String>(),
    );
  }

  final double separatePriceMin;
  final double separatePriceMax;
  final double savingsMin;
  final double savingsMax;
  final double profitMin;
  final double profitMax;
  final List<String> productsWithoutCost;
}

class ComboProductModel {
  const ComboProductModel({
    required this.sellableItemId,
    required this.name,
    this.productName,
    this.photoPaths = const [],
    this.price = 0,
    this.isAllowed = true,
  });

  factory ComboProductModel.fromJson(Map<String, dynamic> json) {
    return ComboProductModel(
      sellableItemId: json['sellableItemId'] as String,
      name: json['displayName'] as String,
      productName: json['productName'] as String?,
      photoPaths: _photoPaths(json['image']),
      price: _amount(json['price']),
      isAllowed: json['combo'] == null && json['allowsDecimalQuantity'] != true,
    );
  }

  final String sellableItemId;
  final String name;
  final String? productName;
  final List<String> photoPaths;
  final double price;
  final bool isAllowed;

  bool get _hasDetail =>
      productName != null &&
      productName!.isNotEmpty &&
      name.startsWith('$productName ');

  String get title => _hasDetail ? productName! : name;

  String get detail => _hasDetail
      ? name.substring(productName!.length).replaceFirst(RegExp(r'^[\s·]+'), '')
      : '';
}

class ComboProductPageModel {
  const ComboProductPageModel({
    required this.products,
    required this.hasNextPage,
  });

  factory ComboProductPageModel.fromJson(Map<String, dynamic> json) {
    return ComboProductPageModel(
      products: [
        for (final item in json['items'] as List)
          ComboProductModel.fromJson(item as Map<String, dynamic>),
      ],
      hasNextPage: json['hasNextPage'] as bool? ?? false,
    );
  }

  final List<ComboProductModel> products;
  final bool hasNextPage;
}
