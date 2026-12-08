import 'package:casca_app/features/products/domain/inventory_movement_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('separa los motivos de entrada y de salida como web', () {
    expect(reasonsFor(MovementDirection.entry), [
      MovementReason.purchase,
      MovementReason.customerReturn,
    ]);
    expect(reasonsFor(MovementDirection.exit), [
      MovementReason.damage,
      MovementReason.loss,
    ]);
  });

  test('solo la compra lleva costo unitario', () {
    expect(
      toMovementRequest(
        reason: MovementReason.purchase,
        quantity: 5,
        unitCost: 12.5,
      ),
      {'type': 0, 'quantity': 5.0, 'unitCost': 12.5, 'reason': 0},
    );
    expect(
      toMovementRequest(reason: MovementReason.loss, quantity: 2, unitCost: 9),
      {'type': 1, 'quantity': 2.0, 'unitCost': null, 'reason': 4},
    );
  });

  test('calcula la existencia que quedará', () {
    expect(resultingStock(10, MovementDirection.entry, 3), 13);
    expect(resultingStock(10, MovementDirection.exit, 3), 7);
  });

  group('valida la cantidad', () {
    MovementQuantityError? validate(
      double? quantity, {
      MovementDirection direction = MovementDirection.exit,
      bool allowsDecimals = false,
    }) => validateMovementQuantity(
      quantity,
      direction: direction,
      currentStock: 4,
      allowsDecimals: allowsDecimals,
    );

    test('exige una cantidad positiva', () {
      expect(validate(null), MovementQuantityError.required);
      expect(validate(0), MovementQuantityError.notPositive);
    });

    test('rechaza decimales si el producto se vende por pieza', () {
      expect(validate(1.5), MovementQuantityError.decimals);
      expect(validate(1.5, allowsDecimals: true), isNull);
    });

    test('una salida no puede superar la existencia', () {
      expect(validate(5), MovementQuantityError.exceedsStock);
      expect(validate(4), isNull);
      expect(validate(5, direction: MovementDirection.entry), isNull);
    });
  });

  test('traduce los tipos y motivos del historial', () {
    expect(movementTypeLabel(1), 'Salida');
    expect(movementTypeLabel(9), 'Movimiento');
    expect(movementReasonLabel(5), 'Venta');
    expect(movementReasonLabel(7), 'Diferencia de conteo');
    expect(movementReasonLabel(null), '—');
  });

  test(
    'convierte la cantidad y el costo de una presentación a la unidad base',
    () {
      expect(toBaseQuantity(2, 120), 240);
      expect(toBaseQuantity(2.3, 25), 57.5);
      expect(toBaseQuantity(0.333, 16.5), 5.495);
      expect(toBaseQuantity(0.5, 25, wholeUnits: true), 13);
      expect(toBaseQuantity(0.49, 25, wholeUnits: true), 12);
      expect(toBaseQuantity(0.01, 25, wholeUnits: true), 1);
      expect(toBaseQuantity(2, 120, wholeUnits: true), 240);
      expect(toBaseUnitCost(240, 120), 2);
      expect(toBaseUnitCost(45, 16.5), 2.7273);
    },
  );
}
