import 'package:casca_app/core/errors/api_exception.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/features/pos/domain/sale_error_rules.dart';
import 'package:casca_app/features/pos/domain/sale_request.dart';
import 'package:casca_app/core/utils/scan_rules.dart';
import 'package:flutter_test/flutter_test.dart';

PosCatalogItemModel _item({
  String id = 'i1',
  double price = 10,
  double stock = 5,
  double factor = 1,
  bool decimals = false,
  bool inventory = true,
  String saleUnit = 'u1',
  String? variant,
}) {
  return PosCatalogItemModel(
    productVariantId: variant,
    id: id,
    productId: 'p1',
    sellableItemId: saleUnit,
    displayName: 'Arroz',
    price: price,
    sku: 'A1',
    quantity: stock,
    conversionFactor: factor,
    allowsDecimalQuantity: decimals,
    affectsInventory: inventory,
  );
}

void main() {
  group('carrito', () {
    test('un producto sin existencias no está disponible', () {
      expect(isAvailable(_item(stock: 0)), isFalse);
      expect(isAvailable(_item(stock: 0, inventory: false)), isTrue);
    });

    test('solo acepta decimales si el producto lo permite', () {
      expect(isValidQuantity(_item(), 1.5), isFalse);
      expect(isValidQuantity(_item(decimals: true), 1.5), isTrue);
      expect(isValidQuantity(_item(), 0), isFalse);
    });

    test('las presentaciones comparten las existencias', () {
      final box = _item(stock: 25, factor: 12, saleUnit: 'box');
      final piece = _item(stock: 25);
      final lines = [CartLine(item: box, quantity: 2)];

      expect(maxQuantity(lines, piece, 'otra'), 1);
    });

    test(
      'cada presentación de una variante descuenta de la misma existencia',
      () {
        final casillero = _item(id: 'c', stock: 60, factor: 30, variant: 'v1');
        final huevo = _item(id: 'h', stock: 60, variant: 'v1');
        final otro = _item(id: 'o', stock: 60, variant: 'v2');
        final lines = [CartLine(item: casillero, quantity: 2)];

        expect(maxQuantity(lines, huevo, 'otra'), 0);
        expect(maxQuantity(lines, otro, 'otra'), 60);
      },
    );

    test('el peso muestra cuántas piezas enteras descuenta', () {
      PosCatalogItemModel kilo({bool baseDecimals = false, String? name}) =>
          PosCatalogItemModel(
            id: 'k',
            productId: 'p1',
            sellableItemId: 'k',
            displayName: 'Huevo · Kilo',
            price: 45,
            sku: 'H',
            quantity: 60,
            conversionFactor: 25,
            allowsDecimalQuantity: true,
            affectsInventory: true,
            unitOfMeasure: 1,
            baseUnitName: name,
            baseAllowsDecimals: baseDecimals,
          );

      expect(quantityLabel(kilo()), 'Peso');
      expect(measureSymbol(kilo()), 'kg');
      expect(baseEquivalence(kilo(name: 'Huevo'), 0.5), '≈ 13 Huevo');
      expect(baseEquivalence(kilo(), 0.01), '≈ 1 pz');
      expect(baseEquivalence(kilo(baseDecimals: true), 0.5), '≈ 12.5 pz');
      expect(baseEquivalence(_item(), 2), isNull);
      expect(quantityLabel(_item()), 'Cantidad');
    });

    test('la plata capturada reemplaza a la del día', () {
      PosCatalogItemModel ring({double price = 55, double? silver = 31}) =>
          PosCatalogItemModel(
            id: 'r',
            productId: 'p1',
            sellableItemId: 'r',
            displayName: 'Anillo',
            price: price,
            sku: 'R',
            quantity: 100,
            conversionFactor: 1,
            allowsDecimalQuantity: true,
            affectsInventory: true,
            unitOfMeasure: 3,
            includedMetal: 1,
            metalPrice: silver,
          );
      final today = CartLine(item: ring(), quantity: 8.5);
      final changed = CartLine(item: ring(), quantity: 8.5, metalPrice: 30);

      expect(untaxedPreview([today]).finalTotal, 467.5);
      expect(changed.unitPrice, 54);
      expect(changed.key, isNot(today.key));
      expect(priceWithMetal(ring(price: 24, silver: null), 31), 55);
      expect(changed.withPricing(const LinePricing()).metalPrice, 30);
      expect(quantityLabel(ring()), 'Peso');
      expect(measureSymbol(ring()), 'g');

      final items = previewRequest([today, changed], null)['items'] as List;
      expect((items.first as Map).containsKey('metalPrice'), isFalse);
      expect((items.last as Map)['metalPrice'], 30);
    });

    test('cuenta las presentaciones de un producto en la venta', () {
      final grupo = _item(id: 'h', stock: 60, variant: 'v1');
      final lines = [
        CartLine(
          item: _item(id: 'c', factor: 30, variant: 'v1', saleUnit: 'c'),
          quantity: 2,
        ),
        CartLine(
          item: _item(id: 'h', variant: 'v1'),
          quantity: 4,
        ),
        CartLine(
          item: _item(id: 'o', variant: 'v2', saleUnit: 'o'),
          quantity: 1,
        ),
      ];

      expect(presentationsInCart(lines, grupo), 2);
      expect(hasStock(_item(stock: 0)), isFalse);
      expect(hasStock(_item(stock: 0, inventory: false)), isTrue);
    });

    test('una presentación solo está disponible si alcanza la existencia', () {
      expect(isAvailable(_item(stock: 60, factor: 120)), isFalse);
      expect(isAvailable(_item(stock: 60, factor: 30)), isTrue);
      expect(
        isAvailable(_item(stock: 0.5, factor: 25, decimals: true)),
        isTrue,
      );
      expect(presentationsAvailable(_item(stock: 60, factor: 30)), 2);
      expect(
        presentationsAvailable(_item(stock: 50, factor: 16.5, decimals: true)),
        3.03,
      );
    });

    test('suma los importes sin errores de redondeo', () {
      final preview = untaxedPreview([
        CartLine(item: _item(price: 0.1), quantity: 1),
        CartLine(item: _item(price: 0.2, saleUnit: 'u2'), quantity: 1),
      ]);

      expect(preview.finalTotal, 0.3);
    });

    test('con una lista de precios el total lo calcula el servidor', () {
      final lines = [CartLine(item: _item(), quantity: 1)];
      final priced = lines.single.withPricing(
        const LinePricing(priceListId: 'l1'),
      );

      expect(canTotalLocally(lines, null), isTrue);
      expect(canTotalLocally(lines, 'l1'), isFalse);
      expect(canTotalLocally([priced], null), isFalse);
    });

    test('al igualar el precio de otra línea se juntan', () {
      final normal = CartLine(item: _item(), quantity: 1);
      final custom = CartLine(item: _item(), quantity: 2, customPrice: 8);

      final merged = repriceLine(
        [custom, normal],
        normal,
        const LinePricing(customPrice: 8),
      );

      expect(merged.single.quantity, 3);
      expect(merged.single.customPrice, 8);
    });

    test('volver al precio normal junta con la línea sin cambios', () {
      final normal = CartLine(item: _item(), quantity: 1);
      final custom = CartLine(item: _item(), quantity: 2, customPrice: 8);

      final merged = repriceLine(
        [normal, custom],
        custom,
        const LinePricing(customPrice: 10),
      );

      expect(merged.single.quantity, 3);
      expect(merged.single.customPrice, isNull);
    });

    test('las líneas con distinto precio comparten las existencias', () {
      final normal = CartLine(item: _item(), quantity: 1);
      final custom = CartLine(item: _item(), quantity: 3, customPrice: 8);
      final lines = [custom, normal];

      expect(maxQuantity(lines, normal.item, normal.key), 2);
      expect(presentationsInCart(lines, normal.item), 1);
    });

    test('calcula la cantidad a partir del importe', () {
      expect(quantityForAmount(10, 30), 0.333);
      expect(quantityForAmount(10, 0), isNull);
    });
  });

  test('corrige el separador de un SKU mal leído por el lector', () {
    expect(normalizeScannedCode(" prd'1a2b3c "), 'PRD-1A2B3C');
    expect(normalizeScannedCode('7501234567890'), '7501234567890');
  });

  group('cobro', () {
    test('convierte el texto en centavos', () {
      expect(parseMoneyToCents('12'), 1200);
      expect(parseMoneyToCents('12.5'), 1250);
      expect(parseMoneyToCents(''), isNull);
      expect(sanitizeMoneyText(r'$00.129'), '0.12');
    });

    test('propone el exacto, el billete siguiente y su doble', () {
      expect(quickCashAmounts(8550), [8550, 10000, 20000]);
      expect(quickCashAmounts(150000), [150000, 200000, 400000]);
    });

    test('en efectivo calcula el cambio y exige cubrir el total', () {
      expect(cashPayment(8550, '50'), isNull);

      final payment = cashPayment(8550, '100')!;
      expect(payment.changeCents, 1450);
      expect(payment.lines.single.amountCents, 8550);
      expect(payment.lines.single.receivedCents, 10000);
    });

    test('en pago dividido el cambio solo sale del efectivo', () {
      final split = evaluateSplit(10000, {
        PaymentMethod.cash: '80',
        PaymentMethod.debitCard: '40',
      });

      expect(split.changeCents, 2000);
      expect(split.payment!.lines.first.amountCents, 6000);
      expect(split.payment!.lines.last.amountCents, 4000);
    });

    test('no cobra si falta dinero o la tarjeta supera el total', () {
      final short = evaluateSplit(10000, {PaymentMethod.cash: '50'});
      final over = evaluateSplit(10000, {PaymentMethod.transfer: '120'});

      expect(short.shortfallCents, 5000);
      expect(short.payment, isNull);
      expect(over.exceedsTotal, isTrue);
      expect(over.payment, isNull);
    });

    test('arma la venta con los códigos de pago del servidor', () {
      final request = saleRequest([
        CartLine(item: _item(), quantity: 2),
      ], singlePayment(PaymentMethod.creditCard, 2000));

      expect(request['payments'], [
        {'method': 4, 'amount': 20},
      ]);
      expect((request['items'] as List).single, containsPair('quantity', 2));
    });

    test('genera claves distintas y con el formato del servidor', () {
      final key = newIdempotencyKey();

      expect(key, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(newIdempotencyKey(), isNot(key));
    });

    test('ubica el error del servidor en su renglón', () {
      final lines = [CartLine(item: _item(), quantity: 1)];
      final failure = saleFailure(
        const ApiException(
          type: ApiErrorType.client,
          details: [
            ApiErrorDetail(description: 'Sin existencias.', field: 'items[0]'),
          ],
        ),
        lines,
      );

      expect(failure.lineErrors, {lines.single.key: 'Sin existencias.'});
    });

    test('sin respuesta avisa que la venta quedó sin confirmar', () {
      final failure = saleFailure(
        const ApiException(type: ApiErrorType.network),
        const [],
      );

      expect(failure.message, unconfirmedSaleError);
    });
  });
}
