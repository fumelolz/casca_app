import 'package:casca_app/features/products/data/models/product_detail_model.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:casca_app/shared/formatters/number_formatters.dart';

const presentationNameMaxLength = 50;

enum PresentationSize { larger, smaller }

class PresentationRow {
  const PresentationRow({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.barcode,
    required this.isBase,
    this.priceNote = '',
  });

  final String id;
  final String name;
  final String description;
  final double price;
  final String? barcode;
  final bool isBase;
  final String priceNote;
}

String presentationName(ProductSaleUnitModel unit) {
  final name = unit.name?.trim() ?? '';
  if (name.isNotEmpty) return name;
  return switch (unit.unitOfMeasure) {
    1 => 'Kilogramo',
    2 => 'Metro',
    3 => 'Gramo',
    _ => 'Pieza',
  };
}

ProductSaleUnitModel? baseUnitOf(List<ProductSaleUnitModel> units) {
  for (final unit in units) {
    if (unit.isInventoryBaseUnit) return unit;
  }
  return null;
}

List<PresentationRow> buildPresentationRows(List<ProductSaleUnitModel> units) {
  final base = baseUnitOf(units);
  final baseName = base == null ? 'Pieza' : presentationName(base);
  final sorted = [...units]
    ..sort((a, b) => a.conversionFactor.compareTo(b.conversionFactor));

  return [
    for (final unit in sorted)
      PresentationRow(
        id: unit.id,
        name: presentationName(unit),
        description: _describe(unit, base, baseName),
        price: unit.price,
        barcode: unit.barcode,
        isBase: unit.isInventoryBaseUnit,
        priceNote: priceNote(unit.unitOfMeasure, unit.includedMetal),
      ),
  ];
}

String unitSymbolOf(int unitOfMeasure) => ProductUnit.values
    .firstWhere(
      (unit) => unit.code == unitOfMeasure,
      orElse: () => ProductUnit.piece,
    )
    .symbol;

String _describe(
  ProductSaleUnitModel unit,
  ProductSaleUnitModel? base,
  String baseName,
) {
  if (unit.isInventoryBaseUnit) {
    return 'Presentación base · cuenta el inventario';
  }
  final quantity = formatQuantity(unit.conversionFactor);
  if (base == null || unit.unitOfMeasure == base.unitOfMeasure) {
    return 'Trae $quantity $baseName';
  }
  if (unit.unitOfMeasure == ProductUnit.piece.code) {
    return 'Trae $quantity ${unitSymbolOf(base.unitOfMeasure)}';
  }
  return '1 ${unitSymbolOf(unit.unitOfMeasure)} ≈ $quantity $baseName';
}

bool isMeasuredDifferently(int unitOfMeasure, ProductSaleUnitModel? base) =>
    unitOfMeasure != (base?.unitOfMeasure ?? ProductUnit.piece.code);

List<ProductUnit> presentationUnitsFor(ProductSaleUnitModel? base) => [
  for (final unit in ProductUnit.values)
    if (unit == ProductUnit.piece || unit.code != base?.unitOfMeasure) unit,
];

bool canSplitBaseUnit(ProductSaleUnitModel? base) =>
    base != null && base.unitOfMeasure == 0 && !base.allowsDecimalQuantity;

bool isWholeQuantityAboveOne(double? quantity) =>
    quantity != null && quantity > 1 && quantity == quantity.truncateToDouble();

double largerPresentationFactor(double quantity, double referenceFactor) =>
    quantity * referenceFactor;

Map<String, Object?> toAddPresentationRequest({
  required String name,
  int unitOfMeasure = 0,
  required double conversionFactor,
  required double price,
  required String barcode,
  required int version,
}) {
  return {
    'name': name.trim(),
    'conversionFactor': conversionFactor,
    'unitOfMeasure': unitOfMeasure,
    'price': price,
    'barcode': barcode.trim().isEmpty ? null : barcode.trim(),
    'version': version,
  };
}

Map<String, Object?> toSplitBaseUnitRequest({
  required String newUnitName,
  required String? currentUnitName,
  required double unitsPerCurrentUnit,
  required double price,
  required String barcode,
  required int version,
}) {
  return {
    'newUnitName': newUnitName.trim(),
    'currentUnitName': currentUnitName?.trim(),
    'unitsPerCurrentUnit': unitsPerCurrentUnit,
    'price': price,
    'barcode': barcode.trim().isEmpty ? null : barcode.trim(),
    'version': version,
  };
}

bool canSellLoose(List<ProductSaleUnitModel> units) =>
    units.length == 1 && canSplitBaseUnit(baseUnitOf(units));

String? validateNewPresentationName(String? text, Iterable<String> taken) {
  final value = text?.trim() ?? '';
  if (value.isEmpty) return 'Escribe el nombre';
  if (value.length > presentationNameMaxLength) {
    return 'Máximo $presentationNameMaxLength caracteres';
  }
  final repeated = taken.any(
    (name) => name.trim().toLowerCase() == value.toLowerCase(),
  );
  return repeated ? 'Ya tienes una presentación con ese nombre' : null;
}
