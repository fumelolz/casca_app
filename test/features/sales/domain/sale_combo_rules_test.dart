import 'package:casca_app/core/printing/order_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket.dart';
import 'package:casca_app/core/printing/sale_ticket_layout.dart';
import 'package:casca_app/features/sales/data/models/sale_history_model.dart';
import 'package:casca_app/features/sales/domain/sale_return_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/combo_json.dart';

String _texts(List<TicketBlock> blocks) => [
  for (final block in blocks)
    switch (block) {
      TicketText(:final text) => text,
      TicketRow(:final label, :final value) => '$label $value',
      _ => '',
    },
].join('\n');

void main() {
  test('el combo se ve como un solo renglón con lo que lleva', () {
    final sale = SaleDetailModel.fromJson(comboSaleJson());
    final kept = keptLines(sale);
    expect(kept.map((line) => line.name), ['Agua', 'Combo de alitas']);
    expect(kept.last.quantity, 2);
    expect(kept.last.total, 318);
    expect(kept.last.details, '2 x Orden de alitas (BBQ) · Coca');
  });

  test('se devuelve completo y reparte las piezas de cada producto', () {
    final sale = SaleDetailModel.fromJson(comboSaleJson());
    final lines = returnableLines(sale);
    expect(lines.map((line) => line.line.id), ['suelto', 'sc1']);
    final items = returnItemQuantities(lines, {'sc1': 1});
    expect(items, {'suelto': 0, 'i-alitas': 2, 'i-coca': 1});
    expect(returnTotalCents(sale, items), 15900);
  });

  test('lo devuelto junta el combo y dice qué se dañó', () {
    final sale = SaleDetailModel.fromJson(
      comboSaleJson(returned: 1, returns: [comboReturnJson()]),
    );
    final row = returnRows(sale, sale.returns.single).single;
    expect(row.name, 'Combo de alitas');
    expect(row.quantity, 1);
    expect(row.refundAmount, 159);
    expect(row.destination, 'Dañado: Orden de alitas');
    expect(keptLines(sale).last.quantity, 1);
    expect(keptLines(sale).last.total, 159);
    expect(
      returnTicketFor(sale, sale.returns.single).items.single.name,
      'Combo de alitas',
    );
  });

  test('el ticket cobra el combo y la comanda pide sus productos', () {
    final ticket = SaleTicket.tryParse(comboSaleJson())!;
    final text = _texts(
      buildSaleTicket(const TicketHeader(storeName: 'Centro'), ticket),
    );
    expect(text, contains('Combo de alitas'));
    expect(text, contains('318.00'));
    expect(text, isNot(contains('240.00')));

    final order = _texts(buildOrderTicket(ticket));
    expect(order, contains('4 x Orden de alitas\n- BBQ'));
    expect(order, contains('2 x Coca'));
  });
}
