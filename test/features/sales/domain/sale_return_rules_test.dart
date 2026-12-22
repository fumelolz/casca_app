import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/domain/sale_return_rules.dart';
import 'package:flutter_test/flutter_test.dart';

SaleDetailModel _sale({
  double returned = 0,
  List<SaleReturnModel> returns = const [],
}) {
  return SaleDetailModel(
    saleNumber: 'V1',
    status: 0,
    payments: const [],
    subtotal: 0,
    total: 10,
    createdAt: DateTime(2026),
    items: [
      SaleLineModel(
        id: 'i1',
        name: 'Jabón',
        unitName: 'Pieza',
        quantity: 3,
        unitPrice: 3.33,
        subtotal: 10,
        total: 10,
        returnedQuantity: returned,
      ),
    ],
    returns: returns,
  );
}

void main() {
  test('la última devolución de una línea reembolsa lo que falta', () {
    final first = _sale();
    expect(lineRefundCents(first, first.items.single, 1), 333);

    final second = _sale(
      returned: 2,
      returns: [
        SaleReturnModel(
          returnNumber: 'D1',
          createdAt: DateTime(2026),
          createdBy: 'Ana',
          reason: 'Roto',
          total: 6.66,
          items: const [
            SaleReturnLineModel(
              saleItemId: 'i1',
              name: 'Jabón',
              quantity: 2,
              refundAmount: 6.66,
              restock: true,
            ),
          ],
          refunds: const [],
        ),
      ],
    );
    expect(lineRefundCents(second, second.items.single, 1), 334);
  });

  test('sugiere primero efectivo y el resto con los otros métodos', () {
    const refundable = [
      SaleRefundModel(method: 3, amount: 40),
      SaleRefundModel(method: 0, amount: 60),
    ];

    expect(suggestedRefunds(8000, refundable), {0: 6000, 3: 2000});
    expect(refundError(8000, {0: 6000, 3: 2000}, refundable), isNull);
    expect(refundError(8000, {0: 7000, 3: 1000}, refundable), isNotNull);
    expect(refundError(8000, {0: 6000}, refundable), isNotNull);
    expect(needsExternalRefund({0: 6000, 3: 2000}), isTrue);
    expect(needsExternalRefund({0: 6000, 3: 0}), isFalse);
  });

  test('vendidos muestra solo lo que conserva el cliente', () {
    final partial = _sale(
      returned: 1,
      returns: [
        SaleReturnModel(
          returnNumber: 'D1',
          createdAt: DateTime(2026),
          createdBy: 'Ana',
          reason: 'Roto',
          total: 3.33,
          items: const [
            SaleReturnLineModel(
              saleItemId: 'i1',
              name: 'Jabón',
              quantity: 1,
              refundAmount: 3.33,
              restock: true,
            ),
          ],
          refunds: const [],
        ),
      ],
    );
    final kept = keptLines(partial).single;
    expect(kept.quantity, 2);
    expect(kept.total, 6.67);

    expect(keptLines(_sale(returned: 3)), isEmpty);
  });
}
