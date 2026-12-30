import 'package:casca_app/features/products/data/models/modifier_group_model.dart';
import 'package:casca_app/features/products/data/models/product_list_item_model.dart';
import 'package:casca_app/features/products/data/models/product_variant_model.dart';

class ProductDetailModel {
  const ProductDetailModel({
    required this.id,
    required this.name,
    this.sku = '',
    required this.productType,
    required this.version,
    required this.ivaRate,
    required this.iepsRate,
    required this.satUnitCode,
    this.variants = const [],
    this.defaultVariantId,
    this.saleUnits = const [],
    this.isActive = true,
    this.isArchived = false,
    this.hasHistory = true,
    this.description,
    this.categoryId,
    this.categoryName,
    this.brandId,
    this.brandName,
    this.iepsQuantityFactor,
    this.minimumStock,
    this.maximumStock,
    this.averageCost,
    this.stock,
    this.baseUnit,
    this.image,
    this.modifierGroups = const [],
  });

  factory ProductDetailModel.fromJson(Map<String, dynamic> json) {
    final category = json['category'] as Map<String, dynamic>?;
    final units = (json['saleUnits'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final base =
        units
            .where((unit) => unit['isInventoryBaseUnit'] == true)
            .firstOrNull ??
        units.firstOrNull;
    final variants = (json['variants'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final defaultVariant = variants
        .where((variant) => variant['isDefault'] == true)
        .firstOrNull;
    double? number(String key) => (json[key] as num?)?.toDouble();

    return ProductDetailModel(
      id: json['id'] as String,
      name: json['name'] as String,
      sku: json['sku'] as String? ?? '',
      description: json['description'] as String?,
      categoryId: category?['id'] as String?,
      categoryName: category?['name'] as String?,
      productType: json['productType'] as int,
      version: json['version'] as int,
      isActive: json['isActive'] as bool? ?? true,
      isArchived: json['isArchived'] as bool? ?? false,
      hasHistory: json['hasHistory'] as bool? ?? true,
      ivaRate: json['defaultTaxRate'] as int,
      iepsRate: json['defaultIepsTaxRate'] as int,
      iepsQuantityFactor: number('iepsQuantityFactor'),
      satUnitCode: json['satUnitCode'] as int,
      brandId: json['brandId'] as String?,
      brandName: json['brandName'] as String?,
      minimumStock: number('minimumStock'),
      maximumStock: number('maximumStock'),
      averageCost: number('averageCost'),
      stock: number('stock'),
      variants: variants
          .where((variant) => variant['isDefault'] != true)
          .map(ProductVariantModel.fromJson)
          .toList(),
      defaultVariantId: defaultVariant?['id'] as String?,
      saleUnits: units.map(ProductSaleUnitModel.fromJson).toList(),
      baseUnit: base == null ? null : ProductSaleUnitModel.fromJson(base),
      image: json['image'] == null
          ? null
          : ProductImageModel.fromJson(json['image'] as Map<String, dynamic>),
      modifierGroups: [
        for (final group in json['modifierGroups'] as List? ?? const [])
          ModifierGroupModel.fromJson(group as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String name;
  final String sku;
  final String? description;
  final String? categoryId;
  final String? categoryName;
  final int productType;
  final int version;
  final bool isActive;
  final bool isArchived;
  final bool hasHistory;
  final int ivaRate;
  final int iepsRate;
  final double? iepsQuantityFactor;
  final int satUnitCode;
  final String? brandId;
  final String? brandName;
  final double? minimumStock;
  final double? maximumStock;
  final double? averageCost;
  final double? stock;
  final List<ProductVariantModel> variants;
  final String? defaultVariantId;
  final List<ProductSaleUnitModel> saleUnits;
  final ProductSaleUnitModel? baseUnit;
  final ProductImageModel? image;
  final List<ModifierGroupModel> modifierGroups;

  bool get tracksInventory {
    if (isService) return false;
    final tracked = hasVariants
        ? [
            for (final variant in variants)
              if (variant.saleUnit case final unit?) unit.affectsInventory,
          ]
        : [for (final unit in saleUnits) unit.affectsInventory];
    return tracked.isEmpty || tracked.contains(true);
  }

  bool get hasVariants => variants.isNotEmpty;

  bool get isService => productType == ProductListItemModel.serviceType;

  bool get isCombo => productType == ProductListItemModel.comboType;
}

class ProductSaleUnitModel {
  const ProductSaleUnitModel({
    this.id = '',
    required this.unitOfMeasure,
    required this.price,
    required this.cost,
    this.barcode,
    this.isInventoryBaseUnit = false,
    this.allowsDecimalQuantity = false,
    this.affectsInventory = true,
    this.conversionFactor = 1,
    this.name,
    this.includedMetal,
  });

  factory ProductSaleUnitModel.fromJson(Map<String, dynamic> json) {
    return ProductSaleUnitModel(
      id: json['id'] as String? ?? '',
      unitOfMeasure: json['unitOfMeasure'] as int,
      price: (json['price'] as num).toDouble(),
      cost: (json['cost'] as num?)?.toDouble() ?? 0,
      barcode: json['barcode'] as String?,
      isInventoryBaseUnit: json['isInventoryBaseUnit'] as bool? ?? false,
      allowsDecimalQuantity: json['allowsDecimalQuantity'] as bool? ?? false,
      affectsInventory: json['affectsInventory'] as bool? ?? true,
      conversionFactor: (json['conversionFactor'] as num?)?.toDouble() ?? 1,
      name: json['name'] as String?,
      includedMetal: json['includedMetal'] as int?,
    );
  }

  final int unitOfMeasure;
  final double price;
  final double cost;
  final String? barcode;
  final bool isInventoryBaseUnit;
  final String id;
  final bool allowsDecimalQuantity;
  final bool affectsInventory;
  final double conversionFactor;
  final String? name;
  final int? includedMetal;
}
