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

ProductDetailModel _product(List<Map<String, dynamic>> variants) {
  return ProductDetailModel.fromJson({
    'id': 'producto',
    'name': 'Refresco',
    'productType': 0,
    'version': 4,
    'defaultTaxRate': 1,
    'defaultIepsTaxRate': 0,
    'satUnitCode': 1,
    'saleUnits': [
      {
        'id': 'unidad',
        'unitOfMeasure': 1,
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

ProductFormValues _values({double price = 18, String barcode = '750100'}) =>
    ProductFormValues(
      kind: ProductKind.product,
      name: 'Refresco',
      categoryId: 'categoria',
      price: price,
      barcode: barcode,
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

  test('no aplica a productos con variantes', () {
    final product = _product([
      _variant('roja', isDefault: false),
      _variant('azul', isDefault: false),
    ]);

    expect(product.hasVariants, isTrue);
    expect(toDefaultSaleUnitUpdate(_values(price: 20), product), isNull);
  });
}
