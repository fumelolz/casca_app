import 'package:casca_app/core/payments/payment_rules.dart';
import 'package:casca_app/core/printing/sale_ticket_layout.dart';
import 'package:casca_app/core/referrers/referrer_models.dart';
import 'package:casca_app/features/pos/data/models/pos_catalog_model.dart';
import 'package:casca_app/features/pos/domain/cart_rules.dart';
import 'package:casca_app/features/pos/domain/offline_sale_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/offline_app.dart';

PosCatalogItemModel _item(
  String id, {
  double price = 20,
  double factor = 1,
  String? variant,
  bool fromPriceList = false,
}) => PosCatalogItemModel.fromJson(
  productJson(id, id, price: price, factor: factor, variant: variant),
  fromPriceList: fromPriceList,
);

String? _block(
  List<CartLine> lines, {
  String? priceListId,
  bool hasCustomer = false,
  Duration timeLeft = const Duration(hours: 1),
}) => offlineSaleBlock(
  lines,
  priceListId: priceListId,
  hasCustomer: hasCustomer,
  timeLeft: timeLeft,
);

void main() {
  final line = CartLine(item: _item('a'), quantity: 1);

  test('solo permite precio público y sin cliente', () {
    expect(_block([line]), isNull);
    expect(_block([line], hasCustomer: true), offlineCustomerMessage);
    expect(_block([line], priceListId: 'l'), offlinePublicPriceMessage);
    expect(
      _block([line.withPricing(const LinePricing(customPrice: 5))]),
      offlinePublicPriceMessage,
    );
    expect(
      _block([CartLine(item: _item('b', fromPriceList: true), quantity: 1)]),
      offlinePublicPriceMessage,
    );
    expect(
      _block([CartLine(item: _item('c', price: 0), quantity: 1)]),
      offlineNoPriceMessage,
    );
  });

  test('sin internet solo vende con la plata del día guardada', () {
    PosCatalogItemModel ring(double? silver) => PosCatalogItemModel.fromJson({
      ...productJson('r', 'Anillo', price: 55),
      'unitOfMeasure': 3,
      'includedMetal': 1,
      'metalPrice': silver,
    });

    expect(_block([CartLine(item: ring(31), quantity: 1)]), isNull);
    expect(
      _block([CartLine(item: ring(null), quantity: 1)]),
      offlineNoMetalPriceMessage,
    );
    expect(
      _block([CartLine(item: ring(31), quantity: 1, metalPrice: 30)]),
      offlinePublicPriceMessage,
    );
  });

  test('el total redondea la suma igual que el servidor', () {
    final lines = [
      for (final id in ['a', 'b'])
        CartLine(item: _item(id, price: 10.01), quantity: 0.334),
    ];
    expect(untaxedPreview(lines).finalTotal, 6.69);
  });

  test('descuenta en la unidad base de cada variante', () {
    expect(
      soldStock([
        CartLine(item: _item('pieza', variant: 'v'), quantity: 2),
        CartLine(item: _item('caja', variant: 'v', factor: 12), quantity: 1),
      ]),
      {'v': 14.0},
    );
  });

  test('el ticket dice folio provisional', () {
    final ticket = offlineTicket(
      [line],
      cashPayment(2000, '50')!,
      offlineNumber: 'C1-0045',
      soldOn: DateTime(2026, 12, 24, 17),
    );
    final rows = {
      for (final row in buildSaleTicket(
        const TicketHeader(storeName: 'Centro'),
        ticket,
      ).whereType<TicketRow>())
        row.label: row.value,
    };
    expect(rows['Folio provisional:'], 'C1-0045');
    expect(ticket.total, 20);
    expect(ticket.payments.single.changeGiven, 30);
  });

  test('la copia de la tienda lleva la comisión calculada sin internet', () {
    const referrer = ReferrerModel(
      id: 'r1',
      name: 'Juan Pérez',
      ratePercent: 15,
      active: true,
    );
    final commission = offlineCommission(referrer, saleKey: 'k', total: 10.10);

    expect(commission!.amount, 1.52);
    expect(offlineCommission(null, saleKey: 'k', total: 10), isNull);
    final ticket = offlineTicket(
      [line],
      cashPayment(2000, '50')!,
      offlineNumber: 'C1-0045',
      soldOn: DateTime(2026, 12, 24, 17),
      commission: commission,
    );
    expect(ticket.commission, commission);
  });
}
