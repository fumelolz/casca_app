import 'package:casca_app/features/products/data/models/product_detail_model.dart';
import 'package:casca_app/features/products/domain/product_form_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _variant(String id, {required bool isDefault}) => {
  'id': id,
  'sku': id,
  'displayName': isDefault ? '' : id,
  'status': 1,
  'saleUnits': const [],
  'options': isDefault
      ? const []
      : [
          {'name': 'Color', 'value': id},
        ],
  'isDefault': isDefault,
};

ProductDetailModel _product(
  List<Map<String, dynamic>> variants, {
  int unit = 1,
  int? includedMetal,
  bool? hasHistory,
}) {
  return ProductDetailModel.fromJson({
    'id': 'producto',
    'name': 'Refresco',
    'productType': 0,
    'version': 4,
    'hasHistory': hasHistory,
    'defaultTaxRate': 1,
    'defaultIepsTaxRate': 0,
    'satUnitCode': 1,
    'saleUnits': [
      {
        'id': 'unidad',
        'unitOfMeasure': unit,
        'includedMetal': includedMetal,
        'barcode': '750100',
        'conversionFactor': 1,
        'price': 18,
        'affectsInventory': true,
        'allowsDecimalQuantity': false,
        'isInventoryBaseUnit': true,
        'cost': 0,
      },
    ],
    'variants': variants,
  });
}

ProductFormValues _values({
  double price = 18,
  String barcode = '750100',
  ProductUnit unit = ProductUnit.piece,
  bool includesSilver = false,
}) => ProductFormValues(
  kind: ProductKind.product,
  name: 'Refresco',
  categoryId: 'categoria',
  price: price,
  barcode: barcode,
  unit: unit,
  includesSilver: includesSilver,
);

void main() {
  test(
    'el detalle separa la variante por defecto de las variantes con opciones',
    () {
      final product = _product([_variant('por-defecto', isDefault: true)]);

      expect(product.defaultVariantId, 'por-defecto');
      expect(product.variants, isEmpty);
      expect(product.hasVariants, isFalse);
    },
  );

  test('actualiza precio y código en la unidad de la variante por defecto', () {
    final product = _product([_variant('por-defecto', isDefault: true)]);

    final update = toDefaultSaleUnitUpdate(
      _values(price: 20, barcode: ' 750200 '),
      product,
    );

    expect(update?.variantId, 'por-defecto');
    expect(update?.saleUnitId, 'unidad');
    expect(update?.request['price'], 20);
    expect(update?.request['barcode'], '750200');
    expect(update?.request['version'], 4);
  });

  test('no envía nada si el precio y el código no cambiaron', () {
    final product = _product([_variant('por-defecto', isDefault: true)]);

    expect(toDefaultSaleUnitUpdate(_values(), product), isNull);
  });

  test('ofrece la plata solo por gramo en joyerías', () {
    bool offers(int unit, String? business, {bool included = false}) =>
        canIncludeSilver(
          unit,
          businessType: business,
          alreadyIncluded: included,
        );

    expect(offers(3, 'joyeria'), isTrue);
    expect(offers(3, 'abarrotes'), isFalse);
    expect(offers(3, null, included: true), isTrue);
    expect(offers(0, 'joyeria', included: true), isFalse);
  });

  test('crea el producto con plata solo si se vende por gramo', () {
    Object? metal(ProductUnit unit) {
      final request = toCreateProductRequest(
        _values(unit: unit, includesSilver: true),
      );
      return ((request['saleUnits'] as List).single as Map)['includedMetal'];
    }

    expect(metal(ProductUnit.gram), 1);
    expect(metal(ProductUnit.piece), 0);
  });

  test('explica por qué no hay precio de la plata', () {
    expect(
      missingSilverMessage(storeHasCity: true),
      contains('No hay precio de la plata'),
    );
    expect(
      missingSilverMessage(storeHasCity: false),
      contains('no tiene ciudad'),
    );
  });

  test('envía el metal solo cuando cambia', () {
    final product = _product(
      [_variant('por-defecto', isDefault: true)],
      unit: 3,
      includedMetal: 1,
    );

    expect(
      toDefaultSaleUnitUpdate(_values(includesSilver: true), product),
      isNull,
    );
    expect(
      toDefaultSaleUnitUpdate(_values(), product)?.request['includedMetal'],
      0,
    );
  });

  test('cambia de gramo con plata a pieza solo sin historial', () {
    ProductDetailModel silver({required bool hasHistory}) => _product(
      [_variant('por-defecto', isDefault: true)],
      unit: 3,
      includedMetal: 1,
      hasHistory: hasHistory,
    );
    final values = _values(price: 250, includesSilver: true);

    final changed = toDefaultSaleUnitUpdate(values, silver(hasHistory: false));
    expect(changed?.request['unitOfMeasure'], 0);
    expect(changed?.request['allowsDecimalQuantity'], isFalse);
    expect(changed?.request['includedMetal'], 0);

    final locked = silver(hasHistory: true);
    expect(unitLockReason(locked), contains('ya tiene movimientos'));
    expect(
      toDefaultSaleUnitUpdate(values, locked)?.request['unitOfMeasure'],
      3,
    );
  });

  test('no aplica a productos con variantes', () {
    final product = _product([
      _variant('roja', isDefault: false),
      _variant('azul', isDefault: false),
    ]);

    expect(product.hasVariants, isTrue);
    expect(toDefaultSaleUnitUpdate(_values(price: 20), product), isNull);
  });
}
