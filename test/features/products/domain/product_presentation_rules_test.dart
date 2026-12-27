import 'package:casca_app/features/products/data/models/product_detail_model.dart';
import 'package:casca_app/features/products/domain/product_presentation_rules.dart';
import 'package:flutter_test/flutter_test.dart';

ProductSaleUnitModel _unit({
  String id = 'u1',
  String? name = 'Rollo',
  int unitOfMeasure = 0,
  double factor = 1,
  bool isBase = true,
  bool allowsDecimals = false,
  String? barcode,
}) {
  return ProductSaleUnitModel(
    id: id,
    name: name,
    unitOfMeasure: unitOfMeasure,
    price: 12,
    cost: 0,
    conversionFactor: factor,
    isInventoryBaseUnit: isBase,
    allowsDecimalQuantity: allowsDecimals,
    barcode: barcode,
  );
}

void main() {
  test('sin nombre usa la unidad de medida', () {
    expect(presentationName(_unit(name: null)), 'Pieza');
    expect(presentationName(_unit(name: ' ', unitOfMeasure: 1)), 'Kilogramo');
    expect(presentationName(_unit()), 'Rollo');
  });

  test('ordena de chica a grande y describe cuánto trae', () {
    final rows = buildPresentationRows([
      _unit(id: 'caja', name: 'Caja', factor: 48, isBase: false),
      _unit(),
      _unit(id: 'paquete', name: 'Paquete', factor: 12, isBase: false),
    ]);

    expect(rows.map((row) => row.name), ['Rollo', 'Paquete', 'Caja']);
    expect(rows.first.isBase, isTrue);
    expect(rows[1].description, 'Trae 12 Rollo');
    expect(rows[2].description, 'Trae 48 Rollo');
  });

  test('solo divide una base por pieza entera', () {
    expect(canSplitBaseUnit(_unit()), isTrue);
    expect(canSplitBaseUnit(_unit(unitOfMeasure: 1)), isFalse);
    expect(canSplitBaseUnit(_unit(allowsDecimals: true)), isFalse);
    expect(canSplitBaseUnit(null), isFalse);
  });

  test(
    'exige cantidad entera mayor que 1 y multiplica por la que contiene',
    () {
      expect(isWholeQuantityAboveOne(12), isTrue);
      expect(isWholeQuantityAboveOne(1), isFalse);
      expect(isWholeQuantityAboveOne(2.5), isFalse);
      expect(isWholeQuantityAboveOne(null), isFalse);
      expect(largerPresentationFactor(4, 12), 48);
    },
  );

  test('arma los requests sin espacios y con código vacío como null', () {
    expect(
      toAddPresentationRequest(
        name: ' Caja ',
        conversionFactor: 48,
        price: 450,
        barcode: ' ',
        version: 3,
      ),
      {
        'name': 'Caja',
        'conversionFactor': 48.0,
        'unitOfMeasure': 0,
        'price': 450.0,
        'barcode': null,
        'version': 3,
      },
    );
    expect(
      toSplitBaseUnitRequest(
        newUnitName: 'Rollo',
        currentUnitName: ' Paquete ',
        unitsPerCurrentUnit: 12,
        price: 12,
        barcode: '750',
        version: 3,
      ),
      {
        'newUnitName': 'Rollo',
        'currentUnitName': 'Paquete',
        'unitsPerCurrentUnit': 12.0,
        'price': 12.0,
        'barcode': '750',
        'version': 3,
      },
    );
  });

  test('describe las presentaciones medidas distinto que la base', () {
    final rows = buildPresentationRows([
      _unit(name: 'Huevo'),
      _unit(
        id: 'kilo',
        name: 'Kilo',
        unitOfMeasure: 1,
        factor: 25,
        isBase: false,
      ),
      _unit(id: 'reja', name: 'Reja', factor: 30, isBase: false),
    ]);

    expect(rows.map((row) => row.description), [
      'Presentación base · cuenta el inventario',
      '1 kg ≈ 25 Huevo',
      'Trae 30 Huevo',
    ]);
    expect(
      buildPresentationRows([
        _unit(name: null, unitOfMeasure: 1, allowsDecimals: true),
        _unit(id: 'bulto', name: 'Bulto', factor: 25, isBase: false),
      ]).last.description,
      'Trae 25 kg',
    );
  });

  test(
    'una presentación puede medirse distinto, nunca igual que una base medida',
    () {
      final kiloBase = _unit(unitOfMeasure: 1, allowsDecimals: true);
      expect(isMeasuredDifferently(1, _unit()), isTrue);
      expect(isMeasuredDifferently(0, _unit()), isFalse);
      expect(presentationUnitsFor(kiloBase).map((unit) => unit.code), [
        0,
        2,
        3,
      ]);
      expect(presentationUnitsFor(_unit()).map((unit) => unit.code), [
        0,
        1,
        2,
        3,
      ]);
    },
  );

  test(
    'suelto solo se ofrece cuando el producto aún no tiene presentaciones',
    () {
      expect(canSellLoose([_unit()]), isTrue);
      expect(
        canSellLoose([
          _unit(name: null),
          _unit(id: 'casillero', name: 'Casillero', factor: 30, isBase: false),
        ]),
        isFalse,
      );
      expect(
        canSellLoose([_unit(unitOfMeasure: 1, allowsDecimals: true)]),
        isFalse,
      );
    },
  );

  test('no acepta nombres de presentaciones que ya existen', () {
    expect(
      validateNewPresentationName(' casillero ', ['Pieza', 'Casillero']),
      'Ya tienes una presentación con ese nombre',
    );
    expect(validateNewPresentationName('Reja', ['Pieza', 'Casillero']), isNull);
    expect(validateNewPresentationName(' ', const []), 'Escribe el nombre');
  });
}
