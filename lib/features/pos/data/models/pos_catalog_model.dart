List<String> _imagePaths(Object? image, List<String> keys) => [
  if (image case final Map<String, dynamic> image)
    for (final key in keys)
      if (image[key] case final String path when path.isNotEmpty) path,
];

const _thumbnailKeys = ['webpThumbnailUrl', 'thumbnailUrl', 'webpUrl'];

class PosCatalogItemModel {
  const PosCatalogItemModel({
    required this.id,
    required this.productId,
    required this.sellableItemId,
    required this.displayName,
    required this.price,
    required this.sku,
    required this.quantity,
    required this.conversionFactor,
    required this.allowsDecimalQuantity,
    required this.affectsInventory,
    this.productVariantId,
    this.barcode,
    this.stockIsReference = false,
    this.imagePaths = const [],
    this.thumbnailPaths = const [],
    this.fromPriceList = false,
    this.groupName,
    this.presentationName,
    this.isBaseUnit = true,
    this.presentationCount = 1,
    this.unitOfMeasure = 0,
    this.baseUnitName,
    this.baseUnitOfMeasure = 0,
    this.baseAllowsDecimals = false,
    this.productName,
    this.variantCount = 1,
    this.minPrice,
    this.maxPrice,
    this.productQuantity,
    this.options = const [],
    this.includedMetal,
    this.metalPrice,
    this.modifierGroups = const [],
    this.combo,
  });

  factory PosCatalogItemModel.fromJson(
    Map<String, dynamic> json, {
    bool fromPriceList = false,
    bool stockIsReference = false,
  }) {
    return PosCatalogItemModel(
      id: json['id'] as String,
      productId: json['productId'] as String,
      productVariantId: json['productVariantId'] as String?,
      sellableItemId: json['sellableItemId'] as String,
      displayName: json['displayName'] as String,
      price: (json['price'] as num).toDouble(),
      sku: json['sku'] as String? ?? '',
      barcode: json['barcode'] as String?,
      stockIsReference: stockIsReference,
      quantity: (json['quantity'] as num).toDouble(),
      conversionFactor: (json['conversionFactor'] as num).toDouble(),
      allowsDecimalQuantity: json['allowsDecimalQuantity'] as bool,
      affectsInventory: json['affectsInventory'] as bool,
      imagePaths: _imagePaths(json['image'], const [
        'webpMediumUrl',
        'webpUrl',
        'originalUrl',
      ]),
      thumbnailPaths: _imagePaths(json['image'], _thumbnailKeys),
      fromPriceList: fromPriceList,
      groupName: json['groupName'] as String?,
      presentationName: json['presentationName'] as String?,
      isBaseUnit: json['isBaseUnit'] as bool? ?? true,
      presentationCount: json['presentationCount'] as int? ?? 1,
      unitOfMeasure: json['unitOfMeasure'] as int? ?? 0,
      baseUnitName: json['baseUnitName'] as String?,
      baseUnitOfMeasure: json['baseUnitOfMeasure'] as int? ?? 0,
      baseAllowsDecimals: json['baseAllowsDecimals'] as bool? ?? false,
      productName: json['productName'] as String?,
      variantCount: json['variantCount'] as int? ?? 1,
      minPrice: (json['minPrice'] as num?)?.toDouble(),
      maxPrice: (json['maxPrice'] as num?)?.toDouble(),
      productQuantity: (json['productQuantity'] as num?)?.toDouble(),
      options: [
        for (final option in json['options'] as List? ?? const [])
          PosVariantOption.fromJson(option as Map<String, dynamic>),
      ],
      includedMetal: json['includedMetal'] as int?,
      metalPrice: (json['metalPrice'] as num?)?.toDouble(),
      modifierGroups: [
        for (final group in json['modifierGroups'] as List? ?? const [])
          PosModifierGroupModel.fromJson(group as Map<String, dynamic>),
      ],
      combo: switch (json['combo']) {
        final Map<String, dynamic> combo => PosComboModel.fromJson(combo),
        _ => null,
      },
    );
  }

  final String id;
  final String productId;
  final String? productVariantId;
  final String sellableItemId;
  final String displayName;
  final double price;
  final String sku;
  final String? barcode;
  final bool stockIsReference;
  final double quantity;
  final double conversionFactor;
  final bool allowsDecimalQuantity;
  final bool affectsInventory;
  final List<String> imagePaths;
  final List<String> thumbnailPaths;
  final bool fromPriceList;
  final String? groupName;
  final String? presentationName;
  final bool isBaseUnit;
  final int presentationCount;
  final int unitOfMeasure;
  final String? baseUnitName;
  final int baseUnitOfMeasure;
  final bool baseAllowsDecimals;
  final String? productName;
  final int variantCount;
  final double? minPrice;
  final double? maxPrice;
  final double? productQuantity;
  final List<PosVariantOption> options;
  final int? includedMetal;
  final double? metalPrice;
  final List<PosModifierGroupModel> modifierGroups;
  final PosComboModel? combo;

  bool get includesMetal => includedMetal != null;

  bool get metalPriceMissing => includesMetal && metalPrice == null;

  bool get hasVariants => variantCount > 1;

  bool get hasPresentations => presentationCount > 1;

  bool get stockLimits => affectsInventory && !stockIsReference;

  PosCatalogItemModel withVariants({
    required int count,
    required double minPrice,
    required double maxPrice,
    required double quantity,
  }) {
    return PosCatalogItemModel(
      id: id,
      productId: productId,
      productVariantId: productVariantId,
      sellableItemId: sellableItemId,
      displayName: displayName,
      price: price,
      sku: sku,
      barcode: barcode,
      quantity: this.quantity,
      conversionFactor: conversionFactor,
      allowsDecimalQuantity: allowsDecimalQuantity,
      affectsInventory: affectsInventory,
      stockIsReference: stockIsReference,
      imagePaths: imagePaths,
      thumbnailPaths: thumbnailPaths,
      fromPriceList: fromPriceList,
      groupName: groupName,
      presentationName: presentationName,
      isBaseUnit: isBaseUnit,
      presentationCount: presentationCount,
      unitOfMeasure: unitOfMeasure,
      baseUnitName: baseUnitName,
      baseUnitOfMeasure: baseUnitOfMeasure,
      baseAllowsDecimals: baseAllowsDecimals,
      productName: productName,
      variantCount: count,
      minPrice: minPrice,
      maxPrice: maxPrice,
      productQuantity: quantity,
      options: options,
      includedMetal: includedMetal,
      metalPrice: metalPrice,
      modifierGroups: modifierGroups,
      combo: combo,
    );
  }
}

class PosCatalogPageModel {
  const PosCatalogPageModel({required this.items, required this.hasNextPage});

  factory PosCatalogPageModel.fromJson(
    Map<String, dynamic> json, {
    bool fromPriceList = false,
  }) {
    return PosCatalogPageModel(
      items: [
        for (final item in json['items'] as List<Object?>)
          PosCatalogItemModel.fromJson(
            item as Map<String, dynamic>,
            fromPriceList: fromPriceList,
          ),
      ],
      hasNextPage: json['hasNextPage'] as bool,
    );
  }

  final List<PosCatalogItemModel> items;
  final bool hasNextPage;
}

class PosComboModel {
  const PosComboModel({required this.parts, this.isAvailable = true});

  factory PosComboModel.fromJson(Map<String, dynamic> json) {
    return PosComboModel(
      isAvailable: json['isAvailable'] as bool? ?? true,
      parts: [
        for (final part in json['parts'] as List? ?? const [])
          PosComboPartModel.fromJson(part as Map<String, dynamic>),
      ],
    );
  }

  final bool isAvailable;
  final List<PosComboPartModel> parts;
}

class PosComboPartModel {
  const PosComboPartModel({
    required this.id,
    required this.name,
    required this.choices,
    this.quantity = 1,
    this.isRequired = true,
  });

  factory PosComboPartModel.fromJson(Map<String, dynamic> json) {
    return PosComboPartModel(
      id: json['id'] as String,
      name: json['name'] as String,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      isRequired: json['isRequired'] as bool? ?? true,
      choices: [
        for (final choice in json['choices'] as List? ?? const [])
          PosComboChoiceModel.fromJson(choice as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String name;
  final int quantity;
  final bool isRequired;
  final List<PosComboChoiceModel> choices;
}

class PosComboChoiceModel {
  const PosComboChoiceModel({
    required this.sellableItemId,
    required this.name,
    this.extraPrice = 0,
    this.availableQuantity,
    this.thumbnailPaths = const [],
    this.modifierGroups = const [],
  });

  factory PosComboChoiceModel.fromJson(Map<String, dynamic> json) {
    return PosComboChoiceModel(
      sellableItemId: json['sellableItemId'] as String,
      name: json['name'] as String,
      extraPrice: (json['extraPrice'] as num?)?.toDouble() ?? 0,
      availableQuantity: (json['availableQuantity'] as num?)?.toDouble(),
      thumbnailPaths: _imagePaths(json['image'], _thumbnailKeys),
      modifierGroups: [
        for (final group in json['modifierGroups'] as List? ?? const [])
          PosModifierGroupModel.fromJson(group as Map<String, dynamic>),
      ],
    );
  }

  final String sellableItemId;
  final String name;
  final double extraPrice;
  final double? availableQuantity;
  final List<String> thumbnailPaths;
  final List<PosModifierGroupModel> modifierGroups;

  bool get isSoldOut => (availableQuantity ?? 1) <= 0;
}

class PosModifierGroupModel {
  const PosModifierGroupModel({
    required this.id,
    required this.name,
    required this.modifiers,
    this.minSelections = 0,
    this.maxSelections,
    this.allowRepeat = false,
  });

  factory PosModifierGroupModel.fromJson(Map<String, dynamic> json) {
    return PosModifierGroupModel(
      id: json['id'] as String,
      name: json['name'] as String,
      minSelections: json['minSelections'] as int? ?? 0,
      maxSelections: json['maxSelections'] as int?,
      allowRepeat: json['allowRepeat'] as bool? ?? false,
      modifiers: [
        for (final modifier in json['modifiers'] as List? ?? const [])
          PosModifierModel.fromJson(modifier as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String name;
  final int minSelections;
  final int? maxSelections;
  final bool allowRepeat;
  final List<PosModifierModel> modifiers;
}

class PosModifierModel {
  const PosModifierModel({
    required this.id,
    required this.name,
    this.price = 0,
  });

  factory PosModifierModel.fromJson(Map<String, dynamic> json) {
    return PosModifierModel(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num?)?.toDouble() ?? 0,
    );
  }

  final String id;
  final String name;
  final double price;
}

class PosVariantOption {
  const PosVariantOption({
    required this.name,
    required this.value,
    this.optionPosition = 0,
    this.valuePosition = 0,
  });

  factory PosVariantOption.fromJson(Map<String, dynamic> json) {
    return PosVariantOption(
      name: json['name'] as String,
      value: json['value'] as String,
      optionPosition: json['optionPosition'] as int? ?? 0,
      valuePosition: json['valuePosition'] as int? ?? 0,
    );
  }

  final String name;
  final String value;
  final int optionPosition;
  final int valuePosition;
}
